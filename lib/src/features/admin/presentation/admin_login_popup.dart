import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';

/// Signs in with [email] and [password]. Returns the error to show, or null
/// when signed in.
typedef AdminLogin = Future<AppError?> Function(String email, String password);

/// The admin login popup: email, password, ✗ and ✓. Not in Figma; built
/// like the other popups. Closes with true once signed in.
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
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    return AutofillGroup(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
        child: ListenableBuilder(
          listenable: Listenable.merge([_email, _password]),
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const EmojiText('🔐', size: 22),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l.adminLoginTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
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
              const SizedBox(height: 12),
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
              const SizedBox(height: 24),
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
