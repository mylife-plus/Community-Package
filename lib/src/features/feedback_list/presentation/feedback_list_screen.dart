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
import '../../../core/widgets/community_app_bar.dart';
import '../../../core/widgets/community_message.dart';
import '../../../core/widgets/community_offline_banner.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/controller_scope.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../core/widgets/feedback_card_skeleton.dart';
import '../../../core/widgets/community_list_toolbar.dart';
import '../../../core/widgets/feedback_query_menus.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../core/widgets/unread_dot.dart';
import '../../../data/models/feedback_item.dart';
import '../../../data/models/feedback_query.dart';
import '../../privacy/presentation/post_gate.dart';
import 'feedback_list_controller.dart';

/// All Feedback: every post of the host app, newest first, with sort,
/// filter, search and hearts. With [FeedbackScope.mine] it is My History
/// (Settings-16, -17): the user's own posts, with unread dots and the 🗑
/// that unlinks their ID. With [FeedbackScope.progress] it is Follow the
/// Progress (Settings-23): only feedback with a status.
class FeedbackListScreen extends StatelessWidget {
  const FeedbackListScreen({super.key, this.scope = FeedbackScope.all, this.createController, this.postGate});

  final FeedbackScope scope;

  /// For tests. Defaults to a controller on the registered repository.
  final FeedbackListController Function()? createController;

  /// For tests. Defaults to a gate on the registered identity repository.
  final PostGate? postGate;

  /// Not tuned yet: how close to the end of the list the next page starts loading.
  static const loadMoreThreshold = 600.0;

  /// Opacity of the old list while another sort, filter or search loads.
  static const switchingOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return ControllerScope<FeedbackListController>(
      create:
          createController ??
          () => FeedbackListController(
            CommunityDependencies.feedbackRepository,
            scope: scope,
            me: CommunityDependencies.meRepository,
            identity: CommunityDependencies.identityRepository,
            comments: CommunityDependencies.commentRepository,
          ),
      builder: (controller) => _look(Scaffold(
        appBar: _appBar(context, controller),
        body: Column(
          children: [
            CommunityOfflineBanner(
              visible: controller.showOfflineBar,
              message: l.offlineShowingSaved,
              actionLabel: l.retry,
              onAction: () => _retry(context, controller),
            ),
            SizedBox(height: _refreshed ? _refreshedToolbarTop : CommunityTokens.listToolbarTop),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: _refreshed ? RefreshTokens.screenPadding : 0),
              child: CommunityListToolbar(
                sortActive: controller.query.sort != FeedbackSort.newest,
                filterActive: controller.query.hasFilter,
                onSort: (anchor) => showFeedbackSortMenu(
                  anchor,
                  selected: controller.query.sort,
                  onSelected: controller.setSort,
                ),
                onFilter: (anchor) => showFeedbackFilterMenu(
                  anchor,
                  types: controller.query.types,
                  statuses: controller.query.statuses,
                  onToggleType: controller.toggleType,
                  onToggleStatus: controller.toggleStatus,
                  onReset: controller.resetFilter,
                ),
                searchOpen: controller.searchOpen,
                searchController: controller.searchController,
                searchHint: l.searchHint,
                maxSearchLength: FeedbackListController.maxSearchLength,
                onOpenSearch: controller.openSearch,
                onCloseSearch: controller.closeSearch,
                onSearchChanged: controller.onSearchChanged,
                onSearchSubmitted: controller.searchNow,
                // My History has no + (Settings-16).
                onAdd: scope == FeedbackScope.mine
                    ? null
                    : () => CommunityNavigator.openNewFeedback(
                        context,
                        thenAllFeedback: scope == FeedbackScope.progress,
                      ),
                addTooltip: l.newFeedbackTitle,
              ),
            ),
            Expanded(
              child: _Body(controller: controller, onReact: (item) => _react(context, controller, item)),
            ),
          ],
        ),
      )),
    );
  }

  /// Design refresh, batch 2: All Feedback has the refreshed look; My
  /// History and Follow the Progress get it with the other M2 screens.
  bool get _refreshed => scope == FeedbackScope.all;

  static const _refreshedToolbarTop = 8.0;

  Widget _look(Widget screen) => _refreshed ? CommunityRefresh(child: screen) : screen;

  /// Settings-15: All Feedback has the My History icon on the right, with a
  /// dot while some own feedback has news. Settings-16/17: My History has a
  /// person icon in the title and the 🗑 on the right.
  PreferredSizeWidget _appBar(BuildContext context, FeedbackListController controller) {
    final l = CommunityLocalizations.of(context);
    if (controller.scope == FeedbackScope.progress) {
      // Settings-23: no My History icon here.
      return CommunityAppBar(emoji: '💪', title: l.progress);
    }
    if (controller.scope == FeedbackScope.mine) {
      return CommunityAppBar(
        titleIcon: CommunityIcons.person,
        title: l.myHistoryTitle,
        actions: [
          if (controller.canUnlink) ...[
            IconButton(
              tooltip: l.unlinkId,
              onPressed: () => _unlink(context, controller),
              // Figma's #343434 is too faint on the screen (about 1.4:1), so
              // the 🗑 has the other icons' grey.
              icon: _HeaderIcon(CommunityIcons.trash, color: CommunityColors.icon(context)),
            ),
            const SizedBox(width: _trashEndGap),
          ],
        ],
      );
    }
    return CommunityAppBar(
      emoji: '✍️',
      title: l.feedbackTitle,
      refreshed: true,
      actions: [
        // The refreshed header action: a round tonal 48 button with a line
        // person icon; the dot on the icon's corner.
        RefreshIconButton(
          tooltip: controller.hasUnread ? '${l.screenMyHistory}, ${l.unreadUpdates}' : l.screenMyHistory,
          onPressed: () => CommunityNavigator.openMyHistory(context),
          tonal: true,
          icon: UnreadBadge(visible: controller.hasUnread, child: const Icon(Icons.person_outline_rounded)),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  /// Settings-17: the 🗑 sits 6 further in than the My History icon.
  static const _trashEndGap = 6.0;

  /// The Unlink popup (requirements doc text, with the user's ID).
  Future<void> _unlink(BuildContext context, FeedbackListController controller) async {
    final l = CommunityLocalizations.of(context);
    final id = controller.anonId;
    if (id == null) return;
    final confirmed = await showCommunityConfirm(
      context,
      title: l.unlinkConfirm(id),
      confirmLabel: l.delete,
      cancelLabel: l.cancel,
    );
    if (!confirmed || !context.mounted) return;
    final error = await runWithLoading(context, controller.unlink);
    if (!context.mounted) return;
    showCommunitySnackBar(context, error == null ? l.unlinked : errorMessage(l, error));
  }

  /// The offline bar's button: reloads the list, like pull-to-refresh.
  Future<void> _retry(BuildContext context, FeedbackListController controller) async {
    final error = await controller.refreshList();
    if (error != null && context.mounted) {
      showCommunitySnackBar(context, errorMessage(CommunityLocalizations.of(context), error));
    }
  }

  /// A heart needs the privacy notice once, not the rules.
  Future<void> _react(BuildContext context, FeedbackListController controller, FeedbackItem item) async {
    final gate =
        postGate ??
        PostGate(
          identity: CommunityDependencies.identityRepository,
          privacyPolicyUrl: CommunityDependencies.config.privacyPolicyUrl,
        );
    if (!await gate.ensureIdentity(context)) return;
    final error = await controller.toggleReaction(item);
    if (error == null || !context.mounted) return;
    final l = CommunityLocalizations.of(context);
    showCommunitySnackBar(
      context,
      error.type == AppErrorType.rateLimited ? l.errorTooManyHearts : errorMessage(l, error),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.controller, required this.onReact});

  final FeedbackListController controller;
  final ValueChanged<FeedbackItem> onReact;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    switch (controller.state) {
      case LoadingState.idle:
      case LoadingState.loading:
        // Another query is loading: the old list stays, dimmed.
        if (controller.isSwitching) {
          return AnimatedOpacity(
            opacity: FeedbackListScreen.switchingOpacity,
            duration: const Duration(milliseconds: 150),
            child: IgnorePointer(
              child: _List(controller: controller, onRefresh: () => _refresh(context), onReact: onReact),
            ),
          );
        }
        return ListView.separated(
          padding: _listPadding(context),
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          separatorBuilder: (_, _) => SizedBox(height: _cardGap(context)),
          itemBuilder: (_, _) => const FeedbackCardSkeleton(),
        );
      case LoadingState.error:
        return CommunityMessage(
          emoji: '📡',
          title: errorMessage(l, controller.error!),
          actionLabel: l.retry,
          onAction: controller.load,
        );
      case LoadingState.empty:
        // Nothing at all yet, or nothing that matches the search or filter.
        final searched = controller.query.search.isNotEmpty || controller.query.hasFilter;
        return RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: constraints.maxHeight,
                child: searched
                    ? CommunityMessage(
                        emoji: '🔍',
                        title: l.noMatchesTitle,
                        body: l.noMatchesBody,
                        actionLabel: l.clearSearchAndFilter,
                        onAction: controller.clearSearchAndFilter,
                      )
                    : controller.scope == FeedbackScope.mine
                    ? CommunityMessage(
                        emoji: '✍️',
                        title: l.emptyHistoryTitle,
                        body: l.emptyHistoryBody,
                      )
                    : controller.scope == FeedbackScope.progress
                    ? CommunityMessage(
                        emoji: '💪',
                        title: l.emptyProgressTitle,
                        body: l.emptyProgressBody,
                      )
                    : CommunityMessage(
                        emoji: '✍️',
                        title: l.emptyFeedbackTitle,
                        body: l.emptyFeedbackBody,
                      ),
              ),
            ),
          ),
        );
      case LoadingState.success:
      case LoadingState.loadingMore:
        return _List(controller: controller, onRefresh: () => _refresh(context), onReact: onReact);
    }
  }

  Future<void> _refresh(BuildContext context) async {
    final error = await controller.refreshList();
    if (error != null && context.mounted) {
      showCommunitySnackBar(context, errorMessage(CommunityLocalizations.of(context), error));
    }
  }
}

EdgeInsets _listPadding(BuildContext context) => CommunityRefresh.of(context)
    ? const EdgeInsets.fromLTRB(
        RefreshTokens.screenPadding,
        8,
        RefreshTokens.screenPadding,
        RefreshTokens.screenPadding * 2,
      )
    : const EdgeInsets.fromLTRB(
        CommunityTokens.screenPadding,
        CommunityTokens.listTop,
        CommunityTokens.screenPadding,
        CommunityTokens.cardGap * 3,
      );

double _cardGap(BuildContext context) =>
    CommunityRefresh.of(context) ? RefreshTokens.cardGap : CommunityTokens.cardGap;

class _List extends StatelessWidget {
  const _List({required this.controller, required this.onRefresh, required this.onReact});

  final FeedbackListController controller;
  final Future<void> Function() onRefresh;
  final ValueChanged<FeedbackItem> onReact;

  @override
  Widget build(BuildContext context) {
    final items = controller.items;
    final showFooter = controller.state == LoadingState.loadingMore || controller.loadMoreError != null;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < FeedbackListScreen.loadMoreThreshold &&
            controller.loadMoreError == null) {
          controller.loadMore();
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView.separated(
          padding: _listPadding(context),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: items.length + (showFooter ? 1 : 0),
          separatorBuilder: (_, _) => SizedBox(height: _cardGap(context)),
          itemBuilder: (context, index) {
            if (index < items.length) {
              final item = items[index];
              return FeedbackCard(
                key: ValueKey(item.number),
                item: item,
                onTap: () => CommunityNavigator.openFeedbackDetail(context, item.number),
                onReact: () => onReact(item),
              );
            }
            if (controller.loadMoreError != null) return _LoadMoreError(controller: controller);
            return const FeedbackCardSkeleton();
          },
        ),
      ),
    );
  }
}

class _LoadMoreError extends StatelessWidget {
  const _LoadMoreError({required this.controller});

  final FeedbackListController controller;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    if (CommunityRefresh.of(context)) {
      // The refreshed look: secondary text at 4.5:1, an outlined Retry.
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(
              l.loadMoreFailed,
              textAlign: TextAlign.center,
              style: RefreshTokens.meta(context, on: Theme.of(context).scaffoldBackgroundColor),
            ),
            const SizedBox(height: 8),
            RefreshButton(label: l.retry, onPressed: controller.loadMore, kind: RefreshButtonKind.secondary),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Text(
            l.loadMoreFailed,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: CommunityColors.muted(context),
            ),
          ),
          TextButton(onPressed: controller.loadMore, child: Text(l.retry)),
        ],
      ),
    );
  }
}

/// A 24 px header icon box with a line icon drawn at its Figma size
/// (19×22), in the app bar's text colour unless [color] is given.
class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon(this.asset, {this.color});

  final String asset;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = this.color ?? theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface;
    return SizedBox.square(
      dimension: CommunityTokens.iconSize,
      child: Center(
        child: SvgPicture.asset(
          asset,
          package: CommunityIcons.package,
          width: 19,
          height: 22,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        ),
      ),
    );
  }
}
