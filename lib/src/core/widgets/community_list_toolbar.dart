import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/community_localizations.dart';
import '../theme/refresh_style.dart';
import 'community_text_field.dart';
import 'refresh_buttons.dart';

/// The row under a list's header (Figma frames 1:426 and Settings-6): sort,
/// filter and search on the left, + on the right. Used by All Feedback and
/// by the comments of a feedback, each with its own menus.
///
/// Sort and filter turn the primary colour while they change the list.
/// Search turns the whole row into a search field with a ✗ that closes it.
class CommunityListToolbar extends StatelessWidget {
  const CommunityListToolbar({
    super.key,
    required this.sortActive,
    required this.filterActive,
    required this.onSort,
    this.onFilter,
    required this.searchOpen,
    required this.searchController,
    required this.searchHint,
    required this.onOpenSearch,
    required this.onCloseSearch,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.maxSearchLength,
    this.onAdd,
    this.addTooltip,
    this.addActive = false,
    this.addColor,
  });

  /// The list is not in its default order.
  final bool sortActive;

  /// A filter narrows the list.
  final bool filterActive;

  /// Open the sort or filter menu under the button [anchor] belongs to.
  /// No filter button when [onFilter] is null.
  final ValueChanged<BuildContext> onSort;
  final ValueChanged<BuildContext>? onFilter;

  final bool searchOpen;
  final TextEditingController searchController;
  final String searchHint;
  final VoidCallback onOpenSearch;
  final VoidCallback onCloseSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchSubmitted;
  final int maxSearchLength;

  /// The + on the right. Hidden when null.
  final VoidCallback? onAdd;
  final String? addTooltip;

  /// The + in the primary colour, while what it opened is open.
  final bool addActive;

  /// The + while not active. Defaults to the other icons' grey.
  final Color? addColor;

  /// Rounded Material icons in 48 px buttons; an active sort or filter
  /// (and the open +) gets a tonal background.
  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final idle = RefreshColors.meta(context, on: Theme.of(context).scaffoldBackgroundColor);
    final onAdd = this.onAdd;
    final onFilter = this.onFilter;
    Widget button({
      required IconData icon,
      required String? tooltip,
      required bool active,
      required VoidCallback onPressed,
    }) => RefreshIconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      tonal: active,
      selected: active,
      color: active ? scheme.primary : idle,
      iconSize: RefreshTokens.toolbarIconSize,
      icon: Icon(icon),
    );
    if (searchOpen) {
      return SizedBox(
        height: RefreshTokens.minTarget,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: onSearchChanged,
                onSubmitted: (_) => onSearchSubmitted(),
                inputFormatters: [LengthLimitingTextInputFormatter(maxSearchLength)],
                style: RefreshTokens.body(context),
                decoration: CommunityTextField.decoration(
                  context,
                  hint: searchHint,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  leading: Icon(Icons.search_rounded, size: 20, color: idle),
                ),
              ),
            ),
            const SizedBox(width: 4),
            RefreshIconButton(
              tooltip: l.closeSearch,
              onPressed: onCloseSearch,
              color: idle,
              iconSize: RefreshTokens.toolbarIconSize,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      height: RefreshTokens.minTarget,
      child: Row(
        children: [
          Builder(
            builder: (buttonContext) => button(
              icon: Icons.sort_rounded,
              tooltip: l.sortTooltip,
              active: sortActive,
              onPressed: () => onSort(buttonContext),
            ),
          ),
          if (onFilter != null) ...[
            const SizedBox(width: 4),
            Builder(
              builder: (buttonContext) => button(
                icon: Icons.filter_alt_outlined,
                tooltip: l.filterTooltip,
                active: filterActive,
                onPressed: () => onFilter(buttonContext),
              ),
            ),
          ],
          const SizedBox(width: 4),
          button(icon: Icons.search_rounded, tooltip: l.searchTooltip, active: false, onPressed: onOpenSearch),
          const Spacer(),
          if (onAdd != null)
            button(icon: Icons.add_rounded, tooltip: addTooltip, active: addActive, onPressed: onAdd),
        ],
      ),
    );
  }
}
