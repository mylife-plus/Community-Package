import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/di/community_dependencies.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/navigation/community_navigator.dart';
import '../../../core/state/loading_state.dart';
import '../../../core/theme/community_icons.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/comment_query_menus.dart';
import '../../../core/widgets/community_app_bar.dart';
import '../../../core/widgets/community_list_toolbar.dart';
import '../../../core/widgets/community_message.dart';
import '../../../core/widgets/community_offline_banner.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/controller_scope.dart';
import '../../../core/widgets/daily_limit_popup.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../core/widgets/feedback_card_skeleton.dart';
import '../../../core/widgets/notice_popup.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../core/widgets/scroll_to_top.dart';
import '../../../data/models/comment_query.dart';
import '../../../data/models/feedback_comment.dart';
import '../../../data/models/moderation_notice.dart';
import '../../admin/presentation/admin_edit_feedback_sheet.dart';
import '../../privacy/presentation/post_gate.dart';
import 'comment_field.dart';
import 'comment_thread.dart';
import 'edit_comment_sheet.dart';
import 'edit_feedback_sheet.dart';
import 'feedback_detail_controller.dart';
import 'timeline_sheet.dart';

/// One feedback with its comments (Settings-6, 7 and 8): the card, the
/// comment toolbar (sort, filter, search, +), the new comment field and the
/// threads. The header shows the status, or the type while there is none,
/// and the Timeline and GitHub buttons. The admin gets a ✏️ on the card.
class FeedbackDetailScreen extends StatelessWidget {
  const FeedbackDetailScreen({
    super.key,
    required this.number,
    this.focusCommentId,
    this.createController,
    this.postGate,
  });

  /// The feedback's number.
  final int number;

  /// A comment or reply to scroll into view and mark (from My History).
  final int? focusCommentId;

  /// For tests. Defaults to a controller on the registered repositories.
  final FeedbackDetailController Function()? createController;

  /// For tests. Defaults to a gate on the registered identity repository.
  final PostGate? postGate;

  /// Not tuned yet: how close to the end the next page of comments loads.
  static const loadMoreThreshold = 600.0;

  /// Opacity of the old comments while another sort, filter or search loads.
  static const switchingOpacity = 0.5;

  /// Not tuned yet: where the comment from My History ends up (0 is the
  /// top of the list), how long the scroll takes, and how far beyond the
  /// screen the list builds while it is sought.
  static const focusAlignment = 0.2;
  static const focusDuration = Duration(milliseconds: 300);
  static const focusCacheExtent = 100000.0;

  PostGate get _gate =>
      postGate ??
      PostGate(
        identity: CommunityDependencies.identityRepository,
        privacyPolicyUrl: CommunityDependencies.config.privacyPolicyUrl,
      );

  @override
  Widget build(BuildContext context) {
    return ControllerScope<FeedbackDetailController>(
      create:
          createController ??
          () => FeedbackDetailController(
            number: number,
            feedback: CommunityDependencies.feedbackRepository,
            comments: CommunityDependencies.commentRepository,
            admin: CommunityDependencies.adminRepository,
            focusCommentId: focusCommentId,
          ),
      builder: (controller) => Scaffold(
        appBar: _appBar(context, controller),
        body: Column(
          children: [
            CommunityOfflineBanner(
              visible: controller.showOfflineBar,
              message: CommunityLocalizations.of(context).offlineShowingSaved,
              actionLabel: CommunityLocalizations.of(context).retry,
              onAction: () => _retry(context, controller),
            ),
            Expanded(
              child: ScrollToTop(
                child: _Body(
                  controller: controller,
                  onReact: () => _react(context, controller),
                  onSendComment: () => _sendComment(context, controller),
                  onSendReply: (thread) => _sendReply(context, controller, thread),
                  onEdit: (comment) => _edit(context, controller, comment),
                  onAdminEdit: () => _editAsAdmin(context, controller),
                  onEditOwn: () => _editContent(context, controller),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The offline bar's button: reloads everything, like pull-to-refresh.
  Future<void> _retry(BuildContext context, FeedbackDetailController controller) async {
    final error = await controller.refreshAll();
    if (error != null && context.mounted) _showError(context, error);
  }

  /// The GitHub logo in its round button.
  static const _githubLogoSize = 20.0;

  PreferredSizeWidget _appBar(BuildContext context, FeedbackDetailController controller) {
    final l = CommunityLocalizations.of(context);
    final item = controller.item;
    if (item == null) return CommunityAppBar(emoji: '✍️', title: l.feedbackTitle);
    final githubUrl = item.githubUrl;
    final scheme = Theme.of(context).colorScheme;
    final actions = [
      RefreshIconButton(
        tooltip: l.timeline,
        onPressed: () => _openTimeline(context, controller),
        tonal: true,
        icon: const Icon(Icons.history_rounded),
      ),
      if (githubUrl != null) ...[
        const SizedBox(width: 8),
        RefreshIconButton(
          tooltip: l.openGithubIssue,
          onPressed: () => CommunityNavigator.openExternalUrl(context, githubUrl),
          tonal: true,
          icon: SvgPicture.asset(
            CommunityIcons.github,
            package: CommunityIcons.package,
            width: _githubLogoSize,
            height: _githubLogoSize,
            colorFilter: ColorFilter.mode(scheme.onSurface, BlendMode.srcIn),
          ),
        ),
      ],
      const SizedBox(width: 8),
    ];
    final status = item.status;
    if (status != null) {
      final colors = CommunityColors.of(context);
      return CommunityAppBar(
        emoji: '💪',
        title: feedbackStatusLabel(l, status),
        // The status colour, at 4.5:1 or more on the screen background.
        titleColor: RefreshColors.readable(
          colors.status(status),
          scheme.onSurface,
          Theme.of(context).appBarTheme.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
          4.5,
        ),
        actions: actions,
      );
    }
    return CommunityAppBar(
      emoji: feedbackTypeEmoji(item.type),
      title: feedbackTypeLabel(l, item.type),
      actions: actions,
    );
  }

  void _openTimeline(BuildContext context, FeedbackDetailController controller) {
    showCommunitySheet<void>(
      context,
      id: TimelineSheet,
      barrierColor: CommunityTokens.sheetScrim,
      builder: (_) => TimelineSheet(load: controller.loadTimeline),
    );
  }

  /// The admin's ✏️: status, cost, GitHub link, or delete. Tapping the card
  /// edits the type and text; that sheet's Save or Cancel brings this one
  /// back with the post as it is now and the values the admin had there.
  Future<void> _editAsAdmin(BuildContext context, FeedbackDetailController controller) async {
    AdminEditDraft? draft;
    while (true) {
      final item = controller.item;
      if (item == null || !context.mounted) return;
      // Until the sheet is gone: the edit sheet opens after it, not on top
      // of it.
      final result = await showCommunitySheet<AdminEditResult>(
        context,
        id: AdminEditFeedbackSheet,
        barrierColor: CommunityTokens.sheetScrim,
        untilGone: true,
        builder: (_) => AdminEditFeedbackSheet(item: item, draft: draft),
      );
      if (result == null || !context.mounted) return;
      if (result case EditContentEdit(draft: final kept)) {
        draft = kept;
        if (!await _editContent(context, controller, fromAdmin: true)) return;
        continue;
      }
      final l = CommunityLocalizations.of(context);
      try {
        switch (result) {
          case SaveAdminFields(:final status, :final costCents, :final githubUrl):
            await runWithLoading(
              context,
              () => controller.saveAdminFields(status: status, costCents: costCents, githubUrl: githubUrl),
            );
          case DeleteFeedbackEdit(:final moderation):
            await _deleteFeedback(context, controller, moderation);
          case EditContentEdit():
            // Opened above.
            break;
        }
      } on AppError catch (e) {
        if (!context.mounted) return;
        showCommunitySnackBar(context, e.type == AppErrorType.notFound ? l.feedbackNotFound : errorMessage(l, e));
      }
      return;
    }
  }

  /// The edit sheet: the type and the text (or a Problem's description,
  /// screen and steps), and 🗑 while there is no status. The ✏️ on the
  /// user's own feedback. The admin gets here by tapping the card in their
  /// sheet ([fromAdmin]): then only Cancel and Save, and the sheet stays
  /// until it is gone so the admin sheet can come back after it. False when
  /// the feedback is gone or the screen closed.
  Future<bool> _editContent(
    BuildContext context,
    FeedbackDetailController controller, {
    bool fromAdmin = false,
  }) async {
    final item = controller.item;
    if (item == null) return false;
    final result = await showCommunitySheet<EditFeedbackResult>(
      context,
      id: EditFeedbackSheet,
      barrierColor: CommunityTokens.sheetScrim,
      untilGone: fromAdmin,
      builder: (_) => EditFeedbackSheet(
        item: item,
        maxLength: FeedbackDetailController.maxFeedbackLength,
        canDelete: !fromAdmin && (controller.isAdmin || item.status == null),
        moderate: !fromAdmin && controller.isAdmin && !item.isMine && !item.isAdmin,
      ),
    );
    if (!context.mounted) return false;
    if (result == null) return true;
    final l = CommunityLocalizations.of(context);
    try {
      switch (result) {
        case SaveFeedbackEdit(:final type, :final text, :final description, :final steps, :final screenPath):
          await runWithLoading(
            context,
            () => controller.editFeedback(
              type: type,
              text: text,
              description: description,
              steps: steps,
              screenPath: screenPath,
            ),
          );
        case DeleteFeedbackFromEdit(:final moderation):
          await _deleteFeedback(context, controller, moderation);
          return false;
      }
    } on AppError catch (e) {
      if (!context.mounted || await showBlockedNoticeFor(context, e) || !context.mounted) return false;
      showCommunitySnackBar(context, e.type == AppErrorType.notFound ? l.feedbackNotFound : errorMessage(l, e));
      if (e.type == AppErrorType.notFound) return false;
      // The admin set a status meanwhile: show it, and the 🗑 goes.
      if (e.type == AppErrorType.forbidden) controller.refreshAll();
    }
    return context.mounted;
  }

  /// Deletes the feedback and closes the screen. With [moderation] (the
  /// admin, on someone else's feedback) its author gets a notice and, with
  /// days, a block. Throws [AppError].
  static Future<void> _deleteFeedback(
    BuildContext context,
    FeedbackDetailController controller,
    ModerationChoice? moderation,
  ) async {
    final notified = await runWithLoading(context, () async {
      if (moderation == null) {
        await controller.deleteFeedback();
        return true;
      }
      return controller.removeFeedbackForRule(moderation);
    });
    if (!context.mounted) return;
    final l = CommunityLocalizations.of(context);
    showCommunitySnackBar(
      context,
      !notified ? l.deletedNoNotice : (moderation?.days != null ? l.userBlocked : l.feedbackDeleted),
    );
    CommunityNavigator.back(context);
  }

  /// A heart needs the privacy notice once, not the rules. A blocked user
  /// sees the notice of their block.
  Future<void> _react(BuildContext context, FeedbackDetailController controller) async {
    if (!await _gate.ensureIdentity(context)) return;
    final error = await controller.toggleReaction();
    if (error == null || !context.mounted || await showBlockedNoticeFor(context, error) || !context.mounted) return;
    final l = CommunityLocalizations.of(context);
    showCommunitySnackBar(
      context,
      error.type == AppErrorType.rateLimited ? l.errorTooManyHearts : errorMessage(l, error),
    );
  }

  /// Comments and replies need the privacy notice and the rules, except
  /// from the admin.
  Future<bool> _canComment(BuildContext context, FeedbackDetailController controller) async =>
      controller.isAdmin || await _gate.ensureCanPost(context);

  Future<void> _sendComment(BuildContext context, FeedbackDetailController controller) async {
    if (!await _canComment(context, controller) || !context.mounted) return;
    final error = await runWithLoading(context, controller.sendComment);
    if (error != null && context.mounted) await _report(context, error);
  }

  Future<void> _sendReply(BuildContext context, FeedbackDetailController controller, FeedbackComment thread) async {
    if (!await _canComment(context, controller) || !context.mounted) return;
    final error = await runWithLoading(context, () => controller.sendReply(thread));
    if (error != null && context.mounted) await _report(context, error);
  }

  /// The ✏️ on a comment: edit or delete it. The admin's Delete on someone
  /// else's comment tells its author why, and may block them.
  Future<void> _edit(BuildContext context, FeedbackDetailController controller, FeedbackComment comment) async {
    // Until the sheet is gone: the loading and the message come after it.
    final result = await showCommunitySheet<EditCommentResult>(
      context,
      id: EditCommentSheet,
      untilGone: true,
      builder: (_) => EditCommentSheet(
        comment: comment,
        maxLength: FeedbackDetailController.maxCommentLength,
        moderate: controller.isAdmin && !comment.isAdmin && !comment.isMine,
      ),
    );
    if (result == null || !context.mounted) return;
    final l = CommunityLocalizations.of(context);
    try {
      final message = await runWithLoading(context, () async {
        switch (result) {
          case SaveCommentEdit(:final text):
            await controller.editComment(comment, text);
          case DeleteCommentEdit(moderation: null):
            await controller.deleteComment(comment);
          case DeleteCommentEdit(:final moderation?):
            final notified = await controller.removeCommentForRule(comment, moderation);
            if (!notified) return l.deletedNoNotice;
            if (moderation.days != null) return l.userBlocked;
        }
        return null;
      });
      if (message != null && context.mounted) showCommunitySnackBar(context, message);
    } on AppError catch (e) {
      if (!context.mounted) return;
      await _report(context, e);
      // Someone (or the admin) removed it meanwhile: show the list as it is.
      if (e.type == AppErrorType.notFound) controller.refreshAll();
    }
  }

  /// The notice of the block when the user is blocked, the daily limit
  /// popup when a new comment or reply is over it, otherwise a snackbar.
  /// The text stays in its field.
  static Future<void> _report(BuildContext context, AppError error) async {
    if (await showBlockedNoticeFor(context, error) || !context.mounted) return;
    if (await showDailyLimitFor(context, error)) return;
    if (context.mounted) _showError(context, error);
  }

  static void _showError(BuildContext context, AppError error) {
    final l = CommunityLocalizations.of(context);
    final message = switch (error.type) {
      AppErrorType.rateLimited => l.errorTooManyComments,
      AppErrorType.notFound => l.commentNotFound,
      _ => errorMessage(l, error),
    };
    showCommunitySnackBar(context, message);
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.controller,
    required this.onReact,
    required this.onSendComment,
    required this.onSendReply,
    required this.onEdit,
    required this.onAdminEdit,
    required this.onEditOwn,
  });

  final FeedbackDetailController controller;
  final VoidCallback onReact;
  final VoidCallback onSendComment;
  final ValueChanged<FeedbackComment> onSendReply;
  final ValueChanged<FeedbackComment> onEdit;
  final VoidCallback onAdminEdit;
  final VoidCallback onEditOwn;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final item = controller.item;
    if (item == null) {
      final error = controller.itemError;
      if (controller.itemState == LoadingState.error && error != null) {
        if (error.type == AppErrorType.notFound) {
          return CommunityMessage(emoji: '🗑️', title: l.feedbackNotFound);
        }
        return CommunityMessage(
          emoji: '📡',
          title: errorMessage(l, error),
          actionLabel: l.retry,
          onAction: () {
            controller.loadItem();
            controller.loadComments();
          },
        );
      }
      return ListView.separated(
        padding: _padding,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: RefreshTokens.cardGap),
        itemBuilder: (_, _) => const FeedbackCardSkeleton(),
      );
    }

    final query = controller.query;
    final children = <Widget>[
      FeedbackCard(
        item: item,
        onReact: onReact,
        showOriginal: controller.feedbackShowsOriginal,
        onToggleOriginal: controller.toggleFeedbackOriginal,
        onEdit: controller.isAdmin
            ? onAdminEdit
            : item.isMine
            ? onEditOwn
            : null,
      ),
      CommunityListToolbar(
        sortActive: query.sort != CommentSort.newest,
        filterActive: query.hasFilter,
        onSort: (anchor) => showCommentSortMenu(anchor, selected: query.sort, onSelected: controller.setSort),
        onFilter: (anchor) => showCommentFilterMenu(
          anchor,
          filters: query.filters,
          onToggle: controller.toggleFilter,
          onReset: controller.resetFilter,
        ),
        searchOpen: controller.searchOpen,
        searchController: controller.searchController,
        searchHint: l.searchCommentsHint,
        maxSearchLength: FeedbackDetailController.maxSearchLength,
        onOpenSearch: controller.openSearch,
        onCloseSearch: controller.closeSearch,
        onSearchChanged: controller.onSearchChanged,
        onSearchSubmitted: controller.searchNow,
        onAdd: controller.toggleNewComment,
        addTooltip: l.writeComment,
        addActive: controller.newCommentOpen,
      ),
      if (controller.newCommentOpen && !controller.searchOpen)
        CommentField(
          controller: controller.newCommentController,
          sending: controller.isSending(FeedbackDetailController.newCommentKey),
          onSend: onSendComment,
          maxLength: FeedbackDetailController.maxCommentLength,
          autofocus: true,
        ),
      ..._comments(context),
    ];

    if (controller.scrollToFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = controller.focusKey.currentContext;
        controller.focusShown();
        if (target == null || !target.mounted) return;
        Scrollable.ensureVisible(
          target,
          alignment: FeedbackDetailScreen.focusAlignment,
          duration: FeedbackDetailScreen.focusDuration,
          curve: Curves.easeInOut,
        );
      });
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < FeedbackDetailScreen.loadMoreThreshold &&
            controller.loadMoreError == null) {
          controller.loadMore();
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView.separated(
          padding: _padding,
          physics: const AlwaysScrollableScrollPhysics(),
          // While a comment from My History is sought, every card is built,
          // so it can be scrolled to.
          // cacheExtent, not scrollCacheExtent (Flutter 3.41+), so the
          // package still builds on Flutter 3.35.
          // ignore: deprecated_member_use
          cacheExtent: controller.focusing ? FeedbackDetailScreen.focusCacheExtent : null,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: children.length,
          // 8 around the 48 px toolbar, 12 between the comment cards.
          separatorBuilder: (_, index) => SizedBox(height: index <= 1 ? 8 : RefreshTokens.cardGap),
          itemBuilder: (_, index) => children[index],
        ),
      ),
    );
  }

  List<Widget> _comments(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    switch (controller.commentsState) {
      case LoadingState.idle:
      case LoadingState.loading:
        if (controller.isSwitching) {
          return [
            for (final thread in controller.comments)
              AnimatedOpacity(
                opacity: FeedbackDetailScreen.switchingOpacity,
                duration: const Duration(milliseconds: 150),
                child: IgnorePointer(child: _thread(thread)),
              ),
          ];
        }
        return const [FeedbackCardSkeleton(), FeedbackCardSkeleton()];
      case LoadingState.error:
        return [
          CommunityMessage(
            emoji: '📡',
            title: errorMessage(l, controller.commentsError!),
            actionLabel: l.retry,
            onAction: controller.loadComments,
          ),
        ];
      case LoadingState.empty:
        return [
          if (controller.query.narrows)
            CommunityMessage(
              emoji: '🔍',
              title: l.noMatchesTitle,
              body: l.noMatchesBody,
              actionLabel: l.clearSearchAndFilter,
              onAction: controller.clearSearchAndFilter,
            )
          else
            CommunityMessage(emoji: '💬', title: l.noCommentsTitle, body: l.noCommentsBody),
        ];
      case LoadingState.success:
      case LoadingState.loadingMore:
        return [
          for (final thread in controller.comments) _thread(thread),
          if (controller.loadMoreError != null)
            _LoadMoreError(onRetry: controller.loadMore)
          else if (controller.commentsState == LoadingState.loadingMore)
            const FeedbackCardSkeleton(),
        ];
    }
  }

  Widget _thread(FeedbackComment thread) => CommentThread(
    key: ValueKey(thread.id),
    thread: thread,
    open: controller.isOpen(thread),
    onToggle: () => controller.toggleThread(thread),
    onEdit: onEdit,
    replyController: controller.replyController(thread),
    replying: controller.isReplying(thread),
    onReply: () => controller.openReply(thread),
    onLeaveReply: () => controller.closeReply(thread),
    sendingReply: controller.isSending(thread.id),
    onSendReply: () => onSendReply(thread),
    maxLength: FeedbackDetailController.maxCommentLength,
    canEditAll: controller.isAdmin,
    showsOriginal: controller.commentShowsOriginal,
    onToggleOriginal: controller.toggleCommentOriginal,
    highlightId: controller.focusedCommentId,
    highlightKey: controller.focusKey,
  );

  Future<void> _refresh(BuildContext context) async {
    final error = await controller.refreshAll();
    if (error != null && context.mounted) {
      showCommunitySnackBar(context, errorMessage(CommunityLocalizations.of(context), error));
    }
  }
}

const _padding = EdgeInsets.fromLTRB(
  RefreshTokens.screenPadding,
  8,
  RefreshTokens.screenPadding,
  RefreshTokens.screenPadding * 2,
);

class _LoadMoreError extends StatelessWidget {
  const _LoadMoreError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return Column(
      children: [
        Text(
          l.loadMoreCommentsFailed,
          textAlign: TextAlign.center,
          style: RefreshTokens.meta(context, on: Theme.of(context).scaffoldBackgroundColor),
        ),
        TextButton(onPressed: onRetry, child: Text(l.retry)),
      ],
    );
  }
}
