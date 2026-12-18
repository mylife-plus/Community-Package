import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'community_localizations_de.dart';
import 'community_localizations_en.dart';
import 'community_localizations_es.dart';
import 'community_localizations_fr.dart';
import 'community_localizations_pt.dart';
import 'label_overrides.dart';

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
    required this.costAmount,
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
    required this.selectScreenOptional,
    required this.stepHint,
    required this.problemDescriptionHint,
    required this.similarFeedback,
    required this.similarSearching,
    required this.noSimilarFeedback,
    required this.similarFound,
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
    required this.replyCount,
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
    required this.editProblemTitle,
    required this.editImprovementTitle,
    required this.editIdeaTitle,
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
    required this.blockedFor,
    required this.blockDays,
    required this.blockHours,
    required this.blockMinutes,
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
    required this.historyCommentsTab,
    required this.emptyMyCommentsTitle,
    required this.emptyMyCommentsBody,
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
    required this.editCost,
    required this.editTip,
    required this.date,
    required this.category,
    required this.description,
    required this.tipTitle,
    required this.tipAmount,
    required this.newCategory,
    required this.categoryName,
    required this.chooseEmoji,
    required this.emojiSearchHint,
    required this.noEmoji,
    required this.enterDescription,
    required this.enterTitle,
    required this.enterName,
    required this.deleteCostTitle,
    required this.deleteTipTitle,
    required this.monthNames,
    required this.moderationNote,
    required this.deletedNoNotice,
    required this.noticeTitle,
    required this.noticeNote,
    required this.ok,
    required this.backToTop,
    required this.dailyLimitReached,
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

  /// The labels for [context], falling back to English, with the host's
  /// `CommunityConfig.labelOverrides` applied.
  static CommunityLocalizations of(BuildContext context) => LabelOverrides.apply(
    Localizations.of<CommunityLocalizations>(context, CommunityLocalizations) ??
        const CommunityLocalizationsEn(),
    Localizations.maybeLocaleOf(context) ?? const Locale('en'),
  );

  /// These labels with the given ones replaced, for
  /// `CommunityConfig.labelOverrides`.
  CommunityLocalizations copyWith({
    String? feedbackTitle,
    String? back,
    String? statusPlanned,
    String? statusInProgress,
    String? statusDone,
    String? justNow,
    String Function(int minutes)? minutesAgo,
    String Function(int hours)? hoursAgo,
    String Function(int days)? daysAgo,
    String Function(int months)? monthsAgo,
    String Function(int years)? yearsAgo,
    String Function(String amount, String symbol)? costAmount,
    String Function(int count)? commentCount,
    String Function(int count)? reactionCount,
    String? emptyFeedbackTitle,
    String? emptyFeedbackBody,
    String? errorOffline,
    String? errorNetwork,
    String? errorServer,
    String? errorGeneric,
    String Function(int max)? errorTooLong,
    String? retry,
    String? loadMoreFailed,
    String? communityTitle,
    String? communityIntro,
    String? allFeedback,
    String? privacyNotice,
    String? privacyIntro,
    String? privacyWhyTitle,
    String? privacyWhyBody,
    String? privacyWhatTitle,
    String? privacyUnlink,
    String? privacyDelete,
    String? privacyRetentionTitle,
    String? privacyRetentionBody,
    String? privacyRightsTitle,
    String? privacyRightsBody,
    String? privacyPolicyBefore,
    String? privacyPolicyLink,
    String? privacyPolicyAfter,
    String Function(String id)? yourId,
    String? agree,
    String? decline,
    String? close,
    String? rulesTitle,
    String? ruleNoPrivateInfo,
    String? ruleNoUnrelated,
    String? ruleNoHate,
    String? rulesWarning,
    String? rulesThanks,
    String? errorStorage,
    String? linkFailed,
    String? newFeedbackTitle,
    String? chooseTopic,
    String? typeImprovement,
    String? typeProblem,
    String? typeIdea,
    String? topicHint,
    String? improvementPrompt,
    String? ideaPrompt,
    String? agreeToRules,
    String? rulesLink,
    String? cancel,
    String? submit,
    String? discardTitle,
    String? discard,
    String? keepEditing,
    String Function(int number)? postedAs,
    String? errorRateLimited,
    String? selectScreen,
    String? selectScreenOptional,
    String? stepHint,
    String? problemDescriptionHint,
    String? similarFeedback,
    String? similarSearching,
    String? noSimilarFeedback,
    String Function(int count)? similarFound,
    String? deviceOs,
    String? deviceApp,
    String? devicePhone,
    String Function(String version)? appVersionShort,
    String? sortTooltip,
    String? filterTooltip,
    String? searchTooltip,
    String? closeSearch,
    String? sortNewest,
    String? sortOldest,
    String? sortReactions,
    String? sortComments,
    String? filterType,
    String? filterProgress,
    String? resetFilter,
    String? searchHint,
    String? noMatchesTitle,
    String? noMatchesBody,
    String? clearSearchAndFilter,
    String? addHeart,
    String? removeHeart,
    String? errorTooManyHearts,
    String? sortReplies,
    String? filterMine,
    String? filterAdmin,
    String? searchCommentsHint,
    String? feedbackNotFound,
    String? newCommentHint,
    String? writeComment,
    String? sendComment,
    String? noCommentsTitle,
    String? noCommentsBody,
    String? commentDeleted,
    String? edited,
    String? showOriginal,
    String? showTranslation,
    String Function(int count)? showReplies,
    String Function(int count)? replyCount,
    String? hideReplies,
    String? reply,
    String? editComment,
    String? editCommentTitle,
    String? save,
    String? delete,
    String? keep,
    String? deleteCommentTitle,
    String? deleteCommentKeepsReplies,
    String? commentNotFound,
    String? errorTooManyComments,
    String? offlineShowingSaved,
    String? loadMoreCommentsFailed,
    String? screenCommunity,
    String? screenAllFeedback,
    String? screenFeedbackDetail,
    String? screenNewFeedback,
    String? adminLoginTitle,
    String? adminEmail,
    String? adminPassword,
    String? logIn,
    String? adminLoginFailed,
    String? adminTooManyLogins,
    String? adminSignedIn,
    String? logOut,
    String? adminLoginExpired,
    String? adminLabel,
    String? editFeedback,
    String? editProblemTitle,
    String? editImprovementTitle,
    String? editIdeaTitle,
    String? progress,
    String? cost,
    String? githubIssueLink,
    String? noStatus,
    String? invalidCost,
    String? invalidGithubLink,
    String? deleteFeedbackTitle,
    String? feedbackDeleted,
    String? timeline,
    String? timelineCreated,
    String? timelineEdited,
    String? openGithubIssue,
    String? violationTitle,
    String? selectViolation,
    String? blockUserFor,
    String? daysUnit,
    String? invalidBlockDays,
    String? violationPrivateInfo,
    String? violationUnrelated,
    String? violationHate,
    String? pickViolation,
    String? userBlocked,
    String? blockNoAuthor,
    String? blockedTitle,
    String? blockedReason,
    String Function(String duration)? blockedFor,
    String Function(int n)? blockDays,
    String Function(int n)? blockHours,
    String Function(int n)? blockMinutes,
    String Function(int number)? blockedFeedback,
    String Function(int number)? blockedComment,
    String? typeFieldLabel,
    String? feedbackKept,
    String? screenMyHistory,
    String? myHistoryTitle,
    String? unreadUpdates,
    String? newComments,
    String? newStatus,
    String Function(int count)? unreadCount,
    String? unlinkId,
    String Function(String id)? unlinkConfirm,
    String? unlinked,
    String? emptyHistoryTitle,
    String? emptyHistoryBody,
    String? historyCommentsTab,
    String? emptyMyCommentsTitle,
    String? emptyMyCommentsBody,
    String? followProgress,
    String? screenProgress,
    String? emptyProgressTitle,
    String? emptyProgressBody,
    String? costsTips,
    String? costsTab,
    String? tipsTab,
    String? total,
    String? giveTip,
    String? tipButton,
    String? emptyCostsTitle,
    String? emptyCostsBody,
    String? emptyTipsTitle,
    String? emptyTipsBody,
    String? tipsJustChecked,
    String? tipsCheckFailed,
    String? today,
    String? addCost,
    String? addTip,
    String? editCost,
    String? editTip,
    String? date,
    String? category,
    String? description,
    String? tipTitle,
    String? tipAmount,
    String? newCategory,
    String? categoryName,
    String? chooseEmoji,
    String? emojiSearchHint,
    String? noEmoji,
    String? enterDescription,
    String? enterTitle,
    String? enterName,
    String? deleteCostTitle,
    String? deleteTipTitle,
    List<String>? monthNames,
    String? moderationNote,
    String? deletedNoNotice,
    String? noticeTitle,
    String? noticeNote,
    String? ok,
    String? backToTop,
    String Function(int limit, String time, {required bool tomorrow})? dailyLimitReached,
  }) => CommunityLocalizations(
    feedbackTitle: feedbackTitle ?? this.feedbackTitle,
    back: back ?? this.back,
    statusPlanned: statusPlanned ?? this.statusPlanned,
    statusInProgress: statusInProgress ?? this.statusInProgress,
    statusDone: statusDone ?? this.statusDone,
    justNow: justNow ?? this.justNow,
    minutesAgo: minutesAgo ?? this.minutesAgo,
    hoursAgo: hoursAgo ?? this.hoursAgo,
    daysAgo: daysAgo ?? this.daysAgo,
    monthsAgo: monthsAgo ?? this.monthsAgo,
    yearsAgo: yearsAgo ?? this.yearsAgo,
    costAmount: costAmount ?? this.costAmount,
    commentCount: commentCount ?? this.commentCount,
    reactionCount: reactionCount ?? this.reactionCount,
    emptyFeedbackTitle: emptyFeedbackTitle ?? this.emptyFeedbackTitle,
    emptyFeedbackBody: emptyFeedbackBody ?? this.emptyFeedbackBody,
    errorOffline: errorOffline ?? this.errorOffline,
    errorNetwork: errorNetwork ?? this.errorNetwork,
    errorServer: errorServer ?? this.errorServer,
    errorGeneric: errorGeneric ?? this.errorGeneric,
    errorTooLong: errorTooLong ?? this.errorTooLong,
    retry: retry ?? this.retry,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    communityTitle: communityTitle ?? this.communityTitle,
    communityIntro: communityIntro ?? this.communityIntro,
    allFeedback: allFeedback ?? this.allFeedback,
    privacyNotice: privacyNotice ?? this.privacyNotice,
    privacyIntro: privacyIntro ?? this.privacyIntro,
    privacyWhyTitle: privacyWhyTitle ?? this.privacyWhyTitle,
    privacyWhyBody: privacyWhyBody ?? this.privacyWhyBody,
    privacyWhatTitle: privacyWhatTitle ?? this.privacyWhatTitle,
    privacyUnlink: privacyUnlink ?? this.privacyUnlink,
    privacyDelete: privacyDelete ?? this.privacyDelete,
    privacyRetentionTitle: privacyRetentionTitle ?? this.privacyRetentionTitle,
    privacyRetentionBody: privacyRetentionBody ?? this.privacyRetentionBody,
    privacyRightsTitle: privacyRightsTitle ?? this.privacyRightsTitle,
    privacyRightsBody: privacyRightsBody ?? this.privacyRightsBody,
    privacyPolicyBefore: privacyPolicyBefore ?? this.privacyPolicyBefore,
    privacyPolicyLink: privacyPolicyLink ?? this.privacyPolicyLink,
    privacyPolicyAfter: privacyPolicyAfter ?? this.privacyPolicyAfter,
    yourId: yourId ?? this.yourId,
    agree: agree ?? this.agree,
    decline: decline ?? this.decline,
    close: close ?? this.close,
    rulesTitle: rulesTitle ?? this.rulesTitle,
    ruleNoPrivateInfo: ruleNoPrivateInfo ?? this.ruleNoPrivateInfo,
    ruleNoUnrelated: ruleNoUnrelated ?? this.ruleNoUnrelated,
    ruleNoHate: ruleNoHate ?? this.ruleNoHate,
    rulesWarning: rulesWarning ?? this.rulesWarning,
    rulesThanks: rulesThanks ?? this.rulesThanks,
    errorStorage: errorStorage ?? this.errorStorage,
    linkFailed: linkFailed ?? this.linkFailed,
    newFeedbackTitle: newFeedbackTitle ?? this.newFeedbackTitle,
    chooseTopic: chooseTopic ?? this.chooseTopic,
    typeImprovement: typeImprovement ?? this.typeImprovement,
    typeProblem: typeProblem ?? this.typeProblem,
    typeIdea: typeIdea ?? this.typeIdea,
    topicHint: topicHint ?? this.topicHint,
    improvementPrompt: improvementPrompt ?? this.improvementPrompt,
    ideaPrompt: ideaPrompt ?? this.ideaPrompt,
    agreeToRules: agreeToRules ?? this.agreeToRules,
    rulesLink: rulesLink ?? this.rulesLink,
    cancel: cancel ?? this.cancel,
    submit: submit ?? this.submit,
    discardTitle: discardTitle ?? this.discardTitle,
    discard: discard ?? this.discard,
    keepEditing: keepEditing ?? this.keepEditing,
    postedAs: postedAs ?? this.postedAs,
    errorRateLimited: errorRateLimited ?? this.errorRateLimited,
    selectScreen: selectScreen ?? this.selectScreen,
    selectScreenOptional: selectScreenOptional ?? this.selectScreenOptional,
    stepHint: stepHint ?? this.stepHint,
    problemDescriptionHint: problemDescriptionHint ?? this.problemDescriptionHint,
    similarFeedback: similarFeedback ?? this.similarFeedback,
    similarSearching: similarSearching ?? this.similarSearching,
    noSimilarFeedback: noSimilarFeedback ?? this.noSimilarFeedback,
    similarFound: similarFound ?? this.similarFound,
    deviceOs: deviceOs ?? this.deviceOs,
    deviceApp: deviceApp ?? this.deviceApp,
    devicePhone: devicePhone ?? this.devicePhone,
    appVersionShort: appVersionShort ?? this.appVersionShort,
    sortTooltip: sortTooltip ?? this.sortTooltip,
    filterTooltip: filterTooltip ?? this.filterTooltip,
    searchTooltip: searchTooltip ?? this.searchTooltip,
    closeSearch: closeSearch ?? this.closeSearch,
    sortNewest: sortNewest ?? this.sortNewest,
    sortOldest: sortOldest ?? this.sortOldest,
    sortReactions: sortReactions ?? this.sortReactions,
    sortComments: sortComments ?? this.sortComments,
    filterType: filterType ?? this.filterType,
    filterProgress: filterProgress ?? this.filterProgress,
    resetFilter: resetFilter ?? this.resetFilter,
    searchHint: searchHint ?? this.searchHint,
    noMatchesTitle: noMatchesTitle ?? this.noMatchesTitle,
    noMatchesBody: noMatchesBody ?? this.noMatchesBody,
    clearSearchAndFilter: clearSearchAndFilter ?? this.clearSearchAndFilter,
    addHeart: addHeart ?? this.addHeart,
    removeHeart: removeHeart ?? this.removeHeart,
    errorTooManyHearts: errorTooManyHearts ?? this.errorTooManyHearts,
    sortReplies: sortReplies ?? this.sortReplies,
    filterMine: filterMine ?? this.filterMine,
    filterAdmin: filterAdmin ?? this.filterAdmin,
    searchCommentsHint: searchCommentsHint ?? this.searchCommentsHint,
    feedbackNotFound: feedbackNotFound ?? this.feedbackNotFound,
    newCommentHint: newCommentHint ?? this.newCommentHint,
    writeComment: writeComment ?? this.writeComment,
    sendComment: sendComment ?? this.sendComment,
    noCommentsTitle: noCommentsTitle ?? this.noCommentsTitle,
    noCommentsBody: noCommentsBody ?? this.noCommentsBody,
    commentDeleted: commentDeleted ?? this.commentDeleted,
    edited: edited ?? this.edited,
    showOriginal: showOriginal ?? this.showOriginal,
    showTranslation: showTranslation ?? this.showTranslation,
    showReplies: showReplies ?? this.showReplies,
    replyCount: replyCount ?? this.replyCount,
    hideReplies: hideReplies ?? this.hideReplies,
    reply: reply ?? this.reply,
    editComment: editComment ?? this.editComment,
    editCommentTitle: editCommentTitle ?? this.editCommentTitle,
    save: save ?? this.save,
    delete: delete ?? this.delete,
    keep: keep ?? this.keep,
    deleteCommentTitle: deleteCommentTitle ?? this.deleteCommentTitle,
    deleteCommentKeepsReplies: deleteCommentKeepsReplies ?? this.deleteCommentKeepsReplies,
    commentNotFound: commentNotFound ?? this.commentNotFound,
    errorTooManyComments: errorTooManyComments ?? this.errorTooManyComments,
    offlineShowingSaved: offlineShowingSaved ?? this.offlineShowingSaved,
    loadMoreCommentsFailed: loadMoreCommentsFailed ?? this.loadMoreCommentsFailed,
    screenCommunity: screenCommunity ?? this.screenCommunity,
    screenAllFeedback: screenAllFeedback ?? this.screenAllFeedback,
    screenFeedbackDetail: screenFeedbackDetail ?? this.screenFeedbackDetail,
    screenNewFeedback: screenNewFeedback ?? this.screenNewFeedback,
    adminLoginTitle: adminLoginTitle ?? this.adminLoginTitle,
    adminEmail: adminEmail ?? this.adminEmail,
    adminPassword: adminPassword ?? this.adminPassword,
    logIn: logIn ?? this.logIn,
    adminLoginFailed: adminLoginFailed ?? this.adminLoginFailed,
    adminTooManyLogins: adminTooManyLogins ?? this.adminTooManyLogins,
    adminSignedIn: adminSignedIn ?? this.adminSignedIn,
    logOut: logOut ?? this.logOut,
    adminLoginExpired: adminLoginExpired ?? this.adminLoginExpired,
    adminLabel: adminLabel ?? this.adminLabel,
    editFeedback: editFeedback ?? this.editFeedback,
    editProblemTitle: editProblemTitle ?? this.editProblemTitle,
    editImprovementTitle: editImprovementTitle ?? this.editImprovementTitle,
    editIdeaTitle: editIdeaTitle ?? this.editIdeaTitle,
    progress: progress ?? this.progress,
    cost: cost ?? this.cost,
    githubIssueLink: githubIssueLink ?? this.githubIssueLink,
    noStatus: noStatus ?? this.noStatus,
    invalidCost: invalidCost ?? this.invalidCost,
    invalidGithubLink: invalidGithubLink ?? this.invalidGithubLink,
    deleteFeedbackTitle: deleteFeedbackTitle ?? this.deleteFeedbackTitle,
    feedbackDeleted: feedbackDeleted ?? this.feedbackDeleted,
    timeline: timeline ?? this.timeline,
    timelineCreated: timelineCreated ?? this.timelineCreated,
    timelineEdited: timelineEdited ?? this.timelineEdited,
    openGithubIssue: openGithubIssue ?? this.openGithubIssue,
    violationTitle: violationTitle ?? this.violationTitle,
    selectViolation: selectViolation ?? this.selectViolation,
    blockUserFor: blockUserFor ?? this.blockUserFor,
    daysUnit: daysUnit ?? this.daysUnit,
    invalidBlockDays: invalidBlockDays ?? this.invalidBlockDays,
    violationPrivateInfo: violationPrivateInfo ?? this.violationPrivateInfo,
    violationUnrelated: violationUnrelated ?? this.violationUnrelated,
    violationHate: violationHate ?? this.violationHate,
    pickViolation: pickViolation ?? this.pickViolation,
    userBlocked: userBlocked ?? this.userBlocked,
    blockNoAuthor: blockNoAuthor ?? this.blockNoAuthor,
    blockedTitle: blockedTitle ?? this.blockedTitle,
    blockedReason: blockedReason ?? this.blockedReason,
    blockedFor: blockedFor ?? this.blockedFor,
    blockDays: blockDays ?? this.blockDays,
    blockHours: blockHours ?? this.blockHours,
    blockMinutes: blockMinutes ?? this.blockMinutes,
    blockedFeedback: blockedFeedback ?? this.blockedFeedback,
    blockedComment: blockedComment ?? this.blockedComment,
    typeFieldLabel: typeFieldLabel ?? this.typeFieldLabel,
    feedbackKept: feedbackKept ?? this.feedbackKept,
    screenMyHistory: screenMyHistory ?? this.screenMyHistory,
    myHistoryTitle: myHistoryTitle ?? this.myHistoryTitle,
    unreadUpdates: unreadUpdates ?? this.unreadUpdates,
    newComments: newComments ?? this.newComments,
    newStatus: newStatus ?? this.newStatus,
    unreadCount: unreadCount ?? this.unreadCount,
    unlinkId: unlinkId ?? this.unlinkId,
    unlinkConfirm: unlinkConfirm ?? this.unlinkConfirm,
    unlinked: unlinked ?? this.unlinked,
    emptyHistoryTitle: emptyHistoryTitle ?? this.emptyHistoryTitle,
    emptyHistoryBody: emptyHistoryBody ?? this.emptyHistoryBody,
    historyCommentsTab: historyCommentsTab ?? this.historyCommentsTab,
    emptyMyCommentsTitle: emptyMyCommentsTitle ?? this.emptyMyCommentsTitle,
    emptyMyCommentsBody: emptyMyCommentsBody ?? this.emptyMyCommentsBody,
    followProgress: followProgress ?? this.followProgress,
    screenProgress: screenProgress ?? this.screenProgress,
    emptyProgressTitle: emptyProgressTitle ?? this.emptyProgressTitle,
    emptyProgressBody: emptyProgressBody ?? this.emptyProgressBody,
    costsTips: costsTips ?? this.costsTips,
    costsTab: costsTab ?? this.costsTab,
    tipsTab: tipsTab ?? this.tipsTab,
    total: total ?? this.total,
    giveTip: giveTip ?? this.giveTip,
    tipButton: tipButton ?? this.tipButton,
    emptyCostsTitle: emptyCostsTitle ?? this.emptyCostsTitle,
    emptyCostsBody: emptyCostsBody ?? this.emptyCostsBody,
    emptyTipsTitle: emptyTipsTitle ?? this.emptyTipsTitle,
    emptyTipsBody: emptyTipsBody ?? this.emptyTipsBody,
    tipsJustChecked: tipsJustChecked ?? this.tipsJustChecked,
    tipsCheckFailed: tipsCheckFailed ?? this.tipsCheckFailed,
    today: today ?? this.today,
    addCost: addCost ?? this.addCost,
    addTip: addTip ?? this.addTip,
    editCost: editCost ?? this.editCost,
    editTip: editTip ?? this.editTip,
    date: date ?? this.date,
    category: category ?? this.category,
    description: description ?? this.description,
    tipTitle: tipTitle ?? this.tipTitle,
    tipAmount: tipAmount ?? this.tipAmount,
    newCategory: newCategory ?? this.newCategory,
    categoryName: categoryName ?? this.categoryName,
    chooseEmoji: chooseEmoji ?? this.chooseEmoji,
    emojiSearchHint: emojiSearchHint ?? this.emojiSearchHint,
    noEmoji: noEmoji ?? this.noEmoji,
    enterDescription: enterDescription ?? this.enterDescription,
    enterTitle: enterTitle ?? this.enterTitle,
    enterName: enterName ?? this.enterName,
    deleteCostTitle: deleteCostTitle ?? this.deleteCostTitle,
    deleteTipTitle: deleteTipTitle ?? this.deleteTipTitle,
    monthNames: monthNames ?? this.monthNames,
    moderationNote: moderationNote ?? this.moderationNote,
    deletedNoNotice: deletedNoNotice ?? this.deletedNoNotice,
    noticeTitle: noticeTitle ?? this.noticeTitle,
    noticeNote: noticeNote ?? this.noticeNote,
    ok: ok ?? this.ok,
    backToTop: backToTop ?? this.backToTop,
    dailyLimitReached: dailyLimitReached ?? this.dailyLimitReached,
  );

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

  /// An amount, already formatted (for example `50` or `12.50`), with its
  /// currency symbol (`$`, `€`, or the code for others, such as `GBP`).
  final String Function(String amount, String symbol) costAmount;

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

  /// The screen picker of an Improvement, where a screen is optional.
  final String selectScreenOptional;

  /// In an empty step field, after the step's number.
  final String stepHint;

  /// In the optional "what went wrong" field.
  final String problemDescriptionHint;

  /// Heading of the similar feedback list under the New Feedback fields.
  final String similarFeedback;

  /// Under the New Feedback fields while a similar search takes a while.
  final String similarSearching;

  /// Under the New Feedback fields when the search found nothing.
  final String noSimilarFeedback;

  /// Over Cancel and Submit while the similar feedback list is out of
  /// view; tapping it scrolls to the list.
  final String Function(int count) similarFound;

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

  /// The replies chip: "1 Reply", "2 Replies".
  final String Function(int count) replyCount;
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

  /// Titles of the Edit sheet, by the feedback's type, shown as written:
  /// English starts with a lowercase "edit" (Figma's "edit Problem").
  final String editProblemTitle;
  final String editImprovementTitle;
  final String editIdeaTitle;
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

  /// Admin: the Violation popup (Settings-10).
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

  /// The older block route refused content without an author (unlinked).
  final String blockNoAuthor;

  /// A blocked user's message when the block's details can't be read.
  final String blockedTitle;

  /// The notice popup's rows: the broken rule, how long the block still
  /// lasts, and the deleted feedback or comment.
  final String blockedReason;

  /// "Blocked for [duration]", with [duration] from [blockDays],
  /// [blockHours] or [blockMinutes].
  final String Function(String duration) blockedFor;

  /// "[n] days", "[n] hours", "[n] minutes", in the language's plural
  /// forms.
  final String Function(int n) blockDays;
  final String Function(int n) blockHours;
  final String Function(int n) blockMinutes;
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

  /// My History's switch: the user's own comments and replies.
  final String historyCommentsTab;
  final String emptyMyCommentsTitle;
  final String emptyMyCommentsBody;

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

  /// Title of the add Cost sheet when the admin taps a cost they added.
  final String editCost;

  /// Title of the add Tip sheet when the admin taps a tip they added.
  final String editTip;
  final String date;
  final String category;
  final String description;
  final String tipTitle;
  final String tipAmount;
  final String newCategory;
  final String categoryName;
  final String chooseEmoji;

  /// Hint of the search field in the emoji picker.
  final String emojiSearchHint;

  /// Button in the emoji picker that removes the chosen emoji.
  final String noEmoji;
  final String enterDescription;
  final String enterTitle;
  final String enterName;

  /// Asked before the admin deletes a manual cost or tip.
  final String deleteCostTitle;
  final String deleteTipTitle;

  /// January to December, for the month headers of the Tips tab.
  final List<String> monthNames;

  /// Admin: the hint of the optional note to the author in the Violation popup.
  final String moderationNote;

  /// Admin: deleted content had no author (unlinked), so no notice or block was left.
  final String deletedNoNotice;

  /// The notice popup an author sees after the admin deleted their feedback or comment.
  final String noticeTitle;

  /// The notice popup: the label above the admin's note.
  final String noticeNote;

  /// The button that closes the notice popup.
  final String ok;

  /// Tooltip and screen reader label of the round ↑ button on long lists.
  final String backToTop;

  /// The popup after a new feedback, comment or reply over the daily post
  /// limit: the [limit] per 24 hours and the [time] the next post fits, in
  /// the phone's time format, for example "14:30". [tomorrow] when that time
  /// falls on the phone's next day, otherwise it is today.
  final String Function(int limit, String time, {required bool tomorrow}) dailyLimitReached;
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
