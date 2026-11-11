import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../config/community_config.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/comment_repository.dart';
import '../../data/repositories/costs_tips_repository.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../data/repositories/identity_repository.dart';
import '../../data/repositories/me_repository.dart';
import '../api/api_client.dart';
import '../cache/prefs_cache.dart';
import '../identity/admin_token_store.dart';
import '../identity/anon_id_source.dart';
import '../identity/device_details.dart';

/// The package's long-lived objects, registered bottom-up in the shared GetX
/// container. Every tag starts with `community_`, so host apps that use GetX
/// themselves (SpaceTime, money) never see a clash.
abstract final class CommunityDependencies {
  static const _configTag = 'community_config';
  static const _identityTag = 'community_identity_repository';
  static const _apiTag = 'community_api';
  static const _cacheTag = 'community_cache';
  static const _feedbackTag = 'community_feedback_repository';
  static const _commentTag = 'community_comment_repository';
  static const _deviceTag = 'community_device_details';
  static const _adminTag = 'community_admin_repository';
  static const _meTag = 'community_me_repository';
  static const _costsTipsTag = 'community_costs_tips_repository';

  /// [httpClient], [anonIdSource], [adminTokenStore] and [deviceDetails]
  /// replace the network, the phone's storage and its device details in
  /// tests.
  static void register(
    CommunityConfig config, {
    http.Client? httpClient,
    AnonIdSource? anonIdSource,
    AdminTokenStore? adminTokenStore,
    DeviceDetailsSource? deviceDetails,
  }) {
    unregister();
    Get.put(config, tag: _configTag, permanent: true);
    final identity = Get.put(
      IdentityRepository(anonIdSource ?? AnonIdSource.forPlatform()),
      tag: _identityTag,
      permanent: true,
    );
    final admin = Get.put(
      AdminRepository(adminTokenStore ?? SecureAdminTokenStore()),
      tag: _adminTag,
      permanent: true,
    );
    final api = Get.put(
      ApiClient(
        backendUrl: config.backendUrl,
        appId: config.appId,
        anonId: identity.requestAnonId,
        adminToken: admin.token,
        onAdminTokenRejected: admin.onTokenRejected,
        httpClient: httpClient,
      ),
      tag: _apiTag,
      permanent: true,
    );
    admin.attach(api);
    final cache = Get.put(PrefsCache(), tag: _cacheTag, permanent: true);
    final me = Get.put(MeRepository(api, cache, anonId: identity.requestAnonId), tag: _meTag, permanent: true);
    void mirror() {
      _unreadCount.value = me.count.value;
      _hasUnread.value = me.count.value > 0;
    }

    me.count.addListener(mirror);
    mirror();
    final feedback = Get.put(FeedbackRepository(api, cache, me: me), tag: _feedbackTag, permanent: true);
    Get.put(CommentRepository(api, feedback), tag: _commentTag, permanent: true);
    Get.put(CostsTipsRepository(api, cache, feedback), tag: _costsTipsTag, permanent: true);
    Get.put<DeviceDetailsSource>(
      deviceDetails ?? DeviceDetailsSource.forPlatform(),
      tag: _deviceTag,
      permanent: true,
    );
  }

  /// Removes everything [register] added. Safe to call when nothing is registered.
  static void unregister() {
    Get.delete<DeviceDetailsSource>(tag: _deviceTag, force: true);
    if (Get.isRegistered<CostsTipsRepository>(tag: _costsTipsTag)) {
      Get.find<CostsTipsRepository>(tag: _costsTipsTag).dispose();
      Get.delete<CostsTipsRepository>(tag: _costsTipsTag, force: true);
    }
    if (Get.isRegistered<CommentRepository>(tag: _commentTag)) {
      Get.find<CommentRepository>(tag: _commentTag).dispose();
      Get.delete<CommentRepository>(tag: _commentTag, force: true);
    }
    if (Get.isRegistered<FeedbackRepository>(tag: _feedbackTag)) {
      Get.find<FeedbackRepository>(tag: _feedbackTag).dispose();
      Get.delete<FeedbackRepository>(tag: _feedbackTag, force: true);
    }
    _unreadCount.value = 0;
    _hasUnread.value = false;
    if (Get.isRegistered<MeRepository>(tag: _meTag)) {
      Get.find<MeRepository>(tag: _meTag).dispose();
      Get.delete<MeRepository>(tag: _meTag, force: true);
    }
    Get.delete<PrefsCache>(tag: _cacheTag, force: true);
    if (Get.isRegistered<ApiClient>(tag: _apiTag)) {
      Get.find<ApiClient>(tag: _apiTag).dispose();
      Get.delete<ApiClient>(tag: _apiTag, force: true);
    }
    if (Get.isRegistered<AdminRepository>(tag: _adminTag)) {
      Get.find<AdminRepository>(tag: _adminTag).dispose();
      Get.delete<AdminRepository>(tag: _adminTag, force: true);
    }
    if (Get.isRegistered<IdentityRepository>(tag: _identityTag)) {
      Get.find<IdentityRepository>(tag: _identityTag).dispose();
      Get.delete<IdentityRepository>(tag: _identityTag, force: true);
    }
    Get.delete<CommunityConfig>(tag: _configTag, force: true);
  }

  static CommunityConfig get config => Get.find<CommunityConfig>(tag: _configTag);

  /// The host's Payment Link, or null without one or before [register]
  /// (screens built on their own in tests).
  static String? get paymentLinkUrl =>
      Get.isRegistered<CommunityConfig>(tag: _configTag) ? config.paymentLinkUrl : null;

  static ApiClient get api => Get.find<ApiClient>(tag: _apiTag);

  static IdentityRepository get identityRepository =>
      Get.find<IdentityRepository>(tag: _identityTag);

  static FeedbackRepository get feedbackRepository =>
      Get.find<FeedbackRepository>(tag: _feedbackTag);

  /// The registered [MeRepository]'s unread state, mirrored into objects
  /// that outlive it: hosts keep them across `init` calls, and read false
  /// and 0 before the first.
  static ValueListenable<bool> get hasUnread => _hasUnread;
  static final _hasUnread = ValueNotifier<bool>(false);
  static ValueListenable<int> get unreadCount => _unreadCount;
  static final _unreadCount = ValueNotifier<int>(0);

  static MeRepository get meRepository => Get.find<MeRepository>(tag: _meTag);

  static AdminRepository get adminRepository => Get.find<AdminRepository>(tag: _adminTag);

  static CommentRepository get commentRepository => Get.find<CommentRepository>(tag: _commentTag);

  static CostsTipsRepository get costsTipsRepository => Get.find<CostsTipsRepository>(tag: _costsTipsTag);

  static DeviceDetailsSource get deviceDetails => Get.find<DeviceDetailsSource>(tag: _deviceTag);
}
