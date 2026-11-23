import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/widgets/community_text_field.dart';

/// A "new Comment..." field (Settings-6): under the toolbar, or the reply
/// field at the end of a thread. A send button shows inside it once there is
/// text. While [sending] the field is locked; the screen shows the loading
/// dialog.
class CommentField extends StatelessWidget {
  const CommentField({
    super.key,
    required this.controller,
    required this.onSend,
    required this.sending,
    required this.maxLength,
    this.autofocus = false,
  });

  /// Not tuned yet: lines the field grows to before it scrolls.
  static const maxLines = 6;

  final TextEditingController controller;
  final VoidCallback onSend;
  final bool sending;
  final int maxLength;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasText = value.text.trim().isNotEmpty;
        return TextField(
          controller: controller,
          enabled: !sending,
          autofocus: autofocus,
          // On phones Flutter keeps the focus when the user taps elsewhere
          // (EditableText's tap-outside action unfocuses only for mouse and
          // web), so the keyboard could not be closed. The send button is
          // inside the field's tap region, so it doesn't count as outside.
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          maxLength: maxLength,
          minLines: 1,
          maxLines: maxLines,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          buildCounter: CommunityTextField.counter,
          style: RefreshTokens.body(context),
          decoration: CommunityTextField.decoration(
            context,
            hint: l.newCommentHint,
            // The send button sits in the 48 px row: less padding on the right.
            padding: RefreshTokens.fieldPadding.copyWith(right: hasText && !sending ? 0 : null),
            suffixIcon: hasText && !sending
                ? IconButton(
                    tooltip: l.sendComment,
                    onPressed: onSend,
                    icon: Icon(Icons.send_outlined, size: RefreshTokens.iconSize, color: theme.colorScheme.primary),
                  )
                : null,
          ),
        );
      },
    );
  }
}
