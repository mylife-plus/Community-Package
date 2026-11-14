import 'package:flutter/widgets.dart';

import 'community_localizations.dart';

/// Changes some of the package's labels for a host app. Gets the labels the
/// package would show and the app's current locale, and returns the labels
/// to show instead, usually `labels.copyWith(...)`.
///
/// Without [CommunityLocalizations.delegate] the labels are English, whatever
/// the locale.
typedef CommunityLabelOverrides =
    CommunityLocalizations Function(CommunityLocalizations labels, Locale locale);

/// The overrides from the current config, applied by
/// [CommunityLocalizations.of]. Each result is kept per language and locale,
/// so the host's function runs once, not on every build.
abstract final class LabelOverrides {
  static CommunityLabelOverrides? _current;
  static final _results = <(Type, Locale), CommunityLocalizations>{};

  static set current(CommunityLabelOverrides? overrides) {
    _current = overrides;
    _results.clear();
  }

  static CommunityLocalizations apply(CommunityLocalizations labels, Locale locale) {
    final overrides = _current;
    if (overrides == null) return labels;
    return _results[(labels.runtimeType, locale)] ??= overrides(labels, locale);
  }
}
