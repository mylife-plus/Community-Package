import '../core/l10n/label_overrides.dart';
import 'screen_node.dart';

/// Settings a host app passes to `CommunityPackage.init`.
class CommunityConfig {
  const CommunityConfig({
    required this.backendUrl,
    required this.appId,
    this.privacyPolicyUrl,
    this.paymentLinkUrl,
    this.screens = const [],
    this.labelOverrides,
  });

  /// Base URL of the community Worker, without the `/v1` prefix.
  /// For example `https://community.<your-subdomain>.workers.dev`.
  final String backendUrl;

  /// The app's ID on the backend: its row in the `apps` table, for example
  /// `inventory`.
  final String appId;

  /// The full Privacy Policy, linked from the privacy notice. Without it the
  /// notice leaves out the link and the sentence around it.
  final String? privacyPolicyUrl;

  /// The app's Stripe Payment Link, for example
  /// `https://buy.stripe.com/...`. The 🧧 Tip button and "give a Tip" open
  /// it in the browser. Without it both are left out. The backend reads
  /// the tips by the same link's ID (`apps.payment_link_id`, see the
  /// README).
  final String? paymentLinkUrl;

  /// The app's screens, top level first, for the Problem form's screen
  /// picker. Empty: the form asks no screen.
  final List<ScreenNode> screens;

  /// Replaces some of the package's labels, for example:
  ///
  /// ```dart
  /// labelOverrides: (labels, locale) => labels.copyWith(
  ///   communityTitle: locale.languageCode == 'de' ? 'Unsere Community' : 'Our Community',
  /// ),
  /// ```
  ///
  /// Without it the package shows its own labels.
  final CommunityLabelOverrides? labelOverrides;
}
