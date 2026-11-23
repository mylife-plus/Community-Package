import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';

/// Signs in with [email] and [password]. Returns the error to show, or null
/// when signed in.
typedef AdminLogin = Future<AppError?> Function(String email, String password);

/// The admin login popup: email, password, Cancel and Log in. Not in
/// Figma; built like the other popups, in the refreshed look (filled
/// fields, title 17, 48 high buttons). Closes with true once signed in.
class AdminLoginPopup extends StatefulWidget {
  const AdminLoginPopup({super.key, required this.onLogin});

  final AdminLogin onLogin;

  @override
  State<AdminLoginPopup> createState() => _AdminLoginPopupState();
}

class _AdminLoginPopupState extends State<AdminLoginPopup> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _canSend => _email.text.trim().isNotEmpty && _password.text.isNotEmpty;

  Future<void> _send() async {
    if (!_canSend) return;
    setState(() => _error = null);
    final error = await runWithLoading(context, () => widget.onLogin(_email.text, _password.text));
    if (!mounted) return;
    if (error == null) {
      // Lets the phone offer to save the login.
      TextInput.finishAutofillContext();
      closePopup(context, true);
      return;
    }
    final l = CommunityLocalizations.of(context);
    setState(() {
      _error = switch (error.type) {
        AppErrorType.unauthorized => l.adminLoginFailed,
        AppErrorType.rateLimited => l.adminTooManyLogins,
        _ => errorMessage(l, error),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    // A dialog is a route: it doesn't inherit the screen's look.
    return CommunityRefresh(child: Builder(builder: _build));
  }

  Widget _build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return AutofillGroup(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(RefreshTokens.sheetPadding),
        child: ListenableBuilder(
          listenable: Listenable.merge([_email, _password]),
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const EmojiText('🔐', size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(l.adminLoginTitle, textAlign: TextAlign.center, style: RefreshTokens.title(context)),
                  ),
                ],
              ),
              const SizedBox(height: RefreshTokens.sheetPadding),
              CommunityTextField(
                controller: _email,
                hint: l.adminEmail,
                label: l.adminEmail,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email, AutofillHints.username],
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                textInputAction: TextInputAction.next,
                autofocus: true,
              ),
              const SizedBox(height: RefreshTokens.cardGap),
              CommunityTextField(
                controller: _password,
                hint: l.adminPassword,
                label: l.adminPassword,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _send(),
                errorText: _error,
              ),
              const SizedBox(height: RefreshTokens.sheetPadding),
              CommunityFormActions(
                cancelLabel: l.cancel,
                submitLabel: l.logIn,
                onCancel: () => closePopup(context),
                onSubmit: _canSend ? _send : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
