import 'community_localizations.dart';

class CommunityLocalizationsDe extends CommunityLocalizations {
  const CommunityLocalizationsDe()
    : super(
        feedbackTitle: 'Feedback',
        back: 'Zurück',
        statusPlanned: 'geplant',
        statusInProgress: 'in Arbeit',
        statusDone: 'fertig',
        justNow: 'gerade eben',
        minutesAgo: _minutesAgo,
        hoursAgo: _hoursAgo,
        daysAgo: _daysAgo,
        monthsAgo: _monthsAgo,
        yearsAgo: _yearsAgo,
        costUsd: _costUsd,
        commentCount: _commentCount,
        reactionCount: _reactionCount,
        emptyFeedbackTitle: 'Noch kein Feedback',
        emptyFeedbackBody: 'Ideen, Verbesserungen und Probleme aus der Community erscheinen hier.',
        errorOffline: 'Keine Internetverbindung. Prüfe deine Verbindung und versuche es erneut.',
        errorNetwork: 'Die Verbindung wurde unterbrochen. Bitte versuche es erneut.',
        errorServer: 'Bei uns ist etwas schiefgelaufen. Bitte versuche es später erneut.',
        errorGeneric: 'Etwas ist schiefgelaufen. Bitte versuche es erneut.',
        errorTooLong: _errorTooLong,
        retry: 'Erneut versuchen',
        loadMoreFailed: 'Weiteres Feedback konnte nicht geladen werden.',
        communityTitle: 'Community-App',
        communityIntro:
            'Diese App ist ein zu 100 % quelloffenes, von der Community getragenes Projekt. '
            'Wir versuchen, bei allem, was passiert, so transparent wie möglich zu sein.',
        allFeedback: 'alles Feedback',
        privacyNotice: 'Datenschutzhinweis',
        privacyIntro:
            'Wenn du dein erstes Feedback sendest, erzeugen wir eine eindeutige Kennung (UUID), '
            'die sicher auf deinem Gerät gespeichert wird.',
        privacyWhyTitle: 'Warum wir das tun:',
        privacyWhyBody:
            'Um dein Feedback und deine Kommentare mit dir zu verknüpfen, damit du deine eigenen '
            'Beiträge erkennen und verwalten kannst. (Rechtsgrundlage: berechtigtes Interesse – '
            'Art. 6 Abs. 1 lit. f DSGVO)',
        privacyWhatTitle: 'Was du tun kannst:',
        privacyUnlink:
            'Verknüpfung lösen – Entfernt deine UUID aus all deinem Feedback und deinen Kommentaren. '
            'Die Inhalte bleiben erhalten, können dir aber nicht mehr zugeordnet werden.',
        privacyDelete:
            "Löschen – Entfernt dein Feedback vollständig. Ausnahme: Feedback, das unser Team mit "
            "'💪' markiert hat, kann nicht gelöscht werden.",
        privacyRetentionTitle: 'Speicherdauer:',
        privacyRetentionBody:
            'Deine UUID bleibt auch nach einer Neuinstallation der App auf deinem Gerät erhalten. '
            'Feedback wird gespeichert, bis du es löschst oder die Verknüpfung löst. Mit '
            "'💪' markiertes Feedback wird dauerhaft gespeichert.",
        privacyRightsTitle: 'Deine Rechte:',
        privacyRightsBody:
            'Du kannst jederzeit Auskunft, Berichtigung oder Einschränkung der Verarbeitung '
            'verlangen oder der Verarbeitung widersprechen. Außerdem kannst du dich bei deiner '
            'Datenschutzaufsichtsbehörde beschweren (z. B. bei der oder dem '
            'Bundesdatenschutzbeauftragten).',
        privacyPolicyBefore: 'Details findest du in unserer vollständigen ',
        privacyPolicyLink: 'Datenschutzerklärung',
        privacyPolicyAfter: '.',
        yourId: _yourId,
        agree: 'zustimmen',
        decline: 'ablehnen',
        close: 'schließen',
        rulesTitle: 'Bitte nicht',
        ruleNoPrivateInfo: 'Private Informationen teilen',
        ruleNoUnrelated: 'Themenfremde Inhalte posten',
        ruleNoHate: 'Andere belästigen oder Hassrede verwenden',
        rulesWarning: 'Verstöße können zur Löschung von Feedback oder zu Einschränkungen führen.',
        rulesThanks: 'Danke',
        errorStorage: 'Speichern auf diesem Gerät fehlgeschlagen. Bitte versuche es erneut.',
        linkFailed: 'Der Link konnte nicht geöffnet werden.',
        newFeedbackTitle: 'neues Feedback',
        chooseTopic: 'Thema wählen',
        typeImprovement: 'Verbesserung',
        typeProblem: 'Problem',
        typeIdea: 'Idee',
        topicHint: 'Deine Verbesserungsidee...',
        improvementPrompt: 'Was möchtest du verbessern?',
        ideaPrompt: 'Was ist deine Idee?',
        agreeToRules: 'Regeln zustimmen',
        rulesLink: 'Regeln',
        cancel: 'abbrechen',
        submit: 'senden',
        discardTitle: 'Dieses Feedback verwerfen?',
        discard: 'verwerfen',
        keepEditing: 'weiter bearbeiten',
        postedAs: _postedAs,
        errorRateLimited: 'Zu viele Beiträge. Versuche es gleich noch einmal.',
        selectScreen: 'Bildschirm wählen',
        stepHint: 'Schritt, um das Problem nachzustellen',
        problemDescriptionHint: 'Was ist schiefgelaufen?',
        similarFeedback: 'ähnliches Feedback',
        deviceOs: 'OS',
        deviceApp: 'App',
        devicePhone: 'Telefon',
        appVersionShort: _appVersionShort,
        sortTooltip: 'Sortieren',
        filterTooltip: 'Filtern',
        searchTooltip: 'Suchen',
        closeSearch: 'Suche schließen',
        sortNewest: 'Neueste',
        sortOldest: 'Älteste',
        sortReactions: 'Meiste Herzen',
        sortComments: 'Meiste Kommentare',
        filterType: 'Typ',
        filterProgress: 'Fortschritt',
        resetFilter: 'zurücksetzen',
        searchHint: 'Feedback suchen',
        noMatchesTitle: 'Nichts gefunden',
        noMatchesBody: 'Versuche andere Wörter oder Filter.',
        clearSearchAndFilter: 'leeren',
        addHeart: 'Herz geben',
        removeHeart: 'Herz entfernen',
        errorTooManyHearts: 'Zu viele Herzen. Versuche es gleich noch einmal.',
        sortReplies: 'Meiste Antworten',
        filterMine: 'Meine',
        filterAdmin: 'Admin',
        searchCommentsHint: 'Kommentare suchen',
        feedbackNotFound: 'Dieses Feedback gibt es nicht mehr.',
        newCommentHint: 'neuer Kommentar...',
        writeComment: 'Kommentar schreiben',
        sendComment: 'Senden',
        noCommentsTitle: 'Noch keine Kommentare',
        noCommentsBody: 'Schreib den ersten Kommentar.',
        commentDeleted: 'Kommentar gelöscht',
        edited: 'bearbeitet',
        showReplies: _showReplies,
        hideReplies: 'Antworten ausblenden',
        reply: 'Antworten',
        editComment: 'Kommentar bearbeiten',
        editCommentTitle: 'Kommentar bearbeiten',
        save: 'speichern',
        delete: 'löschen',
        keep: 'behalten',
        deleteCommentTitle: 'Diesen Kommentar löschen?',
        deleteCommentKeepsReplies: 'Diesen Kommentar löschen? Die Antworten bleiben.',
        commentNotFound: 'Diesen Kommentar gibt es nicht mehr.',
        errorTooManyComments: 'Zu viele Kommentare. Versuche es gleich noch einmal.',
        offlineShowingSaved: 'Offline. Gespeichertes Feedback wird angezeigt.',
        loadMoreCommentsFailed: 'Weitere Kommentare konnten nicht geladen werden.',
        screenCommunity: 'Community',
        screenAllFeedback: 'Alles Feedback',
        screenFeedbackDetail: 'Feedback-Details',
        screenNewFeedback: 'Neues Feedback',
        adminLoginTitle: 'Admin-Anmeldung',
        adminEmail: 'E-Mail',
        adminPassword: 'Passwort',
        logIn: 'anmelden',
        adminLoginFailed: 'E-Mail oder Passwort ist falsch.',
        adminTooManyLogins: 'Zu viele Versuche. Versuche es in einer Minute erneut.',
        adminSignedIn: 'Als Admin angemeldet',
        logOut: 'abmelden',
        adminLoginExpired: 'Admin-Anmeldung abgelaufen. Halte den Titel gedrückt, um dich neu anzumelden.',
        adminLabel: 'Admin',
        editFeedback: 'Feedback bearbeiten',
        editFeedbackTitle: 'Feedback bearbeiten',
        progress: 'Fortschritt',
        cost: 'Kosten',
        githubIssueLink: 'GitHub-Issue-Link',
        noStatus: 'kein Status',
        invalidCost: 'Gib einen Betrag wie 50 oder 49,99 ein.',
        invalidGithubLink: 'Gib einen Link ein, der mit https://github.com/ beginnt.',
        deleteFeedbackTitle: 'Dieses Feedback mit allen Kommentaren löschen?',
        feedbackDeleted: 'Feedback gelöscht.',
        timeline: 'Verlauf',
        timelineCreated: 'Feedback erstellt',
        timelineEdited: 'Feedback bearbeitet',
        openGithubIssue: 'GitHub-Issue öffnen',
        blockUser: 'Nutzer sperren',
        violationTitle: 'Verstoß',
        selectViolation: 'Verstoß auswählen',
        blockUserFor: 'Nutzer sperren für',
        violationPrivateInfo: 'Private Informationen',
        violationUnrelated: 'Themenfremder Inhalt',
        violationHate: 'Belästigung oder Hassrede',
        pickViolation: 'Bitte wähle einen Verstoß.',
        userBlocked: 'Nutzer gesperrt und Inhalt gelöscht.',
        blockNoAuthor: 'Dieser Inhalt hat keinen Autor, der gesperrt werden kann.',
        blockedTitle: 'Du bist gesperrt',
        blockedReason: 'Verletzte Regel',
        blockedUntil: 'Gesperrt bis',
        daysUnit: 'T',
        invalidBlockDays: 'Gib 1 bis 365 Tage ein.',
        blockedFeedback: _blockedFeedback,
        blockedComment: _blockedComment,
        typeFieldLabel: 'Typ',
        feedbackKept: 'Dieses Feedback hat jetzt einen Status und bleibt erhalten.',
        screenMyHistory: 'Mein Verlauf',
        myHistoryTitle: 'mein Verlauf',
        unreadUpdates: 'Neuigkeiten',
        newComments: 'Neue Kommentare',
        newStatus: 'Neuer Status',
        unlinkId: 'Deine ID trennen',
        unlinked: 'Deine ID ist von deinem bisherigen Feedback und deinen Kommentaren getrennt.',
        emptyHistoryTitle: 'Noch nichts gepostet',
        emptyHistoryBody: 'Feedback, das du postest, erscheint hier.',
        unreadCount: _unreadCount,
        unlinkConfirm: _unlinkConfirm,
      );

  static String _minutesAgo(int n) => 'vor $n Min.';
  static String _hoursAgo(int n) => 'vor $n Std.';
  static String _daysAgo(int n) => 'vor $n T.';
  static String _monthsAgo(int n) => 'vor $n Mon.';
  static String _yearsAgo(int n) => 'vor $n J.';
  static String _costUsd(String amount) => '${amount.replaceAll('.', ',')} \$';
  static String _commentCount(int n) => n == 1 ? '1 Kommentar' : '$n Kommentare';
  static String _reactionCount(int n) => n == 1 ? '1 Herz' : '$n Herzen';
  static String _yourId(String id) => 'Deine ID: $id';
  static String _postedAs(int n) => 'Danke! Gepostet als #$n';
  static String _errorTooLong(int max) => 'Zu lang. Bitte kürze den Text auf höchstens $max Zeichen.';
  static String _appVersionShort(String version) => 'App $version';
  static String _showReplies(int n) => n == 1 ? '1 Antwort anzeigen' : '$n Antworten anzeigen';
  static String _blockedFeedback(int number) => 'Dein Feedback #$number';
  static String _blockedComment(int number) => 'Dein Kommentar zu #$number';
  static String _unreadCount(int n) => '$n mit Neuigkeiten';
  static String _unlinkConfirm(String id) =>
      'Dadurch wird dein Konto ($id) von allem bisherigen Feedback und allen Kommentaren getrennt. Einmal gelöscht, lässt sich das nicht rückgängig machen.';
}
