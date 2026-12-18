
import 'package:flutter/material.dart';

import '../../../core/di/community_dependencies.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/l10n/community_localizations.dart';
import '../../../core/navigation/community_navigator.dart';
import '../../../core/state/loading_state.dart';
import '../../../core/theme/community_tokens.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/community_app_bar.dart';
import '../../../core/widgets/community_message.dart';
import '../../../core/widgets/community_offline_banner.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/community_segmented_switch.dart';
import '../../../core/widgets/controller_scope.dart';
import '../../../core/widgets/emoji_text.dart';
import '../../../core/widgets/feedback_card.dart';
import '../../../core/widgets/feedback_card_skeleton.dart';
import '../../../core/widgets/refresh_buttons.dart';
import '../../../core/widgets/scroll_to_top.dart';
import '../../../data/models/costs_tips.dart';
import '../../../data/models/feedback_item.dart';
import '../../privacy/presentation/post_gate.dart';
import 'add_cost_tip_sheets.dart';
import 'costs_tips_controller.dart';

/// The add and edit Cost or Tip sheets: one at a time.
const _costTipSheetId = 'cost or tip sheet';

/// Costs & Tips (Settings-19, -21): the Tip button opens the app's Stripe
/// Payment Link; the switch shows the costs (feedback with a cost set by
/// the admin) or the tips by year and month. All amounts in the backend's
/// one currency.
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

  // The refreshed look: on the 8 pt grid, rows 48 high.
  static const _switchTop = 8.0;
  static const _totalRowTop = 8.0;
  static const _totalRowHeight = RefreshTokens.minTarget;
  static const _totalGap = 12.0;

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
                    child: ScrollToTop(
                      child:
                          controller.tab == CostsTipsTab.costs
                              ? _CostsBody(
                                controller: controller,
                                onRefresh: () => _refresh(context, controller),
                                onReact: (item) => _react(context, controller, item),
                                onEdit: (cost) => _editCost(context, controller, cost),
                              )
                              : _TipsBody(
                                controller: controller,
                                onRefresh: () => _refresh(context, controller),
                                onEdit: (tip) => _editTip(context, controller, tip),
                              ),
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
      id: _costTipSheetId,
      barrierColor: CommunityTokens.addSheetScrim,
      builder:
          (_) =>
              controller.tab == CostsTipsTab.costs
                  ? AddCostSheet(
                    currency: controller.costs?.currency ?? defaultCurrency,
                    loadCategories: controller.loadCategories,
                    addCategory: controller.addCategory,
                    onSave: controller.addCost,
                  )
                  : AddTipSheet(currency: controller.tips?.currency ?? defaultCurrency, onSave: controller.addTip),
    );
  }

  /// The admin tapping a cost they added: the add Cost sheet with its
  /// values, to change them or delete it.
  Future<void> _editCost(BuildContext context, CostsTipsController controller, ManualCost cost) {
    return showCommunitySheet<void>(
      context,
      id: _costTipSheetId,
      barrierColor: CommunityTokens.addSheetScrim,
      builder: (_) => AddCostSheet(
        currency: controller.costs?.currency ?? defaultCurrency,
        loadCategories: controller.loadCategories,
        addCategory: controller.addCategory,
        initial: cost,
        onSave: (edited) => controller.updateCost(cost, edited),
        onDelete: () => controller.deleteCost(cost),
      ),
    );
  }

  /// The same for a tip they added. Stripe tips can't be tapped.
  Future<void> _editTip(BuildContext context, CostsTipsController controller, Tip tip) {
    return showCommunitySheet<void>(
      context,
      id: _costTipSheetId,
      barrierColor: CommunityTokens.addSheetScrim,
      builder: (_) => AddTipSheet(
        currency: controller.tips?.currency ?? defaultCurrency,
        initial: tip,
        onSave: (edited) => controller.updateTip(tip, edited),
        onDelete: () => controller.deleteTip(tip),
      ),
    );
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

/// The Tip header button (Settings-19, refreshed look): a round tonal 48
/// button with a line coffee icon, like the My History button. The 🧧
/// emoji stays only as a list marker.
class TipButton extends StatelessWidget {
  const TipButton({super.key, required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  static const icon = Icons.coffee_outlined;

  /// The button to the screen's right edge, as on the other headers.
  static const endGap = 8.0;

  @override
  Widget build(BuildContext context) =>
      RefreshIconButton(tooltip: tooltip, onPressed: onPressed, tonal: true, icon: const Icon(icon));
}

/// The Costs / Tips switch (Settings-19, refreshed look).
class CostsTipsSwitch extends StatelessWidget {
  const CostsTipsSwitch({super.key, required this.selected, required this.onSelected});

  final CostsTipsTab selected;
  final ValueChanged<CostsTipsTab> onSelected;

  static const size = CommunitySegmentedSwitch.size;

  /// The selected half's fill: primary at 14% over the track.
  static Color selectedFill(BuildContext context) => CommunitySegmentedSwitch.selectedFill(context);

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return CommunitySegmentedSwitch<CostsTipsTab>(
      segments: [
        (value: CostsTipsTab.costs, emoji: '💰', label: l.costsTab),
        (value: CostsTipsTab.tips, emoji: '🧧', label: l.tipsTab),
      ],
      selected: selected,
      onSelected: onSelected,
    );
  }
}

/// "Total" and the tab's total, centred: red for costs, green for tips.
/// For the admin, a round 48 + at the right (refreshed look, a line icon
/// like the toolbar's).
class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.controller, required this.onAdd});

  final CostsTipsController controller;
  final VoidCallback onAdd;

  /// The + button to the screen's right edge, as in the headers.
  static const _addRight = 8.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = CommunityColors.of(context);
    final isCosts = controller.tab == CostsTipsTab.costs;
    final totalCents = isCosts ? controller.costs?.totalCents : controller.tips?.totalCents;
    if (totalCents == null) return const SizedBox.shrink();
    final currency = (isCosts ? controller.costs?.currency : controller.tips?.currency) ?? defaultCurrency;
    final background = theme.scaffoldBackgroundColor;
    final amountColor = RefreshColors.readable(
      isCosts ? colors.cost : colors.tip,
      theme.colorScheme.onSurface,
      background,
      4.5,
    );
    final total = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l.total, style: RefreshTokens.title(context)),
        const SizedBox(width: CostsTipsScreen._totalGap),
        Text(formatAmount(l, totalCents, currency), style: RefreshTokens.title(context, color: amountColor)),
      ],
    );
    if (!controller.isAdmin) return Center(child: total);
    return Stack(
      children: [
        // Room for the + on both sides keeps the total centred.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _addRight + RefreshTokens.minTarget),
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: total)),
        ),
        Positioned(
          right: _addRight,
          top: 0,
          bottom: 0,
          child: Center(
            child: RefreshIconButton(
              tooltip: isCosts ? l.addCost : l.addTip,
              onPressed: onAdd,
              iconSize: RefreshTokens.toolbarIconSize,
              color: RefreshColors.meta(context, on: theme.scaffoldBackgroundColor),
              icon: const Icon(Icons.add_rounded),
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

class _CostsBody extends StatelessWidget {
  const _CostsBody({required this.controller, required this.onRefresh, required this.onReact, required this.onEdit});

  final CostsTipsController controller;
  final Future<void> Function() onRefresh;
  final ValueChanged<FeedbackItem> onReact;
  final ValueChanged<ManualCost> onEdit;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    switch (controller.costsState) {
      case LoadingState.idle:
      case LoadingState.loading:
      case LoadingState.loadingMore:
        return const _GroupsSkeleton(row: FeedbackCardSkeleton());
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
        final currency = controller.costs?.currency ?? defaultCurrency;
        return YearGroupsList(
          onRefresh: onRefresh,
          years: _sections(
            context,
            controller: controller,
            tab: CostsTipsTab.costs,
            years: controller.costYears,
            color: CommunityColors.of(context).cost,
            currency: currency,
            row: (entry) => switch (entry) {
              FeedbackCostEntry(:final item) => FeedbackCard(
                key: ValueKey(item.number),
                item: item,
                onTap: () => CommunityNavigator.openFeedbackDetail(context, item.number),
                onReact: () => onReact(item),
              ),
              ManualCostEntry(:final cost) => ManualCostRow(
                key: ValueKey('cost-${cost.id}'),
                cost: cost,
                currency: currency,
                onTap: controller.isAdmin ? () => onEdit(cost) : null,
              ),
            },
          ),
        );
    }
  }
}

class _TipsBody extends StatelessWidget {
  const _TipsBody({required this.controller, required this.onRefresh, required this.onEdit});

  final CostsTipsController controller;
  final Future<void> Function() onRefresh;
  final ValueChanged<Tip> onEdit;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    switch (controller.tipsState) {
      case LoadingState.idle:
      case LoadingState.loading:
      case LoadingState.loadingMore:
        return const _GroupsSkeleton(row: _TipRowSkeleton());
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
        final currency = controller.tips?.currency ?? defaultCurrency;
        return YearGroupsList(
          onRefresh: onRefresh,
          years: _sections(
            context,
            controller: controller,
            tab: CostsTipsTab.tips,
            years: controller.tipYears,
            color: CommunityColors.of(context).tip,
            currency: currency,
            row: (tip) => TipRow(
              tip: tip,
              currency: currency,
              onTap: controller.isAdmin && tip.manual ? () => onEdit(tip) : null,
            ),
          ),
        );
    }
  }
}

/// What a tab shows while it loads, in the list's own layout: a year
/// header, a month header and three [row]s, so nothing jumps when the list
/// comes.
class _GroupsSkeleton extends StatelessWidget {
  const _GroupsSkeleton({required this.row});

  final Widget row;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        RefreshTokens.screenPadding,
        AmountGroupHeader.listTop,
        RefreshTokens.screenPadding,
        0,
      ),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const _HeaderSkeleton(labelWidth: 48),
        const _HeaderSkeleton(labelWidth: 96),
        const SizedBox(height: AmountGroupHeader.firstRowGap),
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: AmountGroupHeader.rowGap),
          row,
        ],
      ],
    );
  }
}

/// Placeholder with the shape of an [AmountGroupHeader]: the label on the
/// left and the total on the right, pulsing like the rows.
class _HeaderSkeleton extends StatefulWidget {
  const _HeaderSkeleton({required this.labelWidth});

  final double labelWidth;

  @override
  State<_HeaderSkeleton> createState() => _HeaderSkeletonState();
}

class _HeaderSkeletonState extends State<_HeaderSkeleton> with SingleTickerProviderStateMixin {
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
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return ExcludeSemantics(
      child: SizedBox(
        height: AmountGroupHeader.height,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            final color = onSurface.withValues(alpha: _pulse.value);
            Widget bar(double width) => Container(
              width: width,
              height: 16,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
            );
            return Row(children: [bar(widget.labelWidth), const Spacer(), bar(64)]);
          },
        ),
      ),
    );
  }
}

/// [years] of [tab] as sections: the year's header, then each month's
/// header and its [row]s, unless collapsed. Totals in [color].
List<YearSection> _sections<T>(
  BuildContext context, {
  required CostsTipsController controller,
  required CostsTipsTab tab,
  required List<YearGroup<T>> years,
  required Color color,
  required String currency,
  required Widget Function(T row) row,
}) {
  final l = CommunityLocalizations.of(context);
  final sections = <YearSection>[];
  for (final year in years) {
    final yearCollapsed = controller.isYearCollapsed(tab, year.year);
    final rows = <Widget>[];
    sections.add((
      year: year.year,
      header: AmountGroupHeader(
        label: '${year.year}',
        totalCents: year.totalCents,
        currency: currency,
        color: color,
        collapsed: yearCollapsed,
        onTap: () => controller.toggleYear(tab, year.year),
      ),
      rows: rows,
    ));
    if (yearCollapsed) continue;
    for (final month in year.months) {
      final monthCollapsed = controller.isMonthCollapsed(tab, month.year, month.month);
      rows.add(
        AmountGroupHeader(
          label: l.monthNames[month.month - 1],
          totalCents: month.totalCents,
          currency: currency,
          color: color,
          collapsed: monthCollapsed,
          onTap: () => controller.toggleMonth(tab, month.year, month.month),
        ),
      );
      if (monthCollapsed) continue;
      rows.add(const SizedBox(height: AmountGroupHeader.firstRowGap));
      for (final entry in month.rows) {
        rows
          ..add(row(entry))
          ..add(const SizedBox(height: AmountGroupHeader.rowGap));
      }
    }
  }
  return sections;
}

/// One year of a grouped list: its header, then its rows (month headers
/// and cards), in order.
typedef YearSection = ({int year, Widget header, List<Widget> rows});

/// A list grouped by year, with pull-to-refresh. Each year's header stays
/// pinned at the top while its year scrolls under it, and the next year's
/// header pushes it away: a [SliverMainAxisGroup] moves its pinned header
/// up once the group's end reaches it (rendering/sliver_group.dart,
/// RenderSliverMainAxisGroup.performLayout).
class YearGroupsList extends StatelessWidget {
  const YearGroupsList({super.key, required this.onRefresh, required this.years});

  final Future<void> Function() onRefresh;
  final List<YearSection> years;

  static const _sides = EdgeInsets.symmetric(horizontal: RefreshTokens.screenPadding);

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: AmountGroupHeader.listTop)),
          for (final year in years)
            SliverMainAxisGroup(
              key: ValueKey(year.year),
              slivers: [
                SliverPersistentHeader(pinned: true, delegate: _PinnedHeader(year.header)),
                SliverPadding(padding: _sides, sliver: SliverList.list(children: year.rows)),
              ],
            ),
          const SliverToBoxAdapter(child: SizedBox(height: RefreshTokens.screenPadding * 2)),
        ],
      ),
    );
  }
}

/// A year header pinned over the rows: on the screen's background, so the
/// rows scroll out of sight under it, and on its own [Material], so its
/// ripple shows.
class _PinnedHeader extends SliverPersistentHeaderDelegate {
  _PinnedHeader(this.header);

  final Widget header;

  @override
  double get minExtent => AmountGroupHeader.height;

  @override
  double get maxExtent => AmountGroupHeader.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Material(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: Padding(padding: YearGroupsList._sides, child: header),
  );

  @override
  bool shouldRebuild(_PinnedHeader oldDelegate) => oldDelegate.header != header;
}

/// A year or month header of the Tips and Costs tabs (Settings-21,
/// refreshed look): label and a rounded chevron in the secondary text
/// colour, the group's total right in [color] (green for tips, red for
/// costs, as their Total), 15 SemiBold, 48 high with a ripple. Tapping it
/// collapses or expands the group. Months start where their year starts,
/// as in Figma, and every header is spaced the same. The label starts and
/// the total ends at the cards' edges, so the headers and the cards line
/// up on both sides.
class AmountGroupHeader extends StatelessWidget {
  const AmountGroupHeader({
    super.key,
    required this.label,
    required this.totalCents,
    required this.currency,
    required this.color,
    required this.collapsed,
    required this.onTap,
  });

  final String label;
  final int totalCents;

  /// The amounts' currency, a lowercase ISO code.
  final String currency;

  /// The tab's colour, darkened or lightened to read at 4.5:1.
  final Color color;
  final bool collapsed;
  final VoidCallback onTap;

  static const height = RefreshTokens.minTarget;
  static const listTop = 8.0;

  /// Between the month header and its first tip.
  static const firstRowGap = 4.0;

  /// Between tips.
  static const rowGap = RefreshTokens.cardGap;

  static const _chevronGap = 4.0;
  static const _chevronSize = 22.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final theme = Theme.of(context);
    final background = theme.scaffoldBackgroundColor;
    final grey = RefreshColors.meta(context, on: background);
    final total = RefreshColors.readable(color, theme.colorScheme.onSurface, background, 4.5);
    return Semantics(
      button: true,
      expanded: !collapsed,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RefreshTokens.controlRadius),
        child: SizedBox(
          height: height,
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
                        style: RefreshTokens.body(context, color: grey, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: _chevronGap),
                    AnimatedRotation(
                      turns: collapsed ? -0.25 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: Icon(Icons.expand_more_rounded, size: _chevronSize, color: grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatAmount(l, totalCents, currency),
                style: RefreshTokens.body(context, color: total, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tip, as a card like the feedback cards: the name (with its own
/// emoji) and the age on the top line, then the amount in green. [onTap]
/// is the admin editing a manual tip.
class TipRow extends StatelessWidget {
  const TipRow({super.key, required this.tip, required this.currency, this.onTap});

  final Tip tip;

  /// The tip's currency, a lowercase ISO code.
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return AmountRow(
      label: tip.name,
      age: tip.manual ? formatDayAge(l, tip.localTime) : formatAge(l, tip.createdAt),
      amountCents: tip.amountCents,
      currency: currency,
      color: CommunityColors.of(context).tip,
      onTap: onTap,
    );
  }
}

/// A cost the admin added that belongs to no feedback, as a card like the
/// feedback cards: the category's emoji and name and the age on top, the
/// description in full, then "💰 amount" in red as on a feedback card.
/// [onTap] is the admin editing it.
class ManualCostRow extends StatelessWidget {
  const ManualCostRow({super.key, required this.cost, required this.currency, this.onTap});

  final ManualCost cost;

  /// The cost's currency, a lowercase ISO code.
  final String currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    return AmountRow(
      emoji: cost.category.emoji,
      meta: cost.category.name,
      label: cost.description,
      age: formatDayAge(l, cost.day),
      amountCents: cost.amountCents,
      amountEmoji: '💰',
      currency: currency,
      color: CommunityColors.of(context).cost,
      onTap: onTap,
    );
  }
}

/// The card of [TipRow] and [ManualCostRow], in the feedback card's look:
/// card colour, radius 16, a faint edge, 16 inside; a top line at least 48
/// high with the age at its end; the [label] in the body size, never cut
/// off; the amount in the feedback card's cost size. With an [emoji] or a
/// [meta] they start the top line and the label goes below it; without
/// them (a tip) the label is on the top line.
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.label,
    required this.age,
    required this.amountCents,
    required this.currency,
    required this.color,
    this.emoji,
    this.meta,
    this.amountEmoji,
    this.onTap,
  });

  final String label;
  final String age;
  final int amountCents;

  /// The amount's currency, a lowercase ISO code.
  final String currency;

  /// The amount's colour, raised to 4.5:1 on the card when needed.
  final Color color;

  /// Before [meta] on the top line.
  final String? emoji;

  /// A cost's category, after [emoji].
  final String? meta;

  /// Before the amount, like the 💰 on a feedback card.
  final String? amountEmoji;
  final VoidCallback? onTap;

  static const _emojiGap = 8.0;
  static const _ageGap = 12.0;
  static const _amountGap = 12.0;

  /// Above and below a label on the top line.
  static const _inlinePadding = 12.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final card = RefreshColors.card(context);
    final metaStyle = RefreshTokens.meta(context, on: card);
    final emoji = this.emoji;
    final meta = this.meta;
    final amountEmoji = this.amountEmoji;
    final inline = emoji == null && meta == null;
    final amountStyle = RefreshTokens.meta(
      context,
      color: RefreshColors.readable(color, scheme.onSurface, card, 4.5),
      weight: FontWeight.w600,
    )?.copyWith(fontSize: RefreshTokens.countTextSize);
    return Material(
      color: card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
        side: BorderSide(color: RefreshColors.faintBorder(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            RefreshTokens.cardPadding,
            0,
            RefreshTokens.cardPadding,
            RefreshTokens.cardPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (inline)
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: RefreshTokens.minTarget),
                  // One line sits in the middle of the 48; a longer label
                  // grows the line, with the age beside its first line.
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    heightFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: _inlinePadding),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(child: Text(label, style: RefreshTokens.body(context))),
                          const SizedBox(width: _ageGap),
                          Text(age, style: metaStyle),
                        ],
                      ),
                    ),
                  ),
                )
              else ...[
                SizedBox(
                  height: RefreshTokens.minTarget,
                  child: Row(
                    children: [
                      if (emoji != null) ...[
                        EmojiText(emoji, size: 20),
                        const SizedBox(width: _emojiGap),
                      ],
                      Expanded(
                        child: meta == null
                            ? const SizedBox.shrink()
                            : Text(
                                meta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: metaStyle?.copyWith(fontWeight: FontWeight.w600),
                              ),
                      ),
                      const SizedBox(width: _ageGap),
                      Text(age, style: metaStyle),
                    ],
                  ),
                ),
                Text(label, style: RefreshTokens.body(context)),
                const SizedBox(height: _amountGap),
              ],
              Text.rich(
                style: amountStyle,
                TextSpan(
                  children: [
                    if (amountEmoji != null) ...[
                      TextSpan(text: amountEmoji, style: emojiStyle(RefreshTokens.countEmojiSize)),
                      const TextSpan(text: ' '),
                    ],
                    TextSpan(text: formatAmount(l, amountCents, currency)),
                  ],
                ),
              ),
            ],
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
        padding: const EdgeInsets.fromLTRB(
          RefreshTokens.cardPadding,
          0,
          RefreshTokens.cardPadding,
          RefreshTokens.cardPadding,
        ),
        decoration: BoxDecoration(
          color: RefreshColors.card(context),
          border: Border.all(color: RefreshColors.faintBorder(context)),
          borderRadius: BorderRadius.circular(RefreshTokens.cardRadius),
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
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: RefreshTokens.minTarget,
                  child: Row(children: [bar(160), const Spacer(), bar(44)]),
                ),
                bar(56),
              ],
            );
          },
        ),
      ),
    );
  }
}
