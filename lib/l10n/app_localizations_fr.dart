// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Tortue du Temps';

  @override
  String get home => 'Accueil';

  @override
  String get goals => 'Objectifs';

  @override
  String get schedule => 'Planning';

  @override
  String get stats => 'Statistiques';

  @override
  String get settings => 'Paramètres';

  @override
  String get dailyScreenTime => 'Temps d\'Écran Quotidien';

  @override
  String get createCustomGoal => 'Créer un Objectif Personnalisé';

  @override
  String get goalName => 'Nom de l\'Objectif';

  @override
  String get setTimeLimit => 'Définir la Limite de Temps';

  @override
  String get selectApps => 'Sélectionner les Applications';

  @override
  String get suggestions =>
      'Suggestions: Réseaux Sociaux, Jeux, Divertissement, Shopping, Actualités et Lecture, Rencontres';

  @override
  String get cancel => 'Annuler';

  @override
  String get addGoal => 'Ajouter l\'Objectif';

  @override
  String selected(int count) {
    return '$count sélectionné';
  }

  @override
  String get notifications =>
      'Notifications - pour les alertes de session (optionnel)';

  @override
  String get enableNotifications => 'Activer les Notifications';

  @override
  String get notificationsSubtitle =>
      'Recevoir des rappels et messages motivants';

  @override
  String get appearance => 'Apparence';

  @override
  String get language => 'Langue';

  @override
  String get goalNotifications => 'Notifications d\'Objectifs';

  @override
  String get approachingLimitNotification =>
      'Notification de Limite Approchante';

  @override
  String get approachingLimitSubtitle =>
      'Notifier quand vous êtes sur le point d\'atteindre un objectif';

  @override
  String get threshold => 'Seuil';

  @override
  String get workMode => 'Mode Travail';

  @override
  String get enableWorkMode => 'Activer le Mode Travail';

  @override
  String get workModeSubtitle => 'Suivre automatiquement les heures de travail';

  @override
  String get workHours => 'Heures de Travail';

  @override
  String get account => 'Compte';

  @override
  String get profile => 'Profil';

  @override
  String get privacy => 'Confidentialité';

  @override
  String get helpSupport => 'Aide et Support';

  @override
  String get about => 'À Propos';

  @override
  String get logout => 'Déconnexion';

  @override
  String streak(int days) {
    return 'Série: $days jours';
  }

  @override
  String get dailyScreenTimeAverage => 'Moyenne Quotidienne';

  @override
  String get frequentlyUsedApps => 'Applications Fréquemment Utilisées';

  @override
  String get weeklyOverview => 'Aperçu Hebdomadaire';

  @override
  String get milestones => 'Jalons';

  @override
  String get noMilestonesYet => 'Aucun jalon pour le moment. Continuez !';

  @override
  String get loading => 'Chargement...';

  @override
  String get error => 'Erreur';

  @override
  String get noDataAvailable => 'Aucune donnée disponible';

  @override
  String upFromLastWeek(String percent) {
    return 'Hausse de $percent% par rapport à la semaine dernière';
  }

  @override
  String downFromLastWeek(String percent) {
    return 'Baisse de $percent% par rapport à la semaine dernière';
  }

  @override
  String get instantFocus => 'Focus Instantané';

  @override
  String get instantFocusSubtitle =>
      'Définissez un minuteur rapide et bloquez les applications distrayantes.';

  @override
  String get activeSchedule => 'Planning Actif';

  @override
  String get noSchedulesYet => 'Aucun planning pour le moment.';

  @override
  String get timeRemaining => 'Temps Restant';

  @override
  String get errorLoadingUsage =>
      'Erreur lors du chargement de l\'utilisation : ';

  @override
  String get noUsageDataAvailable => 'Aucune donnée d\'utilisation disponible.';

  @override
  String get enableScreenTimeTracking => 'Activer le Suivi du Temps d\'Écran';

  @override
  String get todaysUsage => 'Utilisation d\'Aujourd\'hui';

  @override
  String get socialMedia => 'Réseaux Sociaux';

  @override
  String get entertainment => 'Divertissement';

  @override
  String get productivity => 'Productivité';

  @override
  String get gaming => 'Jeux';

  @override
  String get other => 'Autres';

  @override
  String get social => 'Social';

  @override
  String get games => 'Jeux';

  @override
  String get browsing => 'Navigation';

  @override
  String get communication => 'Communication';

  @override
  String get noActiveSchedule => 'Aucun planning actif';

  @override
  String get manage => 'Gérer';

  @override
  String get viewSchedule => 'Voir le Planning';

  @override
  String get stopBlocking => 'Arrêter le Blocage';

  @override
  String get focusModeActive => 'Mode Focus Actif';

  @override
  String get yourPrivacyIsProtected => 'Votre Confidentialité Est Protégée';

  @override
  String get privacyDescription =>
      'Toutes vos données restent sur votre appareil. Rien n\'est téléchargé sur Internet, les services cloud, ou partagé avec des tiers.';

  @override
  String get whatWeStoreLocally => 'Ce que nous stockons localement :';

  @override
  String get appUsageForScreenTime =>
      'Utilisation des applications pour les calculs de temps d\'écran';

  @override
  String get yourSchedulesAndGoals => 'Vos plannings et objectifs';

  @override
  String get appPreferencesAndSettings =>
      'Préférences et paramètres de l\'application';

  @override
  String get permissionsWeUse => 'Permissions que nous utilisons :';

  @override
  String get accessibilityService =>
      'Service d\'Accessibilité - pour bloquer les applications pendant la concentration';

  @override
  String get usageStats =>
      'Statistiques d\'Utilisation - pour suivre votre temps d\'écran';

  @override
  String get youHaveCompleteControl =>
      'Vous avez un contrôle total - supprimez toutes les données à tout moment ou désinstallez pour tout supprimer définitivement.';
}
