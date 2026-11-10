import { sign, verify } from 'hono/jwt';
import { ApiError } from './errors';

/**
 * The one admin account. Its email and password are Worker secrets
 * (`ADMIN_EMAIL`, `ADMIN_PASSWORD`); tokens are HS256 JWTs signed with
 * `JWT_SECRET`.
 *
 * Tokens never expire: the admin stays signed in until logging out. Each
 * token carries a fingerprint of the email and password, so changing either
 * secret signs out every device. Changing `JWT_SECRET` does the same.
 */

const encoder = new TextEncoder();

/** Payload of an admin token. */
type AdminClaims = { role: 'admin'; fp: string; iat: number };

/** Throws `server_error` when one of the admin secrets is not set. */
function secrets(env: Env): { email: string; password: string; jwtSecret: string } {
  const email = env.ADMIN_EMAIL?.trim();
  const password = env.ADMIN_PASSWORD;
  const jwtSecret = env.JWT_SECRET;
  if (!email || !password || !jwtSecret) {
    console.error('admin: ADMIN_EMAIL, ADMIN_PASSWORD or JWT_SECRET is not set');
    throw new ApiError('server_error', 'Something went wrong', 500);
  }
  return { email, password, jwtSecret };
}

/**
 * Compares two strings in constant time. Both are hashed first, so the
 * comparison never leaks the expected value's length
 * (https://developers.cloudflare.com/workers/best-practices/workers-best-practices/).
 */
export async function safeEqual(provided: string, expected: string): Promise<boolean> {
  const [a, b] = await Promise.all([
    crypto.subtle.digest('SHA-256', encoder.encode(provided)),
    crypto.subtle.digest('SHA-256', encoder.encode(expected)),
  ]);
  return crypto.subtle.timingSafeEqual(a, b);
}

/**
 * HMAC of the admin email and password, keyed with `JWT_SECRET`. Keyed, so
 * the fingerprint in a token (whose payload anyone can read) gives no way
 * to guess the password offline.
 */
async function fingerprint(email: string, password: string, jwtSecret: string): Promise<string> {
  const key = await crypto.subtle.importKey('raw', encoder.encode(jwtSecret), { name: 'HMAC', hash: 'SHA-256' }, false, [
    'sign',
  ]);
  const mac = await crypto.subtle.sign('HMAC', key, encoder.encode(`${email.toLowerCase()}\n${password}`));
  return btoa(String.fromCharCode(...new Uint8Array(mac)))
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
}

/**
 * Checks the login and returns a new token. Both fields are always
 * compared, so a wrong email takes as long as a wrong password.
 */
export async function login(env: Env, email: string, password: string): Promise<string> {
  const admin = secrets(env);
  const [emailOk, passwordOk] = await Promise.all([
    safeEqual(email.trim().toLowerCase(), admin.email.toLowerCase()),
    safeEqual(password, admin.password),
  ]);
  if (!emailOk || !passwordOk) {
    throw new ApiError('unauthorized', 'Wrong email or password', 401);
  }
  const claims: AdminClaims = {
    role: 'admin',
    fp: await fingerprint(admin.email, admin.password, admin.jwtSecret),
    iat: Math.floor(Date.now() / 1000),
  };
  return sign(claims, admin.jwtSecret, 'HS256');
}

/**
 * Reads `Authorization: Bearer <token>`. No header means a normal user
 * (false). A header with a token that is malformed, signed with another
 * secret or algorithm, or made before the login changed is `unauthorized`,
 * so the app can sign the admin out instead of quietly acting as a user.
 */
export async function readAdmin(env: Env, header: string | undefined): Promise<boolean> {
  if (header === undefined) return false;
  const match = /^Bearer ([A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+)$/.exec(header.trim());
  if (!match?.[1]) throw expired();
  const admin = secrets(env);
  let payload: Record<string, unknown>;
  try {
    // The algorithm is pinned, so a token claiming "none" or another
    // algorithm fails (hono/jwt verify).
    payload = await verify(match[1], admin.jwtSecret, 'HS256');
  } catch {
    throw expired();
  }
  const expected = await fingerprint(admin.email, admin.password, admin.jwtSecret);
  if (payload.role !== 'admin' || typeof payload.fp !== 'string' || !(await safeEqual(payload.fp, expected))) {
    throw expired();
  }
  return true;
}

function expired(): ApiError {
  return new ApiError('unauthorized', 'Admin login expired', 401);
}
