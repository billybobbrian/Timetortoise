// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Zeit-Schildkröte';

  @override
  String get home => 'Startseite';

  @override
  String get goals => 'Ziele';

  @override
  String get schedule => 'Zeitplan';

  @override
  String get stats => 'Statistiken';

  @override
  String get settings => 'Einstellungen';

  @override
  String get dailyScreenTime => 'Tägliche Bildschirmzeit';

  @override
  String get createCustomGoal => 'Benutzerdefiniertes Ziel erstellen';

  @override
  String get goalName => 'Zielname';

  @override
  String get setTimeLimit => 'Zeitlimit festlegen';

  @override
  String get selectApps => 'Apps auswählen';

  @override
  String get suggestions =>
      'Vorschläge: Soziale Medien, Spiele, Unterhaltung, Shopping, Nachrichten & Lesen, Dating';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get addGoal => 'Ziel hinzufügen';

  @override
  String selected(int count) {
    return '$count ausgewählt';
  }

  @override
  String get notifications =>
      'Benachrichtigungen - für Sitzungsalarme (optional)';

  @override
  String get enableNotifications => 'Benachrichtigungen aktivieren';

  @override
  String get notificationsSubtitle =>
      'Erhalten Sie Erinnerungen und motivierende Nachrichten';

  @override
  String get appearance => 'Erscheinungsbild';

  @override
  String get language => 'Sprache';

  @override
  String get goalNotifications => 'Ziel-Benachrichtigungen';

  @override
  String get approachingLimitNotification => 'Grenzwert-Benachrichtigung';

  @override
  String get approachingLimitSubtitle =>
      'Benachrichtigen, wenn Sie ein Ziel fast erreichen';

  @override
  String get threshold => 'Schwellenwert';

  @override
  String get workMode => 'Arbeitsmodus';

  @override
  String get enableWorkMode => 'Arbeitsmodus aktivieren';

  @override
  String get workModeSubtitle => 'Arbeitszeiten automatisch verfolgen';

  @override
  String get workHours => 'Arbeitszeiten';

  @override
  String get account => 'Konto';

  @override
  String get profile => 'Profil';

  @override
  String get privacy => 'Datenschutz';

  @override
  String get helpSupport => 'Hilfe & Support';

  @override
  String get about => 'Über';

  @override
  String get logout => 'Abmelden';

  @override
  String streak(int days) {
    return 'Serie: $days Tage';
  }

  @override
  String get dailyScreenTimeAverage => 'Täglicher Durchschnitt';

  @override
  String get frequentlyUsedApps => 'Häufig verwendete Apps';

  @override
  String get weeklyOverview => 'Wöchentliche Übersicht';

  @override
  String get milestones => 'Meilensteine';

  @override
  String get noMilestonesYet => 'Noch keine Meilensteine. Weiter so!';

  @override
  String get loading => 'Laden...';

  @override
  String get error => 'Fehler';

  @override
  String get noDataAvailable => 'Keine Daten verfügbar';

  @override
  String upFromLastWeek(String percent) {
    return 'Um $percent% gestiegen im Vergleich zur letzten Woche';
  }

  @override
  String downFromLastWeek(String percent) {
    return 'Um $percent% gesunken im Vergleich zur letzten Woche';
  }

  @override
  String get instantFocus => 'Sofortiger Fokus';

  @override
  String get instantFocusSubtitle =>
      'Stellen Sie einen schnellen Timer ein und blockieren Sie ablenkende Apps.';

  @override
  String get activeSchedule => 'Aktiver Zeitplan';

  @override
  String get noSchedulesYet => 'Noch keine Zeitpläne.';

  @override
  String get timeRemaining => 'Verbleibende Zeit';

  @override
  String get errorLoadingUsage => 'Fehler beim Laden der Nutzung: ';

  @override
  String get noUsageDataAvailable => 'Keine Nutzungsdaten verfügbar.';

  @override
  String get enableScreenTimeTracking => 'Bildschirmzeit-Tracking aktivieren';

  @override
  String get todaysUsage => 'Heutige Nutzung';

  @override
  String get socialMedia => 'Soziale Medien';

  @override
  String get entertainment => 'Unterhaltung';

  @override
  String get productivity => 'Produktivität';

  @override
  String get gaming => 'Spiele';

  @override
  String get other => 'Sonstiges';

  @override
  String get social => 'Social';

  @override
  String get games => 'Spiele';

  @override
  String get browsing => 'Browser';

  @override
  String get communication => 'Kommunikation';

  @override
  String get noActiveSchedule => 'Kein aktiver Zeitplan';

  @override
  String get manage => 'Verwalten';

  @override
  String get viewSchedule => 'Zeitplan anzeigen';

  @override
  String get stopBlocking => 'Blockierung stoppen';

  @override
  String get focusModeActive => 'Fokusmodus aktiv';

  @override
  String get yourPrivacyIsProtected => 'Ihre Privatsphäre Ist Geschützt';

  @override
  String get privacyDescription =>
      'Alle Ihre Daten bleiben auf Ihrem Gerät. Nichts wird ins Internet hochgeladen, zu Cloud-Diensten oder an Dritte weitergegeben.';

  @override
  String get whatWeStoreLocally => 'Was wir lokal speichern:';

  @override
  String get appUsageForScreenTime =>
      'App-Nutzung für Bildschirmzeit-Berechnungen';

  @override
  String get yourSchedulesAndGoals => 'Ihre Zeitpläne und Ziele';

  @override
  String get appPreferencesAndSettings => 'App-Einstellungen und -Präferenzen';

  @override
  String get permissionsWeUse => 'Berechtigungen, die wir verwenden:';

  @override
  String get accessibilityService =>
      'Barrierefreiheit-Service - zum Blockieren von Apps während des Fokus';

  @override
  String get usageStats =>
      'Nutzungsstatistiken - zur Verfolgung Ihrer Bildschirmzeit';

  @override
  String get youHaveCompleteControl =>
      'Sie haben die vollständige Kontrolle - löschen Sie alle Daten jederzeit oder deinstallieren Sie, um alles dauerhaft zu entfernen.';
}
