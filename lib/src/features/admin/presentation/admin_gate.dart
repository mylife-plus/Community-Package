import 'package:flutter/material.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../data/repositories/admin_repository.dart';
import 'admin_login_popup.dart';

/// The hidden admin entry: a long-press on the Community App title opens
/// the login popup, or, when already signed in, offers to log out.
class AdminGate {
  const AdminGate({required AdminRepository admin}) : _admin = admin;

  final AdminRepository _admin;

  Future<void> openFromTitle(BuildContext context) async {
    final signedIn = await _admin.load();
    if (!context.mounted) return;
    final l = CommunityLocalizations.of(context);
    if (signedIn) {
      final logOut = await showCommunityConfirm(
        context,
        title: l.adminSignedIn,
        confirmLabel: l.logOut,
        cancelLabel: l.close,
      );
      if (logOut) await _admin.logout();
      return;
    }
    final loggedIn = await showCommunityDialog<bool>(context, id: AdminLoginPopup, builder: (_) => AdminLoginPopup(onLogin: _login));
    if (loggedIn == true && context.mounted) showCommunitySnackBar(context, l.adminSignedIn);
  }

  Future<AppError?> _login(String email, String password) async {
    try {
      await _admin.login(email: email, password: password);
      return null;
    } on AppError catch (e) {
      return e;
    }
  }
}
