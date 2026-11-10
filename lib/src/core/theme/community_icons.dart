/// The package's SVG icons, as asset paths inside this package. Load them
/// with `package: CommunityIcons.package`.
///
/// Every icon the package draws is listed in [all], and
/// test/core/community_icons_test.dart loads each one from the asset
/// bundle, so a missing or broken file fails the tests instead of the app.
abstract final class CommunityIcons {
  static const package = 'community_package';

  static const add = 'assets/icons/add.svg';
  static const arrowLeft = 'assets/icons/arrow_left.svg';
  static const arrowRight = 'assets/icons/arrow_right.svg';
  static const filter = 'assets/icons/filter.svg';

  /// GitHub's mark, from Primer Octicons (MIT): mark-github-16.
  static const github = 'assets/icons/github.svg';

  /// The Violation popup's field icons (Settings-10): an octagon with "!"
  /// and a person, 1.5 px line icons drawn from the export. The person is
  /// also My History's icon (Settings-15, -16).
  static const person = 'assets/icons/person.svg';
  static const search = 'assets/icons/search.svg';
  static const sort = 'assets/icons/sort.svg';
  static const violation = 'assets/icons/violation.svg';

  /// The 🗑 that opens the Unlink popup in My History (Settings-17), a
  /// 1.5 px line icon drawn from the export.
  static const trash = 'assets/icons/trash.svg';

  static const all = [add, arrowLeft, arrowRight, filter, github, person, search, sort, trash, violation];
}
