import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/di/community_dependencies.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/navigation/community_navigator.dart';
import '../../../core/state/loading_state.dart';
import '../../../core/theme/community_icons.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_app_bar.dart';
import '../../../core/widgets/community_message.dart';
import '../../../core/widgets/community_offline_banner.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/controller_scope.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../core/widgets/feedback_card_skeleton.dart';
import '../../../data/models/costs_tips.dart';
import '../../../data/models/feedback_item.dart';
import '../../privacy/presentation/post_gate.dart';
import 'add_cost_tip_sheets.dart';
import 'costs_tips_controller.dart';

/// Costs & Tips (Settings-19, -21): the 🧧 button opens the app's Stripe
/// Payment Link; the switch shows the costs (feedback with a cost set by
/// the admin) or the tips by year and month. All amounts in USD.
///
/// The admin also gets a + next to Total, for a cost that belongs to no
/// feedback (Settings-20) or a tip given outside Stripe (Settings-22), and
/// deletes those by tapping them.
class CostsTipsScreen extends StatelessWidget {
  const CostsTipsScreen({super.key, this.createController, this.paymentLinkUrl, this.postGate});

  /// For tests. Defaults to a controller on the registered repositories.
  final CostsTipsController Function()? createController;

  /// For tests. Defaults to the host's `CommunityConfig.paymentLinkUrl`.
  final String? paymentLinkUrl;

  /// For tests. Defaults to a gate on the registered identity repository.
  final PostGate? postGate;

  // Settings-19/21, measured on the 2x export (px/2).
  static const _switchTop = 12.0;
  static const _totalRowTop = 14.0;
  static const _totalRowHeight = 40.0;
  static const _totalGap = 14.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final link = paymentLinkUrl ?? CommunityDependencies.paymentLinkUrl;
    return ControllerScope<CostsTipsController>(
      create:
          createController ??
          () => CostsTipsController(
            CommunityDependencies.costsTipsRepository,
            CommunityDependencies.feedbackRepository,
            CommunityDependencies.adminRepository,
          ),
      builder:
          (controller) => Scaffold(
            appBar: CommunityAppBar(
              emoji: '🤑',
              title: l.costsTips,
              actions: [
                if (link != null) ...[
                  TipButton(
                    tooltip: l.tipButton,
                    onPressed: () {
                      controller.onTipLinkOpened();
                      CommunityNavigator.openExternalUrl(context, link);
                    },
                  ),
                  const SizedBox(width: TipButton.endGap),
                ],
              ],
            ),
            body: SafeArea(
              top: false,
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CommunityOfflineBanner(
                    visible: controller.showOfflineBar,
                    message: l.offlineShowingSaved,
                    actionLabel: l.retry,
                    onAction: () => _refresh(context, controller),
                  ),
                  const SizedBox(height: _switchTop),
                  Center(child: CostsTipsSwitch(selected: controller.tab, onSelected: controller.selectTab)),
                  const SizedBox(height: _totalRowTop),
                  SizedBox(
                    height: _totalRowHeight,
                    child: _TotalRow(controller: controller, onAdd: () => _add(context, controller)),
                  ),
                  Expanded(
                    child:
                        controller.tab == CostsTipsTab.costs
                            ? _CostsBody(
                              controller: controller,
                              onRefresh: () => _refresh(context, controller),
                              onReact: (item) => _react(context, controller, item),
                              onDelete: (cost) => _deleteCost(context, controller, cost),
                            )
                            : _TipsBody(
                              controller: controller,
                              onRefresh: () => _refresh(context, controller),
                              onDelete: (tip) => _deleteTip(context, controller, tip),
                            ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Future<void> _refresh(BuildContext context, CostsTipsController controller) async {
    final result = await controller.refreshTab();
    if (!context.mounted) return;
    final l = CommunityLocalizations.of(context);
    final message = switch (result) {
      (error: final AppError error, tips: _) => errorMessage(l, error),
      (error: null, tips: TipsRefresh.tooSoon) => l.tipsJustChecked,
      (error: null, tips: TipsRefresh.failed) => l.tipsCheckFailed,
      _ => null,
    };
    if (message != null) showCommunitySnackBar(context, message);
  }

  /// The admin's + next to Total: add Cost or add Tip, for the tab on
  /// screen.
  Future<void> _add(BuildContext context, CostsTipsController controller) {
    return showCommunitySheet<void>(
      context,
      barrierColor: CommunityTokens.addSheetScrim,
      builder:
          (_) =>
              controller.tab == CostsTipsTab.costs
                  ? AddCostSheet(
                    loadCategories: controller.loadCategories,
                    addCategory: controller.addCategory,
                    onSave: controller.addCost,
                  )
                  : AddTipSheet(onSave: controller.addTip),
    );
  }

  Future<void> _deleteCost(BuildContext context, CostsTipsController controller, ManualCost cost) async {
    final l = CommunityLocalizations.of(context);
    final confirmed = await showCommunityConfirm(
      context,
      title: l.deleteCostTitle,
      confirmLabel: l.delete,
      cancelLabel: l.keep,
    );
    if (!confirmed || !context.mounted) return;
    final error = await runWithLoading(context, () => controller.deleteCost(cost));
    if (error != null && context.mounted) showCommunitySnackBar(context, errorMessage(l, error));
  }

  Future<void> _deleteTip(BuildContext context, CostsTipsController controller, Tip tip) async {
    final l = CommunityLocalizations.of(context);
    final confirmed = await showCommunityConfirm(
      context,
      title: l.deleteTipTitle,
      confirmLabel: l.delete,
      cancelLabel: l.keep,
    );
    if (!confirmed || !context.mounted) return;
    final error = await runWithLoading(context, () => controller.deleteTip(tip));
    if (error != null && context.mounted) showCommunitySnackBar(context, errorMessage(l, error));
  }

  /// A heart needs the privacy notice once, not the rules.
  Future<void> _react(BuildContext context, CostsTipsController controller, FeedbackItem item) async {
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

/// The 🧧 header button (Settings-19): 45×43, r10, a thin gold edge.
class TipButton extends StatelessWidget {
  const TipButton({super.key, required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  static const size = Size(45, 43);

  /// Settings-19: the button ends 15.5 from the screen's right edge; the
  /// app bar already leaves 0 after its actions.
  static const endGap = 15.5;

  /// The edge measured on the export (#70671C), drawn as a 1 px border.
  static const _edge = Color(0xFF70671C);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    return Tooltip(
      message: tooltip,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Ink(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: _edge)),
            child: const Center(child: EmojiText('🧧', size: 27)),
          ),
        ),
      ),
    );
  }
}

/// The Costs / Tips switch (specs.md: outer 252×43 r10, selected half
/// 129×43 with a #0088FF border on the card fill; labels 18 SemiBold).
class CostsTipsSwitch extends StatelessWidget {
  const CostsTipsSwitch({super.key, required this.selected, required this.onSelected});

  final CostsTipsTab selected;
  final ValueChanged<CostsTipsTab> onSelected;

  static const size = Size(252, 43);
  static const _halfWidth = 129.0;
  static const _radius = 10.0;
  static const _emojiSize = 22.0;
  static const _emojiGap = 14.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: CommunityColors.segmentBorder(context)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final tab in CostsTipsTab.values)
            Positioned(
              top: -1,
              bottom: -1,
              left: tab == CostsTipsTab.costs ? -1 : null,
              right: tab == CostsTipsTab.tips ? -1 : null,
              width: _halfWidth,
              child: _half(
                context,
                tab,
                emoji: tab == CostsTipsTab.costs ? '💰' : '🧧',
                label: tab == CostsTipsTab.costs ? l.costsTab : l.tipsTab,
              ),
            ),
        ],
      ),
    );
  }

  Widget _half(BuildContext context, CostsTipsTab tab, {required String emoji, required String label}) {
    final theme = Theme.of(context);
    final isSelected = tab == selected;
    final radius = BorderRadius.circular(_radius);
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? theme.colorScheme.surface : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: isSelected ? BorderSide(color: theme.colorScheme.primary) : BorderSide.none,
        ),
        child: InkWell(
          onTap: () => onSelected(tab),
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              // Long translations shrink instead of wrapping.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EmojiText(emoji, size: _emojiSize),
                    const SizedBox(width: _emojiGap),
                    Text(
                      label,
                      maxLines: 1,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? theme.colorScheme.onSurface : CommunityColors.segmentUnselected(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Total" and the tab's total, centred: red for costs, green for tips.
/// For the admin, a + at the right (specs.md: x353, 21×21, #909090).
class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.controller, required this.onAdd});

  final CostsTipsController controller;
  final VoidCallback onAdd;

  /// The + ends 16 from the screen's right edge; its tap area is wider.
  static const _addTapSize = Size(44, 40);
  static const _addRight = 16.0 - (44 - CommunityTokens.toolbarIconSize) / 2;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = CommunityColors.of(context);
    final isCosts = controller.tab == CostsTipsTab.costs;
    final totalCents = isCosts ? controller.costs?.totalCents : controller.tips?.totalCents;
    if (totalCents == null) return const SizedBox.shrink();
    final style = theme.textTheme.bodyLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w500);
    final total = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l.total, style: style?.copyWith(color: theme.colorScheme.onSurface)),
        const SizedBox(width: CostsTipsScreen._totalGap),
        Text(formatUsd(l, totalCents), style: style?.copyWith(color: isCosts ? colors.cost : colors.tip)),
      ],
    );
    if (!controller.isAdmin) return Center(child: total);
    return Stack(
      children: [
        // Room for the + on both sides keeps the total centred.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: _addRight + _addTapSize.width),
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: total)),
        ),
        Positioned(
          right: _addRight,
          top: 0,
          bottom: 0,
          child: Center(
            child: Tooltip(
              message: isCosts ? l.addCost : l.addTip,
              child: Semantics(
                button: true,
                label: isCosts ? l.addCost : l.addTip,
                excludeSemantics: true,
                child: InkResponse(
                  onTap: onAdd,
                  radius: _addTapSize.height / 2,
                  child: SizedBox.fromSize(
                    size: _addTapSize,
                    child: Center(
                      child: SvgPicture.asset(
                        CommunityIcons.add,
                        package: CommunityIcons.package,
                        width: CommunityTokens.toolbarIconSize,
                        height: CommunityTokens.toolbarIconSize,
                        colorFilter: ColorFilter.mode(CommunityColors.muted(context), BlendMode.srcIn),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Scrolls with pull-to-refresh, also when it is short.
class _Refreshable extends StatelessWidget {
  const _Refreshable({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder:
            (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(height: constraints.maxHeight, child: child),
            ),
      ),
    );
  }
}

const _listPadding = EdgeInsets.fromLTRB(
  CommunityTokens.screenPadding,
  3,
  CommunityTokens.screenPadding,
  CommunityTokens.cardGap * 3,
);

class _CostsBody extends StatelessWidget {
  const _CostsBody({required this.controller, required this.onRefresh, required this.onReact, required this.onDelete});

  final CostsTipsController controller;
  final Future<void> Function() onRefresh;
  final ValueChanged<FeedbackItem> onReact;
  final ValueChanged<ManualCost> onDelete;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    switch (controller.costsState) {
      case LoadingState.idle:
      case LoadingState.loading:
      case LoadingState.loadingMore:
        return ListView.separated(
          padding: _listPadding,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(height: CommunityTokens.cardGap),
          itemBuilder: (_, _) => const FeedbackCardSkeleton(),
        );
      case LoadingState.error:
        return CommunityMessage(
          emoji: '📡',
          title: errorMessage(l, controller.costsError!),
          actionLabel: l.retry,
          onAction: controller.loadCosts,
        );
      case LoadingState.empty:
        return _Refreshable(
          onRefresh: onRefresh,
          child: CommunityMessage(emoji: '💰', title: l.emptyCostsTitle, body: l.emptyCostsBody),
        );
      case LoadingState.success:
        final entries = controller.costEntries;
        return RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView.separated(
            padding: _listPadding,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: CommunityTokens.cardGap),
            itemBuilder:
                (context, index) => switch (entries[index]) {
                  FeedbackCostEntry(:final item) => FeedbackCard(
                    key: ValueKey(item.number),
                    item: item,
                    onTap: () => CommunityNavigator.openFeedbackDetail(context, item.number),
                    onReact: () => onReact(item),
                  ),
                  ManualCostEntry(:final cost) => ManualCostRow(
                    key: ValueKey('cost-${cost.id}'),
                    cost: cost,
                    onTap: controller.isAdmin ? () => onDelete(cost) : null,
                  ),
                },
          ),
        );
    }
  }
}

class _TipsBody extends StatelessWidget {
  const _TipsBody({required this.controller, required this.onRefresh, required this.onDelete});

  final CostsTipsController controller;
  final Future<void> Function() onRefresh;
  final ValueChanged<Tip> onDelete;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    switch (controller.tipsState) {
      case LoadingState.idle:
      case LoadingState.loading:
      case LoadingState.loadingMore:
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            CommunityTokens.screenPadding,
            TipGroupHeader.listTop + TipGroupHeader.height * 2 + TipGroupHeader.rowGap,
            CommunityTokens.screenPadding,
            0,
          ),
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(height: TipGroupHeader.rowGap),
          itemBuilder: (_, _) => const _TipRowSkeleton(),
        );
      case LoadingState.error:
        return CommunityMessage(
          emoji: '📡',
          title: errorMessage(l, controller.tipsError!),
          actionLabel: l.retry,
          onAction: controller.loadTips,
        );
      case LoadingState.empty:
        return _Refreshable(
          onRefresh: onRefresh,
          child: CommunityMessage(emoji: '🧧', title: l.emptyTipsTitle, body: l.emptyTipsBody),
        );
      case LoadingState.success:
        final rows = <Widget>[];
        for (final year in controller.tipYears) {
          final yearCollapsed = controller.isYearCollapsed(year.year);
          rows.add(
            TipGroupHeader(
              label: '${year.year}',
              totalCents: year.totalCents,
              collapsed: yearCollapsed,
              onTap: () => controller.toggleYear(year.year),
            ),
          );
          if (yearCollapsed) continue;
          for (final month in year.months) {
            final monthCollapsed = controller.isMonthCollapsed(month.year, month.month);
            rows.add(
              TipGroupHeader(
                label: l.monthNames[month.month - 1],
                totalCents: month.totalCents,
                collapsed: monthCollapsed,
                onTap: () => controller.toggleMonth(month.year, month.month),
                nested: true,
              ),
            );
            if (monthCollapsed) continue;
            rows.add(const SizedBox(height: TipGroupHeader.rowGap));
            for (final tip in month.tips) {
              rows
                ..add(TipRow(tip: tip, onTap: controller.isAdmin && tip.manual ? () => onDelete(tip) : null))
                ..add(const SizedBox(height: TipGroupHeader.rowGap));
            }
          }
        }
        return RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              CommunityTokens.screenPadding,
              TipGroupHeader.listTop,
              CommunityTokens.screenPadding,
              CommunityTokens.cardGap * 3,
            ),
            physics: const AlwaysScrollableScrollPhysics(),
            children: rows,
          ),
        );
    }
  }
}

/// A year or month header of the Tips tab (Settings-21): label and ▼ in
/// #707070 Regular 16, the group's total right in green Medium 16. Tapping
/// it collapses or expands the group.
class TipGroupHeader extends StatelessWidget {
  const TipGroupHeader({
    super.key,
    required this.label,
    required this.totalCents,
    required this.collapsed,
    required this.onTap,
    this.nested = false,
  });

  /// A month: indented under its year.
  final bool nested;

  /// Months sit this far in from their year (not in Figma, where both
  /// start at x16; the indent shows that months belong to the year).
  static const nestedIndent = 16.0;

  final String label;
  final int totalCents;
  final bool collapsed;
  final VoidCallback onTap;

  /// Settings-21: headers 38 apart; the first one's centre 53 below the
  /// Total row's centre.
  static const height = 38.0;
  static const listTop = 14.0;

  /// Settings-21: 5 between the month header and its first tip. The gap
  /// between tips is not in Figma (one tip only); the same is used.
  static const rowGap = 5.0;

  // Text at x16, ▼ 9 after it, total ending 18 from the right (px/2).
  static const _padding = EdgeInsets.only(left: 10, right: 12);
  static const _arrowGap = 9.0;
  static const _arrowSize = Size(12, 8);

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final grey = CommunityColors.groupHeader(context);
    return Semantics(
      button: true,
      expanded: !collapsed,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CommunityTokens.rowRadius),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: _padding.copyWith(left: _padding.left + (nested ? nestedIndent : 0)),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: grey,
                          ),
                        ),
                      ),
                      const SizedBox(width: _arrowGap),
                      AnimatedRotation(
                        turns: collapsed ? -0.25 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: CustomPaint(size: _arrowSize, painter: _DownArrowPainter(grey)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatUsd(l, totalCents),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: CommunityColors.of(context).tip,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One tip (Settings-21): 378×44, card fill, r5; name 16 Medium, age 14
/// Light, amount 16 Light in green. [onTap] is the admin deleting a manual
/// tip.
class TipRow extends StatelessWidget {
  const TipRow({super.key, required this.tip, this.onTap});

  final Tip tip;
  final VoidCallback? onTap;

  static const height = 44.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return AmountRow(
      label: tip.name,
      age: tip.manual ? formatDayAge(l, tip.localTime) : formatAge(l, tip.createdAt),
      amountCents: tip.amountCents,
      color: CommunityColors.of(context).tip,
      onTap: onTap,
    );
  }
}

/// A cost the admin added that belongs to no feedback: the tip row's look
/// (not in Figma) with the category's emoji, the description and the
/// amount in red. [onTap] is the admin deleting it.
class ManualCostRow extends StatelessWidget {
  const ManualCostRow({super.key, required this.cost, this.onTap});

  final ManualCost cost;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return AmountRow(
      label: '${cost.category.emoji} ${cost.description}',
      age: formatDayAge(l, cost.day),
      amountCents: cost.amountCents,
      color: CommunityColors.of(context).cost,
      onTap: onTap,
      semanticsHint: cost.category.name,
    );
  }
}

/// The row of [TipRow] and [ManualCostRow].
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.label,
    required this.age,
    required this.amountCents,
    required this.color,
    this.onTap,
    this.semanticsHint,
  });

  final String label;
  final String age;
  final int amountCents;
  final Color color;
  final VoidCallback? onTap;
  final String? semanticsHint;

  static const _padding = EdgeInsets.only(left: 13, right: 15);
  static const _ageGap = 16.5;
  static const _ageMaxWidth = 110.0;
  static const _ageMaxShare = 0.3;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final radius = BorderRadius.circular(CommunityTokens.rowRadius);
    return Semantics(
      hint: semanticsHint,
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            height: TipRow.height,
            padding: _padding,
            // The age may take at most 30% of the row, so a large amount
            // still fits on a 320 px phone.
            child: LayoutBuilder(
              builder:
                  (context, constraints) => Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // On narrow phones with long languages the age gives way first.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: math.min(_ageMaxWidth, constraints.maxWidth * _ageMaxShare),
                        ),
                        child: Text(
                          age,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w300,
                            color: onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: _ageGap),
                      Text(
                        formatUsd(l, amountCents),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w300,
                          color: color,
                        ),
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

/// Placeholder with the shape of a [TipRow], pulsing while the tips load.
class _TipRowSkeleton extends StatefulWidget {
  const _TipRowSkeleton();

  @override
  State<_TipRowSkeleton> createState() => _TipRowSkeletonState();
}

class _TipRowSkeletonState extends State<_TipRowSkeleton> with SingleTickerProviderStateMixin {
  // Same pulse as FeedbackCardSkeleton.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.06,
    upperBound: 0.14,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExcludeSemantics(
      child: Container(
        height: TipRow.height,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(CommunityTokens.rowRadius),
        ),
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            final color = theme.colorScheme.onSurface.withValues(alpha: _pulse.value);
            Widget bar(double width) => Container(
              width: width,
              height: 14,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
            );
            return Row(children: [bar(110), const Spacer(), bar(56), const SizedBox(width: 16), bar(44)]);
          },
        ),
      ),
    );
  }
}

/// The ▼ of the group headers: a filled triangle.
class _DownArrowPainter extends CustomPainter {
  const _DownArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path =
        Path()
          ..moveTo(0, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width / 2, size.height)
          ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DownArrowPainter old) => old.color != color;
}
