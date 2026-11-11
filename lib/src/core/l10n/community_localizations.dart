import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'community_localizations_de.dart';
import 'community_localizations_en.dart';
import 'community_localizations_es.dart';
import 'community_localizations_fr.dart';
import 'community_localizations_pt.dart';

/// Labels of the community screens, in the host app's language.
///
/// Each language is one subclass. Apps without [delegate] get English.
class CommunityLocalizations {
  const CommunityLocalizations({
    required this.feedbackTitle,
    required this.back,
    required this.statusPlanned,
    required this.statusInProgress,
    required this.statusDone,
    required this.justNow,
    required this.minutesAgo,
    required this.hoursAgo,
    required this.daysAgo,
    required this.monthsAgo,
    required this.yearsAgo,
    required this.costUsd,
    required this.commentCount,
    required this.reactionCount,
    required this.emptyFeedbackTitle,
    required this.emptyFeedbackBody,
    required this.errorOffline,
    required this.errorNetwork,
    required this.errorServer,
    required this.errorGeneric,
    required this.errorTooLong,
    required this.retry,
    required this.loadMoreFailed,
    required this.communityTitle,
    required this.communityIntro,
    required this.allFeedback,
    required this.privacyNotice,
    required this.privacyIntro,
    required this.privacyWhyTitle,
    required this.privacyWhyBody,
    required this.privacyWhatTitle,
    required this.privacyUnlink,
    required this.privacyDelete,
    required this.privacyRetentionTitle,
    required this.privacyRetentionBody,
    required this.privacyRightsTitle,
    required this.privacyRightsBody,
    required this.privacyPolicyBefore,
    required this.privacyPolicyLink,
    required this.privacyPolicyAfter,
    required this.yourId,
    required this.agree,
    required this.decline,
    required this.close,
    required this.rulesTitle,
    required this.ruleNoPrivateInfo,
    required this.ruleNoUnrelated,
    required this.ruleNoHate,
    required this.rulesWarning,
    required this.rulesThanks,
    required this.errorStorage,
    required this.linkFailed,
    required this.newFeedbackTitle,
    required this.chooseTopic,
    required this.typeImprovement,
    required this.typeProblem,
    required this.typeIdea,
    required this.topicHint,
    required this.improvementPrompt,
    required this.ideaPrompt,
    required this.agreeToRules,
    required this.rulesLink,
    required this.cancel,
    required this.submit,
    required this.discardTitle,
    required this.discard,
    required this.keepEditing,
    required this.postedAs,
    required this.errorRateLimited,
    required this.selectScreen,
    required this.stepHint,
    required this.problemDescriptionHint,
    required this.similarFeedback,
    required this.deviceOs,
    required this.deviceApp,
    required this.devicePhone,
    required this.appVersionShort,
    required this.sortTooltip,
    required this.filterTooltip,
    required this.searchTooltip,
    required this.closeSearch,
    required this.sortNewest,
    required this.sortOldest,
    required this.sortReactions,
    required this.sortComments,
    required this.filterType,
    required this.filterProgress,
    required this.resetFilter,
    required this.searchHint,
    required this.noMatchesTitle,
    required this.noMatchesBody,
    required this.clearSearchAndFilter,
    required this.addHeart,
    required this.removeHeart,
    required this.errorTooManyHearts,
    required this.sortReplies,
    required this.filterMine,
    required this.filterAdmin,
    required this.searchCommentsHint,
    required this.feedbackNotFound,
    required this.newCommentHint,
    required this.writeComment,
    required this.sendComment,
    required this.noCommentsTitle,
    required this.noCommentsBody,
    required this.commentDeleted,
    required this.edited,
    required this.showOriginal,
    required this.showTranslation,
    required this.showReplies,
    required this.hideReplies,
    required this.reply,
    required this.editComment,
    required this.editCommentTitle,
    required this.save,
    required this.delete,
    required this.keep,
    required this.deleteCommentTitle,
    required this.deleteCommentKeepsReplies,
    required this.commentNotFound,
    required this.errorTooManyComments,
    required this.offlineShowingSaved,
    required this.loadMoreCommentsFailed,
    required this.screenCommunity,
    required this.screenAllFeedback,
    required this.screenFeedbackDetail,
    required this.screenNewFeedback,
    required this.adminLoginTitle,
    required this.adminEmail,
    required this.adminPassword,
    required this.logIn,
    required this.adminLoginFailed,
    required this.adminTooManyLogins,
    required this.adminSignedIn,
    required this.logOut,
    required this.adminLoginExpired,
    required this.adminLabel,
    required this.editFeedback,
    required this.editFeedbackTitle,
    required this.progress,
    required this.cost,
    required this.githubIssueLink,
    required this.noStatus,
    required this.invalidCost,
    required this.invalidGithubLink,
    required this.deleteFeedbackTitle,
    required this.feedbackDeleted,
    required this.timeline,
    required this.timelineCreated,
    required this.timelineEdited,
    required this.openGithubIssue,
    required this.blockUser,
    required this.violationTitle,
    required this.selectViolation,
    required this.blockUserFor,
    required this.violationPrivateInfo,
    required this.violationUnrelated,
    required this.violationHate,
    required this.pickViolation,
    required this.userBlocked,
    required this.blockNoAuthor,
    required this.blockedTitle,
    required this.blockedReason,
    required this.blockedUntil,
    required this.daysUnit,
    required this.invalidBlockDays,
    required this.blockedFeedback,
    required this.blockedComment,
    required this.typeFieldLabel,
    required this.feedbackKept,
    required this.screenMyHistory,
    required this.myHistoryTitle,
    required this.unreadUpdates,
    required this.newComments,
    required this.newStatus,
    required this.unreadCount,
    required this.unlinkId,
    required this.unlinkConfirm,
    required this.unlinked,
    required this.emptyHistoryTitle,
    required this.emptyHistoryBody,
    required this.followProgress,
    required this.screenProgress,
    required this.emptyProgressTitle,
    required this.emptyProgressBody,
    required this.costsTips,
    required this.costsTab,
    required this.tipsTab,
    required this.total,
    required this.giveTip,
    required this.tipButton,
    required this.emptyCostsTitle,
    required this.emptyCostsBody,
    required this.emptyTipsTitle,
    required this.emptyTipsBody,
    required this.tipsJustChecked,
    required this.tipsCheckFailed,
    required this.today,
    required this.addCost,
    required this.addTip,
    required this.date,
    required this.category,
    required this.description,
    required this.tipTitle,
    required this.tipAmount,
    required this.newCategory,
    required this.categoryName,
    required this.chooseEmoji,
    required this.enterDescription,
    required this.enterTitle,
    required this.enterName,
    required this.deleteCostTitle,
    required this.deleteTipTitle,
    required this.monthNames,
  });

  /// Add to the host app's `localizationsDelegates`.
  static const LocalizationsDelegate<CommunityLocalizations> delegate =
      _CommunityLocalizationsDelegate();

  /// The labels for [locale]'s language (any region), else English.
  static CommunityLocalizations forLocale(Locale locale) => switch (locale.languageCode) {
    'de' => const CommunityLocalizationsDe(),
    'es' => const CommunityLocalizationsEs(),
    'fr' => const CommunityLocalizationsFr(),
    'pt' => const CommunityLocalizationsPt(),
    _ => const CommunityLocalizationsEn(),
  };

  /// The labels for [context], falling back to English.
  static CommunityLocalizations of(BuildContext context) =>
      Localizations.of<CommunityLocalizations>(context, CommunityLocalizations) ??
      const CommunityLocalizationsEn();

  final String feedbackTitle;
  final String back;
  final String statusPlanned;
  final String statusInProgress;
  final String statusDone;
  final String justNow;
  final String Function(int minutes) minutesAgo;
  final String Function(int hours) hoursAgo;
  final String Function(int days) daysAgo;
  final String Function(int months) monthsAgo;
  final String Function(int years) yearsAgo;

  /// A USD amount, already formatted, for example `50` or `12.50`.
  final String Function(String amount) costUsd;

  /// For screen readers.
  final String Function(int count) commentCount;

  /// For screen readers.
  final String Function(int count) reactionCount;
  final String emptyFeedbackTitle;
  final String emptyFeedbackBody;
  final String errorOffline;
  final String errorNetwork;
  final String errorServer;
  final String errorGeneric;

  /// When the backend rejects a text as longer than [max] characters, for
  /// example from an older app version with a higher limit.
  final String Function(int max) errorTooLong;
  final String retry;
  final String loadMoreFailed;

  // Community App screen.
  final String communityTitle;
  final String communityIntro;
  final String allFeedback;

  // Privacy notice. Each heading is bold, followed by its body text.
  final String privacyNotice;
  final String privacyIntro;
  final String privacyWhyTitle;
  final String privacyWhyBody;
  final String privacyWhatTitle;
  final String privacyUnlink;
  final String privacyDelete;
  final String privacyRetentionTitle;
  final String privacyRetentionBody;
  final String privacyRightsTitle;
  final String privacyRightsBody;

  /// "Read our full [privacyPolicyLink] for details.", split around the link.
  final String privacyPolicyBefore;
  final String privacyPolicyLink;
  final String privacyPolicyAfter;

  /// The user's anonymous ID, shown once they agreed.
  final String Function(String id) yourId;
  final String agree;
  final String decline;
  final String close;

  // Community rules.
  final String rulesTitle;
  final String ruleNoPrivateInfo;
  final String ruleNoUnrelated;
  final String ruleNoHate;
  final String rulesWarning;
  final String rulesThanks;

  final String errorStorage;
  final String linkFailed;

  // New Feedback.
  final String newFeedbackTitle;
  final String chooseTopic;
  final String typeImprovement;
  final String typeProblem;
  final String typeIdea;

  /// In the text field while no topic is chosen yet.
  final String topicHint;

  /// In the text field, per chosen topic.
  final String improvementPrompt;
  final String ideaPrompt;

  /// Opens the rules before the user agreed; [rulesLink] after.
  final String agreeToRules;
  final String rulesLink;
  final String cancel;
  final String submit;

  /// Asked when the user leaves the form with text in it.
  final String discardTitle;
  final String discard;
  final String keepEditing;

  /// After submitting, with the new post's number.
  final String Function(int number) postedAs;
  final String errorRateLimited;

  // Problem form.
  /// The screen picker's field before a screen is chosen, and its title.
  final String selectScreen;

  /// In an empty step field, after the step's number.
  final String stepHint;

  /// In the optional "what went wrong" field.
  final String problemDescriptionHint;

  /// Heading of the similar feedback list under the New Feedback fields.
  final String similarFeedback;

  /// Labels of the read-only device boxes.
  final String deviceOs;
  final String deviceApp;
  final String devicePhone;

  /// The app version on a Problem card, for example `App 3.2.0`.
  final String Function(String version) appVersionShort;

  // List toolbar.
  /// Tooltips of the toolbar buttons.
  final String sortTooltip;
  final String filterTooltip;
  final String searchTooltip;
  final String closeSearch;

  /// The sort options.
  final String sortNewest;
  final String sortOldest;
  final String sortReactions;
  final String sortComments;

  /// Group titles in the filter, and the row that clears it.
  final String filterType;
  final String filterProgress;
  final String resetFilter;

  /// In the search field.
  final String searchHint;

  /// When a search or filter finds nothing, with a button that clears both.
  final String noMatchesTitle;
  final String noMatchesBody;
  final String clearSearchAndFilter;

  /// For screen readers, on the heart button.
  final String addHeart;
  final String removeHeart;

  /// When hearts hit the rate limit.
  final String errorTooManyHearts;

  // Feedback detail and comments.
  /// The comment sort option and filters.
  final String sortReplies;
  final String filterMine;
  final String filterAdmin;

  /// In the comment search field.
  final String searchCommentsHint;

  /// The detail screen of feedback that was deleted.
  final String feedbackNotFound;

  /// In the new comment and reply fields.
  final String newCommentHint;

  /// Tooltip of the + that opens the new comment field.
  final String writeComment;

  /// The send button inside a comment field.
  final String sendComment;

  /// A feedback without comments.
  final String noCommentsTitle;
  final String noCommentsBody;

  /// In place of a deleted comment that still has replies.
  final String commentDeleted;

  /// After the age of an edited comment: `3d ago · edited`.
  final String edited;

  /// Under a post or comment shown in the reader's language: shows the
  /// text as it was written.
  final String showOriginal;

  /// Under a post or comment shown as it was written: back to the
  /// reader's language.
  final String showTranslation;

  /// For screen readers, on the replies chip.
  final String Function(int count) showReplies;
  final String hideReplies;

  /// For screen readers, on the chip of a comment without replies.
  final String reply;

  /// The ✏️ on the user's own comments, and the sheet it opens.
  final String editComment;
  final String editCommentTitle;
  final String save;
  final String delete;
  final String keep;

  /// Asked before deleting a comment, without and with replies.
  final String deleteCommentTitle;
  final String deleteCommentKeepsReplies;
  final String commentNotFound;

  /// When comments hit the rate limit.
  final String errorTooManyComments;

  /// The bar under the app bar while saved data is shown without a
  /// connection.
  final String offlineShowingSaved;

  /// Under the comments when the next page failed.
  final String loadMoreCommentsFailed;

  /// The package's own screens in the Problem form's screen picker and in
  /// screen paths. "Community App" uses [communityTitle].
  final String screenCommunity;
  final String screenAllFeedback;
  final String screenFeedbackDetail;
  final String screenNewFeedback;

  /// The admin login popup, opened by a long-press on the Community App title.
  final String adminLoginTitle;
  final String adminEmail;
  final String adminPassword;
  final String logIn;
  final String adminLoginFailed;
  final String adminTooManyLogins;

  /// Title of the popup a long-press opens while signed in as admin.
  final String adminSignedIn;
  final String logOut;

  /// The server no longer accepts the admin login (password or secret changed).
  final String adminLoginExpired;

  /// Marks comments written by the admin.
  final String adminLabel;

  /// Tooltip of the ✏️ on the detail card (admin).
  final String editFeedback;
  final String editFeedbackTitle;
  final String progress;
  final String cost;
  final String githubIssueLink;

  /// The Progress option that clears the status.
  final String noStatus;
  final String invalidCost;
  final String invalidGithubLink;
  final String deleteFeedbackTitle;
  final String feedbackDeleted;
  final String timeline;
  final String timelineCreated;
  final String timelineEdited;
  final String openGithubIssue;

  /// Admin: the 🚫 in the edit sheets, and the Violation popup (Settings-10).
  final String blockUser;
  final String violationTitle;
  final String selectViolation;
  final String blockUserFor;

  /// After the number of days, for example the "d" of "7 d".
  final String daysUnit;
  final String invalidBlockDays;

  /// The rules a block can name, as violations.
  final String violationPrivateInfo;
  final String violationUnrelated;
  final String violationHate;
  final String pickViolation;
  final String userBlocked;

  /// The admin tried to block content without an author (unlinked).
  final String blockNoAuthor;

  /// The popup a blocked user sees when posting.
  final String blockedTitle;
  final String blockedReason;
  final String blockedUntil;
  final String Function(int number) blockedFeedback;
  final String Function(int number) blockedComment;

  /// The Edit Feedback sheet: the label inside the Type box.
  final String typeFieldLabel;

  /// The author tried to delete feedback that got a status meanwhile.
  final String feedbackKept;

  /// My History: the picker entry and the header button's tooltip, and
  /// the screen title (Settings-16).
  final String screenMyHistory;
  final String myHistoryTitle;

  /// Read out for the blue dots: on a card or the My History icon, on 💬,
  /// and after the status.
  final String unreadUpdates;
  final String newComments;
  final String newStatus;

  /// Read out for the blue count on the "all Feedback" row.
  final String Function(int count) unreadCount;

  /// The 🗑 in My History and the Unlink popup (requirements doc text,
  /// with the user's ID).
  final String unlinkId;
  final String Function(String id) unlinkConfirm;
  final String unlinked;
  final String emptyHistoryTitle;
  final String emptyHistoryBody;

  /// Follow the Progress (Settings-23): the Community App row, the picker
  /// entry and the empty list. The screen title is [progress].
  final String followProgress;
  final String screenProgress;
  final String emptyProgressTitle;
  final String emptyProgressBody;

  /// Costs & Tips (Settings-19, -21): the screen title, the Community App
  /// row and the picker entry; the two tabs; the Total row.
  final String costsTips;
  final String costsTab;
  final String tipsTab;
  final String total;

  /// The Community App row (Hashtag Groups) and the 🧧 header button's
  /// tooltip. Both open the app's Stripe Payment Link.
  final String giveTip;
  final String tipButton;

  final String emptyCostsTitle;
  final String emptyCostsBody;
  final String emptyTipsTitle;
  final String emptyTipsBody;

  /// After a pull-to-refresh of the Tips tab: Stripe was read less than a
  /// minute ago (it is read at most once a minute), or could not be read.
  final String tipsJustChecked;
  final String tipsCheckFailed;

  /// The age of a manual cost or tip added today (they have a day only).
  final String today;

  /// The admin's add Cost and add Tip sheets (Settings-20, -22), and the
  /// new Category popup.
  final String addCost;
  final String addTip;
  final String date;
  final String category;
  final String description;
  final String tipTitle;
  final String tipAmount;
  final String newCategory;
  final String categoryName;
  final String chooseEmoji;
  final String enterDescription;
  final String enterTitle;
  final String enterName;

  /// Asked before the admin deletes a manual cost or tip.
  final String deleteCostTitle;
  final String deleteTipTitle;

  /// January to December, for the month headers of the Tips tab.
  final List<String> monthNames;
}

class _CommunityLocalizationsDelegate extends LocalizationsDelegate<CommunityLocalizations> {
  const _CommunityLocalizationsDelegate();

  // Every locale is accepted: languages without their own labels get
  // English, so no host locale triggers Flutter's "not supported" warning.
  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CommunityLocalizations> load(Locale locale) =>
      SynchronousFuture(CommunityLocalizations.forLocale(locale));

  @override
  bool shouldReload(_CommunityLocalizationsDelegate old) => false;
}
