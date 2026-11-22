import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../data/models/feedback_item.dart';

/// What the admin chose in [AdminEditFeedbackSheet]. Closing it any other
/// way gives null.
sealed class AdminEditResult {
  const AdminEditResult();
}

/// Save these values. Null clears one.
class SaveAdminFields extends AdminEditResult {
  const SaveAdminFields({required this.status, required this.costCents, required this.githubUrl});

  final FeedbackStatus? status;
  final int? costCents;
  final String? githubUrl;
}

/// Delete the feedback; the admin already confirmed.
class DeleteFeedbackEdit extends AdminEditResult {
  const DeleteFeedbackEdit();
}

/// Edit the type and the text in the Edit Feedback sheet, opened by
/// tapping the card.
class EditContentEdit extends AdminEditResult {
  const EditContentEdit();
}

/// Block the author and delete the feedback; the Violation popup asks for
/// the rule and the days next.
class BlockAuthorEdit extends AdminEditResult {
  const BlockAuthorEdit();
}

/// Highest cost the backend accepts: USD 1,000,000.
const maxCostCents = 100000000;

/// Longest GitHub link the backend accepts.
const maxGithubUrlLength = 300;

/// Cents for a typed amount such as `50`, `49.99` or `49,99`. Blank is
/// `(valid: true, cents: null)`, which clears the cost.
({bool valid, int? cents}) parseCostCents(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return (valid: true, cents: null);
  final match = RegExp(r'^(\d{1,7})(?:[.,](\d{1,2}))?$').firstMatch(trimmed);
  if (match == null) return (valid: false, cents: null);
  final cents = int.parse(match.group(1)!) * 100 + int.parse((match.group(2) ?? '0').padRight(2, '0'));
  return cents > maxCostCents ? (valid: false, cents: null) : (valid: true, cents: cents);
}

/// Whether [text] (trimmed, not blank) is a link the backend accepts:
/// https on github.com, with a path, no spaces.
bool isGithubUrl(String text) {
  final trimmed = text.trim();
  if (trimmed.length > maxGithubUrlLength || trimmed.contains(RegExp(r'\s'))) return false;
  final uri = Uri.tryParse(trimmed);
  return uri != null && uri.scheme == 'https' && uri.host == 'github.com' && uri.path.length > 1;
}

/// "edit Feedback" for the admin (Settings-9, Settings-13): the card, then
/// Progress, Cost and the GitHub issue link, and ✗, 🚫, a red 🗑 and ✓. The
/// 🗑 shows for every feedback, also one with a status, and asks first. 🚫
/// blocks the author (Violation popup, Settings-10). Tapping the card opens
/// the Edit Feedback sheet for its type and text.
class AdminEditFeedbackSheet extends StatefulWidget {
  const AdminEditFeedbackSheet({super.key, required this.item});

  final FeedbackItem item;

  @override
  State<AdminEditFeedbackSheet> createState() => _AdminEditFeedbackSheetState();
}

class _AdminEditFeedbackSheetState extends State<AdminEditFeedbackSheet> {
  late FeedbackStatus? _status = widget.item.status;
  late final _cost = TextEditingController();
  late final _github = TextEditingController(text: widget.item.githubUrl ?? '');
  bool _showErrors = false;
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The amount is written with the language's decimal mark, once.
    if (_filled) return;
    _filled = true;
    final cents = widget.item.costCents;
    if (cents != null) {
      final mark = Localizations.localeOf(context).languageCode == 'en' ? '.' : ',';
      final rest = cents % 100;
      _cost.text = rest == 0 ? '${cents ~/ 100}' : '${cents ~/ 100}$mark${rest.toString().padLeft(2, '0')}';
    }
  }

  @override
  void dispose() {
    _cost.dispose();
    _github.dispose();
    super.dispose();
  }

  bool get _costValid => parseCostCents(_cost.text).valid;
  bool get _githubValid => _github.text.trim().isEmpty || isGithubUrl(_github.text);

  Future<void> _pickStatus(BuildContext anchor) async {
    final l = CommunityLocalizations.of(context);
    final picked = await showCommunityDropdown<_StatusChoice>(
      anchor,
      builder: (menuContext) => CommunityMenuFrame(
        children: [
          CommunityMenuRow(
            label: Text(l.noStatus),
            selected: _status == null,
            onTap: () => closePopup(menuContext, const _StatusChoice(null)),
          ),
          for (final status in FeedbackStatus.values)
            CommunityMenuRow(
              emoji: '💪',
              label: Text(
                feedbackStatusLabel(l, status),
                style: TextStyle(color: CommunityMenuFrame.readable(menuContext, CommunityColors.of(menuContext).status(status))),
              ),
              selected: _status == status,
              onTap: () => closePopup(menuContext, _StatusChoice(status)),
            ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _status = picked.status);
  }

  Future<void> _delete() async {
    final l = CommunityLocalizations.of(context);
    final confirmed = await showCommunityConfirm(
      context,
      title: l.deleteFeedbackTitle,
      confirmLabel: l.delete,
      cancelLabel: l.keep,
    );
    if (confirmed && mounted) closePopup(context, const DeleteFeedbackEdit());
  }

  void _save() {
    if (!_costValid || !_githubValid) {
      setState(() => _showErrors = true);
      return;
    }
    final item = widget.item;
    final cost = parseCostCents(_cost.text).cents;
    final github = _github.text.trim().isEmpty ? null : _github.text.trim();
    final unchanged = _status == item.status && cost == item.costCents && github == item.githubUrl;
    closePopup(context, unchanged ? null : SaveAdminFields(status: _status, costCents: cost, githubUrl: github));
  }

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SheetFields(
      child: Padding(
      // Above the keyboard while typing.
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            CommunityTokens.screenPadding,
            28,
            CommunityTokens.screenPadding,
            CommunityTokens.actionsBottomGap,
          ),
          child: ListenableBuilder(
            listenable: Listenable.merge([_cost, _github]),
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.editFeedbackTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                // Settings-9: the card 36 under the title, ✗ / ✓ 43 under the
                // fields.
                const SizedBox(height: 36),
                FeedbackCard(item: widget.item, onTap: () => closePopup(context, const EditContentEdit())),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Builder(
                        builder: (anchor) => _StatusField(status: _status, onTap: () => _pickStatus(anchor)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CommunityTextField(
                        controller: _cost,
                        hint: l.cost,
                        label: l.cost,
                        leading: const EmojiText('💰', size: 20),
                        suffixText: '\$',
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                        textInputAction: TextInputAction.next,
                        errorText: _showErrors && !_costValid ? l.invalidCost : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CommunityTextField(
                  controller: _github,
                  hint: l.githubIssueLink,
                  label: l.githubIssueLink,
                  keyboardType: TextInputType.url,
                  maxLength: maxGithubUrlLength,
                  textInputAction: TextInputAction.done,
                  errorText: _showErrors && !_githubValid ? l.invalidGithubLink : null,
                ),
                const SizedBox(height: 43),
                CommunityFormActions(
                  cancelLabel: l.cancel,
                  submitLabel: l.save,
                  deleteLabel: l.delete,
                  onCancel: () => closePopup(context),
                  onDelete: _delete,
                  blockLabel: l.blockUser,
                  // Not on the admin's own feedback, from this phone or posted as admin.
                  onBlock: widget.item.isMine || widget.item.isAdmin
                      ? null
                      : () => closePopup(context, const BlockAuthorEdit()),
                  onSubmit: _save,
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// A picked status; null is "no status". Wrapped, because the dropdown
/// closes with null when dismissed.
class _StatusChoice {
  const _StatusChoice(this.status);

  final FeedbackStatus? status;
}

/// The Progress box: looks like the text fields, opens the status menu.
class _StatusField extends StatelessWidget {
  const _StatusField({required this.status, required this.onTap});

  final FeedbackStatus? status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final status = this.status;
    return Semantics(
      button: true,
      label: l.progress,
      value: status == null ? l.noStatus : feedbackStatusLabel(l, status),
      excludeSemantics: true,
      // The ripple sits on a clear layer above the box: under it, the
      // field's fill would hide it.
      child: Stack(
        children: [
          InputDecorator(
            decoration: CommunityTextField.decoration(
              context,
              hint: l.progress,
              label: l.progress,
              leading: status == null ? null : const EmojiText('💪', size: 18),
            ),
            isEmpty: status == null,
            child: Text(
              status == null ? '' : feedbackStatusLabel(l, status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CommunityTextField.textStyle(context)?.copyWith(
                color: status == null ? null : CommunityColors.of(context).status(status),
              ),
            ),
          ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(CommunityTokens.fieldRadius),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
