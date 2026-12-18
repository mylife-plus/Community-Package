import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/community_localizations.dart';
import '../../../core/theme/refresh_style.dart';
import '../../../core/widgets/community_popups.dart';
import '../../../core/widgets/refresh_buttons.dart';

/// What [showEmojiPickerSheet] closed with. A null [emoji] is "no emoji".
typedef EmojiChoice = ({String? emoji});

/// Every emoji, by category and with a search in the app's language
/// (package emoji_picker_flutter, MIT), in a sheet of the refreshed look.
/// With [selected], "no emoji" takes it away. Null when closed without a
/// choice.
Future<EmojiChoice?> showEmojiPickerSheet(BuildContext context, {String? selected}) {
  return showCommunitySheet<EmojiChoice>(
    context,
    id: EmojiPickerSheet,
    builder: (sheetContext) => EmojiPickerSheet(selected: selected),
  );
}

class EmojiPickerSheet extends StatelessWidget {
  const EmojiPickerSheet({super.key, this.selected});

  final String? selected;

  /// The emoji grid with its category bar and search button.
  static const pickerHeight = 320.0;

  @override
  Widget build(BuildContext context) {
    final l = CommunityLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final background = RefreshColors.sheet(context);
    final meta = RefreshColors.meta(context, on: background);
    final selected = this.selected;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: RefreshTokens.sheetPadding),
              child: Text(sentenceCase(l.chooseEmoji), textAlign: TextAlign.center, style: RefreshTokens.title(context)),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: pickerHeight,
              child: EmojiPicker(
                onEmojiSelected: (_, emoji) => closePopup<EmojiChoice>(context, (emoji: emoji.emoji)),
                config: Config(
                  height: pickerHeight,
                  locale: Localizations.localeOf(context),
                  customSearchIcon: Icon(Icons.search, color: meta),
                  emojiViewConfig: EmojiViewConfig(
                    columns: 8,
                    emojiSizeMax: 28,
                    backgroundColor: background,
                    gridPadding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  categoryViewConfig: CategoryViewConfig(
                    // No "recent" tab: its empty state is English only.
                    recentTabBehavior: RecentTabBehavior.NONE,
                    initCategory: Category.SMILEYS,
                    backgroundColor: background,
                    indicatorColor: scheme.primary,
                    iconColor: meta,
                    iconColorSelected: scheme.primary,
                    dividerColor: RefreshColors.faintBorder(context),
                    categoryIcons: const CategoryIcons(
                      smileyIcon: Icons.emoji_emotions_outlined,
                      animalIcon: Icons.pets_outlined,
                      foodIcon: Icons.fastfood_outlined,
                      activityIcon: Icons.sports_soccer_outlined,
                      travelIcon: Icons.location_city_outlined,
                      objectIcon: Icons.lightbulb_outline,
                      symbolIcon: Icons.emoji_symbols_outlined,
                      flagIcon: Icons.flag_outlined,
                    ),
                  ),
                  skinToneConfig: SkinToneConfig(dialogBackgroundColor: background, indicatorColor: meta),
                  bottomActionBarConfig: BottomActionBarConfig(
                    showBackspaceButton: false,
                    backgroundColor: background,
                    buttonColor: background,
                    buttonIconColor: meta,
                  ),
                  searchViewConfig: SearchViewConfig(
                    backgroundColor: background,
                    buttonIconColor: meta,
                    hintText: l.emojiSearchHint,
                    inputTextStyle: RefreshTokens.body(context),
                    hintTextStyle: RefreshTokens.body(context, color: meta),
                  ),
                ),
              ),
            ),
            if (selected != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  RefreshTokens.sheetPadding,
                  16,
                  RefreshTokens.sheetPadding,
                  0,
                ),
                child: RefreshButton(
                  label: l.noEmoji,
                  kind: RefreshButtonKind.secondary,
                  onPressed: () => closePopup<EmojiChoice>(context, (emoji: null)),
                ),
              ),
            const SizedBox(height: RefreshTokens.sheetPadding),
          ],
        ),
      ),
    );
  }
}
