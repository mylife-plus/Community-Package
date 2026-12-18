import 'dart:io';

import 'package:community_package/community_package.dart';
import 'package:community_package/src/core/errors/app_error.dart';
import 'package:community_package/src/core/widgets/comment_query_menus.dart';
import 'package:community_package/src/core/widgets/daily_limit_popup.dart';
import 'package:community_package/src/core/widgets/notice_popup.dart';
import 'package:community_package/src/core/widgets/community_popups.dart';
import 'package:community_package/src/core/widgets/feedback_query_menus.dart';
import 'package:community_package/src/data/models/block_info.dart';
import 'package:community_package/src/data/models/comment_query.dart';
import 'package:community_package/src/data/models/costs_tips.dart';
import 'package:community_package/src/data/models/daily_limit.dart';
import 'package:community_package/src/data/models/feedback_comment.dart';
import 'package:community_package/src/data/models/feedback_item.dart';
import 'package:community_package/src/data/models/feedback_query.dart';
import 'package:community_package/src/data/models/moderation_notice.dart';
import 'package:community_package/src/data/models/timeline_event.dart';
import 'package:community_package/src/features/admin/presentation/admin_edit_feedback_sheet.dart';
import 'package:community_package/src/features/admin/presentation/admin_login_popup.dart';
import 'package:community_package/src/features/admin/presentation/moderation_dialog.dart';
import 'package:community_package/src/features/costs_tips/presentation/add_cost_tip_sheets.dart';
import 'package:community_package/src/features/costs_tips/presentation/emoji_picker_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_comment_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/edit_feedback_sheet.dart';
import 'package:community_package/src/features/feedback_detail/presentation/timeline_sheet.dart';
import 'package:community_package/src/features/feedback_list/presentation/feedback_list_controller.dart';
import 'package:community_package/src/features/new_feedback/domain/screen_tree.dart';
import 'package:community_package/src/features/new_feedback/presentation/screen_picker_sheet.dart';
import 'package:community_package/src/features/privacy/presentation/privacy_notice_sheet.dart';
import 'package:community_package/src/features/privacy/presentation/rules_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/feedback_json.dart';
import '../helpers/localized_app.dart';

/// Every popup, sheet, dialog and menu of the package, at 320 × 568 in the
/// five languages, with real Roboto widths: nothing overflows and no text
/// is cut.

const _id = '0b5e7c2a-1111-4222-8333-444455556666';

Future<void> _loadRoboto() async {
  final fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final file in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']) {
    final bytes = File('$fonts/$file').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<AppError?> _ok([Object? _]) async => null;

FeedbackItem _problem() => FeedbackItem.fromJson({
  ...feedbackJson(21, type: 'problem', status: 'in_progress', costCents: 125000, githubUrl: 'https://github.com/a/b/issues/1'),
  'text': 'The total is wrong after selling an item\n1. Open Inventory\n2. Sell an item\n3. Look at the total',
  'description': 'The total is wrong after selling an item',
  'steps': ['Open Inventory', 'Sell an item', 'Look at the total'],
  'screenPath': 'Community > Costs & Tips',
});

FeedbackItem _improvement() => FeedbackItem.fromJson({
  ...feedbackJson(22, type: 'improvement'),
  'text': 'Let me sort the list by price as well as by date',
  'screenPath': 'Community > Follow the Progress',
});

const _cost = ManualCost(
  id: 1,
  date: '2026-11-24',
  description: 'Server hosting for the backend and the database for one month',
  amountCents: 2599,
  category: CostCategory(id: 1, emoji: '🛠️', name: 'Maintenance'),
);

final _tip = Tip(
  name: '🍕 Pizza Tip',
  amountCents: 1500,
  createdAt: DateTime.utc(2026, 11, 24),
  id: 3,
  manual: true,
  date: '2026-11-24',
  emoji: '🍕',
  title: 'Pizza Tip',
);

typedef _Open = void Function(BuildContext context, CommunityLocalizations l);

final Map<String, _Open> _popups = {
  'sort menu': (c, l) => showFeedbackSortMenu(c, selected: FeedbackSort.newest, onSelected: (_) {}),
  'My History comments sort menu': (c, l) => showFeedbackSortMenu(
    c,
    selected: FeedbackSort.oldest,
    sorts: FeedbackListController.commentSorts,
    onSelected: (_) {},
  ),
  'filter menu': (c, l) => showFeedbackFilterMenu(
    c,
    types: {FeedbackType.problem},
    statuses: {FeedbackStatus.inProgress},
    onToggleType: (_) {},
    onToggleStatus: (_) {},
    onReset: () {},
  ),
  'comment sort menu': (c, l) => showCommentSortMenu(c, selected: CommentSort.newest, onSelected: (_) {}),
  'comment filter menu': (c, l) => showCommentFilterMenu(
    c,
    filters: {CommentFilter.values.first},
    onToggle: (_) {},
    onReset: () {},
  ),
  'Unlink popup': (c, l) => showCommunityConfirm(
    c,
    title: l.unlinkConfirm(_id),
    highlight: _id,
    confirmLabel: l.delete,
    cancelLabel: l.cancel,
  ),
  'delete feedback popup': (c, l) =>
      showCommunityConfirm(c, title: l.deleteFeedbackTitle, confirmLabel: l.delete, cancelLabel: l.cancel),
  'delete comment popup': (c, l) =>
      showCommunityConfirm(c, title: l.deleteCommentKeepsReplies, confirmLabel: l.delete, cancelLabel: l.cancel),
  'delete cost popup': (c, l) =>
      showCommunityConfirm(c, title: l.deleteCostTitle, confirmLabel: l.delete, cancelLabel: l.keep),
  'delete tip popup': (c, l) =>
      showCommunityConfirm(c, title: l.deleteTipTitle, confirmLabel: l.delete, cancelLabel: l.keep),
  'discard popup': (c, l) =>
      showCommunityConfirm(c, title: l.discardTitle, confirmLabel: l.discard, cancelLabel: l.cancel),
  'admin log out popup': (c, l) =>
      showCommunityConfirm(c, title: l.adminSignedIn, confirmLabel: l.logOut, cancelLabel: l.cancel),
  'admin login popup': (c, l) => showCommunityDialog<bool>(c, id: 'test', builder: (_) => AdminLoginPopup(onLogin: (_, _) => _ok())),
  'notice popup': (c, l) => showCommunityDialog<void>(
    c, id: 'test',
    builder: (_) => NoticePopup(
      notice: ModerationNotice(
        reason: BlockReason.privateInfo,
        note: 'Please keep phone numbers out of the comments.',
        until: DateTime.now().add(const Duration(days: 30)),
        targetType: BlockTarget.comment,
        targetText: 'Call me on my private number any time, I can explain the whole problem',
        feedbackNumber: 21,
      ),
    ),
  ),
  'daily limit popup': (c, l) => showCommunityDialog<void>(
    c, id: 'test',
    builder: (_) => DailyLimitPopup(limit: DailyLimit(limit: 5, nextAt: DateTime.utc(2026, 12, 14, 13, 30))),
  ),
  'Violation popup': (c, l) => showModerationDialog(c),
  'privacy notice': (c, l) => showCommunitySheet<bool>(c, id: 'test', builder: (_) => const PrivacyNoticeSheet(anonId: _id)),
  'rules': (c, l) => showCommunitySheet<bool>(c, id: 'test', builder: (_) => const RulesSheet()),
  'Edit Comment (admin, with replies)': (c, l) => showCommunitySheet<Object>(
    c, id: 'test',
    builder: (_) => EditCommentSheet(
      comment: FeedbackComment.fromJson(
        commentJson(4, text: 'A comment with a few words in it', replies: [commentJson(5, parentId: 4)]),
      ),
      maxLength: 100,
      moderate: true,
    ),
  ),
  'Edit Feedback (idea)': (c, l) => showCommunitySheet<Object>(
    c, id: 'test',
    builder: (_) => EditFeedbackSheet(item: FeedbackItem.fromJson(feedbackJson(3)), maxLength: 100, canDelete: true),
  ),
  'Edit Feedback (problem, all fields)': (c, l) => showCommunitySheet<Object>(
    c, id: 'test',
    builder: (_) => EditFeedbackSheet(item: _problem(), maxLength: 100, canDelete: true),
  ),
  'Edit Feedback (improvement with a screen)': (c, l) => showCommunitySheet<Object>(
    c, id: 'test',
    builder: (_) => EditFeedbackSheet(item: _improvement(), maxLength: 100, canDelete: false),
  ),
  'admin edit sheet': (c, l) => showCommunitySheet<Object>(c, id: 'test', builder: (_) => AdminEditFeedbackSheet(item: _problem())),
  'Timeline': (c, l) => showCommunitySheet<void>(
    c, id: 'test',
    builder: (_) => TimelineSheet(
      load: () async => [
        TimelineEvent(kind: TimelineKind.created, at: DateTime.utc(2026, 11, 1)),
        TimelineEvent(kind: TimelineKind.edited, at: DateTime.utc(2026, 11, 2)),
        TimelineEvent(kind: TimelineKind.planned, at: DateTime.utc(2026, 11, 3)),
        TimelineEvent(kind: TimelineKind.inProgress, at: DateTime.utc(2026, 11, 4)),
        TimelineEvent(kind: TimelineKind.done, at: DateTime.utc(2026, 11, 5)),
      ],
      now: DateTime.utc(2026, 12, 1),
    ),
  ),
  'Add Cost': (c, l) => showCommunitySheet<Object>(
    c, id: 'test',
    builder: (_) => AddCostSheet(
      currency: 'eur',
      loadCategories: () async => [_cost.category],
      addCategory: ({required emoji, required name}) async => CostCategory(id: 2, emoji: emoji, name: name),
      onSave: _ok,
    ),
  ),
  'Edit Cost': (c, l) => showCommunitySheet<Object>(
    c, id: 'test',
    builder: (_) => AddCostSheet(
      currency: 'eur',
      loadCategories: () async => [_cost.category],
      addCategory: ({required emoji, required name}) async => CostCategory(id: 2, emoji: emoji, name: name),
      onSave: _ok,
      initial: _cost,
      onDelete: _ok,
    ),
  ),
  'Add Tip': (c, l) => showCommunitySheet<Object>(c, id: 'test', builder: (_) => AddTipSheet(currency: 'eur', onSave: _ok)),
  'Edit Tip': (c, l) => showCommunitySheet<Object>(
    c, id: 'test',
    builder: (_) => AddTipSheet(currency: 'eur', onSave: _ok, initial: _tip, onDelete: _ok),
  ),
  'new category': (c, l) => showCommunityDialog<Object>(c, id: 'test', builder: (_) => const NewCategoryDialog()),
  'emoji picker': (c, l) => showEmojiPickerSheet(c, selected: '🍕'),
  'screen picker': (c, l) => showCommunitySheet<Object>(
    c, id: 'test',
    builder: (_) => ScreenPickerSheet(screens: pickerScreens(const [])),
  ),
};

void main() {
  setUpAll(_loadRoboto);

  for (final code in communityLanguages) {
    group(code, () {
      for (final MapEntry(key: name, value: open) in _popups.entries) {
        testWidgets('$name fits at 320 px, nothing cut', (tester) async {
          late BuildContext anchor;
          await pumpLocalized(
            tester,
            Scaffold(
              appBar: AppBar(),
              body: Align(
                alignment: Alignment.topLeft,
                child: Builder(
                  builder: (c) {
                    anchor = c;
                    return const SizedBox(width: 48, height: 48);
                  },
                ),
              ),
            ),
            locale: code,
            size: const Size(320, 568),
          );
          open(anchor, CommunityLocalizations.forLocale(Locale(code)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          for (final paragraph in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
            expect(paragraph.didExceedMaxLines, isFalse, reason: '"${paragraph.text.toPlainText()}" is cut');
          }
        });
      }
    });
  }
}
