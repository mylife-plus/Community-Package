import 'package:intl/intl.dart';

import 'community_localizations.dart';

class CommunityLocalizationsFr extends CommunityLocalizations {
  const CommunityLocalizationsFr()
    : super(
        feedbackTitle: 'Feedback',
        back: 'Retour',
        statusPlanned: 'prévu',
        statusInProgress: 'en cours',
        statusDone: 'terminé',
        justNow: "à l'instant",
        minutesAgo: _minutesAgo,
        hoursAgo: _hoursAgo,
        daysAgo: _daysAgo,
        monthsAgo: _monthsAgo,
        yearsAgo: _yearsAgo,
        costAmount: _costAmount,
        commentCount: _commentCount,
        reactionCount: _reactionCount,
        emptyFeedbackTitle: 'Aucun feedback pour le moment',
        emptyFeedbackBody:
            'Les idées, améliorations et problèmes de la communauté apparaîtront ici.',
        errorOffline: 'Pas de connexion internet. Vérifiez votre connexion et réessayez.',
        errorNetwork: 'La connexion a été interrompue. Veuillez réessayer.',
        errorServer: 'Un problème est survenu de notre côté. Veuillez réessayer plus tard.',
        errorGeneric: 'Un problème est survenu. Veuillez réessayer.',
        errorTooLong: _errorTooLong,
        retry: 'Réessayer',
        loadMoreFailed: "Impossible de charger plus de feedback.",
        communityTitle: 'Community App',
        communityIntro:
            'Cette app est un projet 100 % open source, porté par la communauté. '
            'Nous essayons d’être aussi transparents que possible sur tout ce qui se passe.',
        allFeedback: 'Feedback',
        privacyNotice: 'Avis de confidentialité',
        privacyIntro:
            'Lorsque vous envoyez votre première publication, nous générons un identifiant unique '
            '(UUID), stocké de façon sécurisée sur votre appareil.',
        privacyWhyTitle: 'Pourquoi\u00A0:',
        privacyWhyBody:
            'Pour relier vos feedbacks et commentaires à vous, afin que vous puissiez retrouver et '
            'gérer vos propres contributions. (Base légale\u00A0: intérêt légitime – art. 6, '
            'paragraphe 1, point f) du RGPD)',
        privacyWhatTitle: 'Ce que vous pouvez faire\u00A0:',
        privacyUnlink:
            'Dissocier – Retire votre UUID de tous vos feedbacks et commentaires. Le contenu est '
            'conservé, mais ne peut plus être relié à vous.',
        privacyDelete:
            "Supprimer – Supprime entièrement votre feedback. Exception\u00A0: un feedback marqué "
            "'💪' par notre équipe ne peut pas être supprimé.",
        privacyRetentionTitle: 'Conservation\u00A0:',
        privacyRetentionBody:
            'Votre UUID reste sur votre appareil, même après une réinstallation de l’app. Le '
            'feedback est conservé jusqu’à ce que vous le supprimiez ou le dissociiez. Un '
            "feedback marqué '💪' est conservé définitivement.",
        privacyRightsTitle: 'Vos droits\u00A0:',
        privacyRightsBody:
            'Vous pouvez à tout moment accéder à vos données, les rectifier, en limiter le '
            'traitement ou vous y opposer. Vous pouvez aussi déposer une plainte auprès de votre '
            'autorité locale de protection des données.',
        privacyPolicyBefore: 'Consultez notre ',
        privacyPolicyLink: 'Politique de confidentialité',
        privacyPolicyAfter: ' complète pour plus de détails.',
        yourId: _yourId,
        agree: 'accepter',
        decline: 'refuser',
        close: 'fermer',
        rulesTitle: 'À éviter',
        ruleNoPrivateInfo: 'Partager des informations privées',
        ruleNoUnrelated: 'Publier du contenu hors sujet',
        ruleNoHate: 'Harceler ou tenir des propos haineux',
        rulesWarning:
            'Tout manquement peut entraîner la suppression du feedback ou des restrictions du compte.',
        rulesThanks: 'Merci',
        errorStorage: "Impossible d'enregistrer sur cet appareil. Veuillez réessayer.",
        linkFailed: "Impossible d'ouvrir le lien.",
        newFeedbackTitle: 'nouveau Feedback',
        chooseTopic: 'Choisir un sujet',
        typeImprovement: 'Amélioration',
        typeProblem: 'Problème',
        typeIdea: 'Idée',
        topicHint: "Votre idée d'amélioration...",
        improvementPrompt: 'Que voulez-vous améliorer\u00A0?',
        ideaPrompt: 'Quelle est votre idée\u00A0?',
        agreeToRules: 'accepter les Règles',
        rulesLink: 'Règles',
        cancel: 'annuler',
        submit: 'envoyer',
        discardTitle: 'Abandonner ce feedback\u00A0?',
        discard: 'abandonner',
        keepEditing: 'continuer',
        postedAs: _postedAs,
        errorRateLimited: 'Trop de publications. Réessayez dans un instant.',
        selectScreen: 'choisir un écran',
        selectScreenOptional: 'choisir un écran (facultatif)',
        stepHint: 'Étape pour reproduire le problème',
        problemDescriptionHint: "Qu'est-ce qui n'a pas marché ?",
        similarFeedback: 'Feedback similaire',
        similarSearching: 'Recherche de feedback similaire…',
        noSimilarFeedback: 'Aucun feedback similaire trouvé',
        similarFound: _similarFound,
        deviceOs: 'OS',
        deviceApp: 'App',
        devicePhone: 'Téléphone',
        appVersionShort: _appVersionShort,
        sortTooltip: 'Trier',
        filterTooltip: 'Filtrer',
        searchTooltip: 'Rechercher',
        closeSearch: 'Fermer la recherche',
        sortNewest: 'Plus récent',
        sortOldest: 'Plus ancien',
        sortReactions: 'Plus de cœurs',
        sortComments: 'Plus de commentaires',
        filterType: 'Type',
        filterProgress: 'Avancement',
        resetFilter: 'réinitialiser',
        searchHint: 'Rechercher du feedback',
        noMatchesTitle: 'Aucun résultat',
        noMatchesBody: "Essayez d'autres mots ou filtres.",
        clearSearchAndFilter: 'effacer',
        addHeart: 'Ajouter un cœur',
        removeHeart: 'Retirer votre cœur',
        errorTooManyHearts: 'Trop de cœurs. Réessayez dans un instant.',
        sortReplies: 'Plus de réponses',
        filterMine: 'Les miens',
        filterAdmin: 'Admin',
        searchCommentsHint: 'Rechercher des commentaires',
        feedbackNotFound: "Ce feedback n'existe plus.",
        newCommentHint: 'Nouveau commentaire…',
        writeComment: 'Écrire un commentaire',
        sendComment: 'Envoyer',
        noCommentsTitle: 'Aucun commentaire pour le moment',
        noCommentsBody: 'Soyez le premier à commenter.',
        commentDeleted: 'Commentaire supprimé',
        edited: 'modifié',
        showOriginal: "Voir l'original",
        showTranslation: 'Voir la traduction',
        showReplies: _showReplies,
        replyCount: _replyCount,
        hideReplies: 'Masquer les réponses',
        reply: 'Répondre',
        editComment: 'Modifier le commentaire',
        editCommentTitle: 'Modifier le commentaire',
        save: 'enregistrer',
        delete: 'supprimer',
        keep: 'garder',
        deleteCommentTitle: 'Supprimer ce commentaire\u00A0?',
        deleteCommentKeepsReplies: 'Supprimer ce commentaire\u00A0? Ses réponses restent.',
        commentNotFound: "Ce commentaire n'existe plus.",
        errorTooManyComments: 'Trop de commentaires. Réessayez dans un instant.',
        offlineShowingSaved: 'Hors ligne. Feedback enregistré affiché.',
        loadMoreCommentsFailed: 'Impossible de charger plus de commentaires.',
        screenCommunity: 'Communauté',
        screenAllFeedback: 'Feedback',
        screenFeedbackDetail: 'Détail du feedback',
        screenNewFeedback: 'Nouveau feedback',
        adminLoginTitle: 'Connexion administrateur',
        adminEmail: 'E-mail',
        adminPassword: 'Mot de passe',
        logIn: 'se connecter',
        adminLoginFailed: 'E-mail ou mot de passe incorrect.',
        adminTooManyLogins: 'Trop de tentatives. Réessayez dans une minute.',
        adminSignedIn: 'Connecté en tant qu’administrateur',
        logOut: 'se déconnecter',
        adminLoginExpired: 'La connexion administrateur a expiré. Appuyez longuement sur le titre pour vous reconnecter.',
        adminLabel: 'Admin',
        editFeedback: 'Modifier le feedback',
        editProblemTitle: 'Modifier le Problème',
        editImprovementTitle: 'Modifier l’Amélioration',
        editIdeaTitle: 'Modifier l’Idée',
        progress: 'Progression',
        cost: 'Coût',
        githubIssueLink: 'Lien de l’issue GitHub',
        noStatus: 'aucun statut',
        invalidCost: 'Saisissez un montant comme 50 ou 49,99.',
        invalidGithubLink: 'Saisissez un lien commençant par https://github.com/',
        deleteFeedbackTitle: 'Supprimer ce feedback et tous ses commentaires\u00A0?',
        feedbackDeleted: 'Feedback supprimé.',
        timeline: 'Chronologie',
        timelineCreated: 'Feedback créé',
        timelineEdited: 'Feedback modifié',
        openGithubIssue: 'Ouvrir l’issue GitHub',
        violationTitle: 'Infraction',
        selectViolation: 'choisir une infraction',
        blockUserFor: 'bloquer l’utilisateur pendant',
        violationPrivateInfo: 'Informations privées',
        violationUnrelated: 'Contenu hors sujet',
        violationHate: 'Harcèlement ou discours haineux',
        pickViolation: 'Choisissez une infraction.',
        userBlocked: 'Utilisateur bloqué et contenu supprimé.',
        blockNoAuthor: 'Ce contenu n’a pas d’auteur à bloquer.',
        blockedTitle: 'Vous êtes bloqué',
        blockedReason: 'Règle enfreinte',
        blockedFor: _blockedFor,
        blockDays: _blockDays,
        blockHours: _blockHours,
        blockMinutes: _blockMinutes,
        daysUnit: 'j',
        invalidBlockDays: 'Saisissez 0 à 365\u00A0jours.',
        blockedFeedback: _blockedFeedback,
        blockedComment: _blockedComment,
        typeFieldLabel: 'Type',
        feedbackKept: 'Ce feedback a maintenant un statut et est conservé.',
        screenMyHistory: 'Mon historique',
        myHistoryTitle: 'mon Historique',
        unreadUpdates: 'Nouveautés',
        newComments: 'Nouveaux commentaires',
        newStatus: 'Nouveau statut',
        unlinkId: 'Dissocier votre ID',
        unlinked: 'Votre ID est dissocié de vos feedbacks et commentaires passés.',
        emptyHistoryTitle: 'Rien publié pour le moment',
        emptyHistoryBody: 'Le feedback que vous publiez apparaît ici.',
        historyCommentsTab: 'Commentaires',
        emptyMyCommentsTitle: 'Aucun commentaire pour le moment',
        emptyMyCommentsBody: 'Les commentaires et réponses que vous écrivez apparaissent ici.',
        followProgress: 'Progression',
        screenProgress: 'Progression',
        emptyProgressTitle: 'Rien de planifié pour le moment',
        emptyProgressBody: 'Le feedback apparaît ici dès qu’il est planifié.',
        costsTips: 'Coûts et Tips',
        costsTab: 'Coûts',
        tipsTab: 'Tips',
        total: 'Total',
        giveTip: 'donner un Tip',
        tipButton: 'Donner un Tip',
        emptyCostsTitle: 'Aucun coût pour le moment',
        emptyCostsBody: 'Le feedback avec un coût apparaît ici.',
        emptyTipsTitle: 'Aucun Tip pour le moment',
        emptyTipsBody: 'Merci pour votre soutien ! Un nouveau Tip peut mettre une minute à apparaître. Tirez vers le bas pour vérifier à nouveau.',
        tipsJustChecked: 'Les Tips viennent d’être vérifiés. Tirez de nouveau vers le bas dans une minute pour voir les nouveaux.',
        tipsCheckFailed: 'Impossible de vérifier les nouveaux Tips pour le moment. Veuillez réessayer plus tard.',
        today: "aujourd'hui",
        addCost: 'ajouter un Coût',
        addTip: 'ajouter un Tip',
        editCost: 'Modifier le Coût',
        editTip: 'Modifier le Tip',
        date: 'Date',
        category: 'Catégorie',
        description: 'Description',
        tipTitle: 'Titre',
        tipAmount: 'Tip',
        newCategory: 'nouvelle Catégorie',
        categoryName: 'Nom',
        chooseEmoji: 'Choisissez un emoji',
        emojiSearchHint: 'Rechercher un emoji',
        noEmoji: 'sans emoji',
        enterDescription: 'Saisissez une description.',
        enterTitle: 'Saisissez un titre.',
        enterName: 'Saisissez un nom.',
        deleteCostTitle: 'Supprimer ce coût\u00A0?',
        deleteTipTitle: 'Supprimer ce Tip\u00A0?',
        monthNames: const ['Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin', 'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'],
        moderationNote: 'Note à l’auteur (facultatif)',
        deletedNoNotice: 'Supprimé. Il n’y avait pas d’auteur à prévenir ou à bloquer.',
        noticeTitle: 'Supprimé par l’administrateur',
        noticeNote: 'Note de l’administrateur',
        ok: 'OK',
        backToTop: 'Retour en haut',
        unreadCount: _unreadCount,
        unlinkConfirm: _unlinkConfirm,
        dailyLimitReached: _dailyLimitReached,
      );

  // French puts a no-break space (U+00A0) before ? ! : so the sign never
  // wraps onto a line of its own.
  static String _minutesAgo(int n) => 'il y a $n min';
  static String _hoursAgo(int n) => 'il y a $n h';
  static String _daysAgo(int n) => 'il y a $n j';
  static String _monthsAgo(int n) => 'il y a $n mois';
  static String _yearsAgo(int n) => n == 1 ? 'il y a 1 an' : 'il y a $n ans';
  static String _costAmount(String amount, String symbol) => '${amount.replaceAll('.', ',')} $symbol';
  static String _commentCount(int n) => n <= 1 ? '$n commentaire' : '$n commentaires';
  static String _reactionCount(int n) => n <= 1 ? '$n cœur' : '$n cœurs';
  static String _yourId(String id) => 'Votre ID\u00A0: $id';
  static String _postedAs(int n) => 'Merci\u00A0! Publié en tant que #$n';
  static String _errorTooLong(int max) => 'Trop long. Utilisez au maximum $max caractères.';
  static String _appVersionShort(String version) => 'App $version';
  static String _replyCount(int n) => n == 1 ? '1 réponse' : '$n réponses';
  static String _showReplies(int n) =>
      n == 1 ? 'Afficher 1 réponse' : 'Afficher $n réponses';
  static String _blockedFeedback(int number) => 'Votre feedback #$number';
  static String _blockedComment(int number) => 'Votre commentaire sur #$number';
  static String _unreadCount(int n) => '$n avec des nouveautés';
  static String _unlinkConfirm(String id) =>
      'Cela dissociera votre compte ($id) de tous vos feedbacks et commentaires passés. Une fois supprimé, cela ne peut pas être annulé.';
  static String _similarFound(int n) => n <= 1 ? '$n feedback similaire' : '$n feedbacks similaires';
  static String _dailyLimitReached(int limit, String time, {required bool tomorrow}) =>
      'Vous avez atteint la limite quotidienne de ${limit == 1 ? '1 publication' : '$limit publications'}. Vous pourrez publier de nouveau ${tomorrow ? 'demain' : 'aujourd’hui'} à $time.';
  static String _blockedFor(String duration) => 'Bloqué pendant $duration';
  // CLDR plural forms for 'fr' (package:intl).
  static String _blockDays(int n) => Intl.pluralLogic(n, one: '$n jour', other: '$n jours', locale: 'fr');
  static String _blockHours(int n) => Intl.pluralLogic(n, one: '$n heure', other: '$n heures', locale: 'fr');
  static String _blockMinutes(int n) => Intl.pluralLogic(n, one: '$n minute', other: '$n minutes', locale: 'fr');
}
