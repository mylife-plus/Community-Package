import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_form_actions.dart';
import '../../../core/widgets/community_menu.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_text_field.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../data/models/feedback_item.dart';
import '../../../data/models/moderation_notice.dart';
import 'moderation_dialog.dart';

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

/// Delete the feedback; the admin already confirmed. On someone else's
/// feedback [moderation] holds the broken rule, the note and the block for
/// its author; on the admin's own it is null.
class DeleteFeedbackEdit extends AdminEditResult {
  const DeleteFeedbackEdit({this.moderation});

  final ModerationChoice? moderation;
}

/// Edit the type and the text in the Edit Feedback sheet, opened by
/// tapping the card. [draft] holds the sheet's values as they were, saved
/// or not, for when it opens again after the Edit Feedback sheet.
class EditContentEdit extends AdminEditResult {
  const EditContentEdit(this.draft);

  final AdminEditDraft draft;
}

/// The values in [AdminEditFeedbackSheet], as typed: the cost and the
/// link as their fields' text, so a half-typed value comes back as it was.
class AdminEditDraft {
  const AdminEditDraft({required this.status, required this.costText, required this.githubText});

  final FeedbackStatus? status;
  final String costText;
  final String githubText;
}

/// Highest cost the backend accepts: 1,000,000 in its currency.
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

/// [cents] as the amount field shows it, with the language's decimal mark:
/// `50`, `49.99` or `49,99`.
String costInputText(BuildContext context, int cents) {
  final mark = Localizations.localeOf(context).languageCode == 'en' ? '.' : ',';
  final rest = cents % 100;
  return rest == 0 ? '${cents ~/ 100}' : '${cents ~/ 100}$mark${rest.toString().padLeft(2, '0')}';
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
/// Progress, Cost and the GitHub issue link, then Cancel and Save, with
/// Delete on its own row (refreshed look: filled fields, 48 high buttons).
/// Delete shows for every feedback, also one with a status. On someone
/// else's feedback it asks for the broken rule, a note and a block for the
/// author (Violation popup, Settings-10); on the admin's own it only asks
/// to confirm. Tapping the card opens the Edit Feedback sheet for its type
/// and text; with [draft] it opens with those values instead of the
/// feedback's own.
class AdminEditFeedbackSheet extends StatefulWidget {
  const AdminEditFeedbackSheet({super.key, required this.item, this.draft});

  final FeedbackItem item;
  final AdminEditDraft? draft;

  @override
  State<AdminEditFeedbackSheet> createState() => _AdminEditFeedbackSheetState();
}

class _AdminEditFeedbackSheetState extends State<AdminEditFeedbackSheet> {
  late FeedbackStatus? _status = widget.draft != null ? widget.draft!.status : widget.item.status;
  late final _cost = TextEditingController(text: widget.draft?.costText);
  late final _github = TextEditingController(text: widget.draft?.githubText ?? widget.item.githubUrl ?? '');
  bool _showErrors = false;
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The amount is written with the language's decimal mark, once.
    if (_filled) return;
    _filled = true;
    if (widget.draft != null) return;
    final cents = widget.item.costCents;
    if (cents != null) _cost.text = costInputText(context, cents);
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
    final item = widget.item;
    // Someone else's: the author is told why. Not on the admin's own
    // feedback, from this phone or posted as admin.
    if (!item.isMine && !item.isAdmin) {
      final choice = await showModerationDialog(context);
      if (choice != null && mounted) closePopup(context, DeleteFeedbackEdit(moderation: choice));
      return;
    }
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
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      // Above the keyboard while typing.
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          // The drag handle above already leaves room at the top.
          padding: const EdgeInsets.fromLTRB(
            RefreshTokens.sheetPadding,
            0,
            RefreshTokens.sheetPadding,
            RefreshTokens.sheetPadding,
          ),
          child: ListenableBuilder(
            listenable: Listenable.merge([_cost, _github]),
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  editFeedbackTitle(l, widget.item.type),
                  textAlign: TextAlign.center,
                  style: RefreshTokens.title(context),
                ),
                const SizedBox(height: RefreshTokens.sheetPadding),
                FeedbackCard(
                  item: widget.item,
                  onTap: () => closePopup(
                    context,
                    EditContentEdit(AdminEditDraft(status: _status, costText: _cost.text, githubText: _github.text)),
                  ),
                ),
                const SizedBox(height: RefreshTokens.cardGap),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final status = Builder(
                      builder: (anchor) => _StatusField(status: _status, onTap: () => _pickStatus(anchor)),
                    );
                    final cost = CommunityTextField(
                      controller: _cost,
                      hint: l.cost,
                      label: l.cost,
                      leading: const EmojiText('💰', size: 20),
                      suffixText: currencySymbol(widget.item.currency),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                      textInputAction: TextInputAction.next,
                      errorText: _showErrors && !_costValid ? l.invalidCost : null,
                    );
                    // Side by side while every status fits half the width;
                    // on a small phone in a long language, one under the other.
                    final half = (constraints.maxWidth - RefreshTokens.cardGap) / 2;
                    if (_StatusField.width(context) > half) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [status, const SizedBox(height: RefreshTokens.cardGap), cost],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: status),
                        const SizedBox(width: RefreshTokens.cardGap),
                        Expanded(child: cost),
                      ],
                    );
                  },
                ),
                const SizedBox(height: RefreshTokens.cardGap),
                CommunityTextField(
                  controller: _github,
                  hint: l.githubIssueLink,
                  label: l.githubIssueLink,
                  keyboardType: TextInputType.url,
                  maxLength: maxGithubUrlLength,
                  textInputAction: TextInputAction.done,
                  errorText: _showErrors && !_githubValid ? l.invalidGithubLink : null,
                ),
                const SizedBox(height: RefreshTokens.sheetPadding),
                CommunityFormActions(
                  cancelLabel: l.cancel,
                  submitLabel: l.save,
                  deleteLabel: l.delete,
                  onCancel: () => closePopup(context),
                  onDelete: _delete,
                  onSubmit: _save,
                ),
              ],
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

  /// The width the field needs to show its longest status in full: the
  /// field's padding, the 💪 and its gap, and the label.
  static double width(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    var widest = 0.0;
    for (final status in FeedbackStatus.values) {
      final painter = TextPainter(
        text: TextSpan(text: feedbackStatusLabel(l, status), style: CommunityTextField.textStyle(context)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    return RefreshTokens.fieldPadding.horizontal + _emojiSize + _emojiGap + _slack + widest;
  }

  static const _emojiSize = 18.0;

  /// An emoji is drawn wider than its size in some fonts, and the field
  /// keeps a little room of its own.
  static const _slack = 12.0;

  /// CommunityTextField's gap after a leading widget.
  static const _emojiGap = 8.0;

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
              leading: status == null ? null : const EmojiText('💪', size: _emojiSize),
            ),
            isEmpty: status == null,
            child: Text(
              status == null ? '' : feedbackStatusLabel(l, status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CommunityTextField.textStyle(context)?.copyWith(
                color: status == null ? null : _statusColor(context, status),
              ),
            ),
          ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The status colour, raised to 4.5:1 on the filled field.
  static Color _statusColor(BuildContext context, FeedbackStatus status) => RefreshColors.readable(
    CommunityColors.of(context).status(status),
    Theme.of(context).colorScheme.onSurface,
    RefreshColors.field(context),
    4.5,
  );
}
