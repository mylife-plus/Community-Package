/// The package's SVG icons, as asset paths inside this package. Load them
/// with `package: CommunityIcons.package`.
///
/// Every icon the package draws is listed in [all], and
/// test/core/community_icons_test.dart loads each one from the asset
/// bundle, so a missing or broken file fails the tests instead of the app.
abstract final class CommunityIcons {
  static const package = 'community_package';

  /// GitHub's mark, from Primer Octicons (MIT): mark-github-16.
  static const github = 'assets/icons/github.svg';

  /// The Violation popup's octagon with "!" (Settings-10), a 1.5 px line
  /// icon drawn from the export.
  static const violation = 'assets/icons/violation.svg';

  static const all = [github, violation];
}
