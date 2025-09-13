// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Time Tortoise';

  @override
  String get home => 'Home';

  @override
  String get goals => 'Goals';

  @override
  String get schedule => 'Schedule';

  @override
  String get stats => 'Stats';

  @override
  String get settings => 'Settings';

  @override
  String get dailyScreenTime => 'Daily Screen Time';

  @override
  String get createCustomGoal => 'Create a Custom Goal';

  @override
  String get goalName => 'Goal Name';

  @override
  String get setTimeLimit => 'Set Time Limit';

  @override
  String get selectApps => 'Select Apps';

  @override
  String get suggestions =>
      'Suggestions: Social Media, Gaming, Entertainment, Shopping, News & Reading, Dating';

  @override
  String get cancel => 'Cancel';

  @override
  String get addGoal => 'Add Goal';

  @override
  String selected(int count) {
    return '$count selected';
  }

  @override
  String get notifications => 'Notifications - for session alerts (optional)';

  @override
  String get enableNotifications => 'Enable Notifications';

  @override
  String get notificationsSubtitle => 'Get reminders and motivational messages';

  @override
  String get appearance => 'Appearance';

  @override
  String get language => 'Language';

  @override
  String get goalNotifications => 'Goal Notifications';

  @override
  String get approachingLimitNotification => 'Approaching Limit Notification';

  @override
  String get approachingLimitSubtitle =>
      'Notify when you are about to hit a goal';

  @override
  String get threshold => 'Threshold';

  @override
  String get workMode => 'Work Mode';

  @override
  String get enableWorkMode => 'Enable Work Mode';

  @override
  String get workModeSubtitle => 'Automatically track work hours';

  @override
  String get workHours => 'Work Hours';

  @override
  String get account => 'Account';

  @override
  String get profile => 'Profile';

  @override
  String get privacy => 'Privacy';

  @override
  String get helpSupport => 'Help & Support';

  @override
  String get about => 'About';

  @override
  String get logout => 'Logout';

  @override
  String streak(int days) {
    return 'Streak: $days days';
  }

  @override
  String get dailyScreenTimeAverage => 'Daily ScreenTime Average';

  @override
  String get frequentlyUsedApps => 'Frequently Used Apps';

  @override
  String get weeklyOverview => 'Weekly Overview';

  @override
  String get milestones => 'Milestones';

  @override
  String get noMilestonesYet => 'No milestones yet. Keep going!';

  @override
  String get loading => 'Loading...';

  @override
  String get error => 'Error';

  @override
  String get noDataAvailable => 'No data available';

  @override
  String upFromLastWeek(String percent) {
    return 'Up $percent% from last week';
  }

  @override
  String downFromLastWeek(String percent) {
    return 'Down $percent% from last week';
  }

  @override
  String get instantFocus => 'Instant Focus';

  @override
  String get instantFocusSubtitle =>
      'Set a quick timer and block distracting apps.';

  @override
  String get activeSchedule => 'Active Schedule';

  @override
  String get noSchedulesYet => 'No schedules yet.';

  @override
  String get timeRemaining => 'Time Remaining';

  @override
  String get errorLoadingUsage => 'Error loading usage: ';

  @override
  String get noUsageDataAvailable => 'No usage data available.';

  @override
  String get enableScreenTimeTracking => 'Enable Screen Time Tracking';

  @override
  String get todaysUsage => 'Today\'s Usage';

  @override
  String get socialMedia => 'Social Media';

  @override
  String get entertainment => 'Entertainment';

  @override
  String get productivity => 'Productivity';

  @override
  String get gaming => 'Gaming';

  @override
  String get other => 'Other';

  @override
  String get social => 'Social';

  @override
  String get games => 'Games';

  @override
  String get browsing => 'Browsing';

  @override
  String get communication => 'Communication';

  @override
  String get noActiveSchedule => 'No active schedule';

  @override
  String get manage => 'Manage';

  @override
  String get viewSchedule => 'View Schedule';

  @override
  String get stopBlocking => 'Stop Blocking';

  @override
  String get focusModeActive => 'Focus Mode Active';

  @override
  String get yourPrivacyIsProtected => 'Your Privacy is Protected';

  @override
  String get privacyDescription =>
      'All your data stays on your device. Nothing is uploaded to the internet, cloud services, or shared with third parties.';

  @override
  String get whatWeStoreLocally => 'What we store locally:';

  @override
  String get appUsageForScreenTime => 'App usage for screen time calculations';

  @override
  String get yourSchedulesAndGoals => 'Your schedules and goals';

  @override
  String get appPreferencesAndSettings => 'App preferences and settings';

  @override
  String get permissionsWeUse => 'Permissions we use:';

  @override
  String get accessibilityService =>
      'Accessibility Service - to block apps during focus';

  @override
  String get usageStats => 'Usage Stats - to track your screen time';

  @override
  String get youHaveCompleteControl =>
      'You have complete control - delete all data anytime or uninstall to remove everything permanently.';
}
