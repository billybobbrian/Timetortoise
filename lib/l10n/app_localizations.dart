import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('pt'),
    Locale('zh')
  ];

  /// The title of the app
  ///
  /// In en, this message translates to:
  /// **'Time Tortoise'**
  String get appTitle;

  /// Home screen title
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// Goals screen title
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goals;

  /// Schedule screen title
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// Stats screen title
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get stats;

  /// Settings screen title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Daily screen time goal title
  ///
  /// In en, this message translates to:
  /// **'Daily Screen Time'**
  String get dailyScreenTime;

  /// Custom goal creation dialog title
  ///
  /// In en, this message translates to:
  /// **'Create a Custom Goal'**
  String get createCustomGoal;

  /// Goal name input label
  ///
  /// In en, this message translates to:
  /// **'Goal Name'**
  String get goalName;

  /// Time limit setting label
  ///
  /// In en, this message translates to:
  /// **'Set Time Limit'**
  String get setTimeLimit;

  /// App selection label
  ///
  /// In en, this message translates to:
  /// **'Select Apps'**
  String get selectApps;

  /// Goal name suggestions
  ///
  /// In en, this message translates to:
  /// **'Suggestions: Social Media, Gaming, Entertainment, Shopping, News & Reading, Dating'**
  String get suggestions;

  /// Cancel button text
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Add goal button text
  ///
  /// In en, this message translates to:
  /// **'Add Goal'**
  String get addGoal;

  /// Number of selected apps
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selected(int count);

  /// Notifications permission
  ///
  /// In en, this message translates to:
  /// **'Notifications - for session alerts (optional)'**
  String get notifications;

  /// Enable notifications toggle
  ///
  /// In en, this message translates to:
  /// **'Enable Notifications'**
  String get enableNotifications;

  /// Notifications subtitle
  ///
  /// In en, this message translates to:
  /// **'Get reminders and motivational messages'**
  String get notificationsSubtitle;

  /// Appearance section title
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// Language setting
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Goal notifications section title
  ///
  /// In en, this message translates to:
  /// **'Goal Notifications'**
  String get goalNotifications;

  /// Approaching limit notification toggle
  ///
  /// In en, this message translates to:
  /// **'Approaching Limit Notification'**
  String get approachingLimitNotification;

  /// Approaching limit notification subtitle
  ///
  /// In en, this message translates to:
  /// **'Notify when you are about to hit a goal'**
  String get approachingLimitSubtitle;

  /// Threshold label
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get threshold;

  /// Work mode section title
  ///
  /// In en, this message translates to:
  /// **'Work Mode'**
  String get workMode;

  /// Enable work mode toggle
  ///
  /// In en, this message translates to:
  /// **'Enable Work Mode'**
  String get enableWorkMode;

  /// Work mode subtitle
  ///
  /// In en, this message translates to:
  /// **'Automatically track work hours'**
  String get workModeSubtitle;

  /// Work hours setting
  ///
  /// In en, this message translates to:
  /// **'Work Hours'**
  String get workHours;

  /// Account section title
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// Profile setting
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// Privacy settings title
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// Help and support setting
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpSupport;

  /// About setting
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// Logout button
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// Streak display
  ///
  /// In en, this message translates to:
  /// **'Streak: {days} days'**
  String streak(int days);

  /// Daily screen time average title
  ///
  /// In en, this message translates to:
  /// **'Daily ScreenTime Average'**
  String get dailyScreenTimeAverage;

  /// Frequently used apps title
  ///
  /// In en, this message translates to:
  /// **'Frequently Used Apps'**
  String get frequentlyUsedApps;

  /// Weekly overview title
  ///
  /// In en, this message translates to:
  /// **'Weekly Overview'**
  String get weeklyOverview;

  /// Milestones title
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get milestones;

  /// No milestones message
  ///
  /// In en, this message translates to:
  /// **'No milestones yet. Keep going!'**
  String get noMilestonesYet;

  /// Loading text
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// Error text
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No data available message
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get noDataAvailable;

  /// Up percentage from last week
  ///
  /// In en, this message translates to:
  /// **'Up {percent}% from last week'**
  String upFromLastWeek(String percent);

  /// Down percentage from last week
  ///
  /// In en, this message translates to:
  /// **'Down {percent}% from last week'**
  String downFromLastWeek(String percent);

  /// Instant focus feature title
  ///
  /// In en, this message translates to:
  /// **'Instant Focus'**
  String get instantFocus;

  /// Instant focus subtitle
  ///
  /// In en, this message translates to:
  /// **'Set a quick timer and block distracting apps.'**
  String get instantFocusSubtitle;

  /// Active schedule title
  ///
  /// In en, this message translates to:
  /// **'Active Schedule'**
  String get activeSchedule;

  /// No schedules message
  ///
  /// In en, this message translates to:
  /// **'No schedules yet.'**
  String get noSchedulesYet;

  /// Time remaining label
  ///
  /// In en, this message translates to:
  /// **'Time Remaining'**
  String get timeRemaining;

  /// Error loading usage message
  ///
  /// In en, this message translates to:
  /// **'Error loading usage: '**
  String get errorLoadingUsage;

  /// No usage data available message
  ///
  /// In en, this message translates to:
  /// **'No usage data available.'**
  String get noUsageDataAvailable;

  /// Enable screen time tracking label
  ///
  /// In en, this message translates to:
  /// **'Enable Screen Time Tracking'**
  String get enableScreenTimeTracking;

  /// Today's usage title
  ///
  /// In en, this message translates to:
  /// **'Today\'s Usage'**
  String get todaysUsage;

  /// Social media category
  ///
  /// In en, this message translates to:
  /// **'Social Media'**
  String get socialMedia;

  /// Entertainment category
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get entertainment;

  /// Productivity category
  ///
  /// In en, this message translates to:
  /// **'Productivity'**
  String get productivity;

  /// Gaming category
  ///
  /// In en, this message translates to:
  /// **'Gaming'**
  String get gaming;

  /// Other category
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// Social category
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get social;

  /// Games category
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get games;

  /// Browsing category
  ///
  /// In en, this message translates to:
  /// **'Browsing'**
  String get browsing;

  /// Communication category
  ///
  /// In en, this message translates to:
  /// **'Communication'**
  String get communication;

  /// No active schedule message
  ///
  /// In en, this message translates to:
  /// **'No active schedule'**
  String get noActiveSchedule;

  /// Manage button text
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// View schedule button text
  ///
  /// In en, this message translates to:
  /// **'View Schedule'**
  String get viewSchedule;

  /// Stop blocking button text
  ///
  /// In en, this message translates to:
  /// **'Stop Blocking'**
  String get stopBlocking;

  /// Focus mode active title
  ///
  /// In en, this message translates to:
  /// **'Focus Mode Active'**
  String get focusModeActive;

  /// Privacy protection title
  ///
  /// In en, this message translates to:
  /// **'Your Privacy is Protected'**
  String get yourPrivacyIsProtected;

  /// Privacy description
  ///
  /// In en, this message translates to:
  /// **'All your data stays on your device. Nothing is uploaded to the internet, cloud services, or shared with third parties.'**
  String get privacyDescription;

  /// What we store locally section title
  ///
  /// In en, this message translates to:
  /// **'What we store locally:'**
  String get whatWeStoreLocally;

  /// App usage for screen time calculations
  ///
  /// In en, this message translates to:
  /// **'App usage for screen time calculations'**
  String get appUsageForScreenTime;

  /// Your schedules and goals
  ///
  /// In en, this message translates to:
  /// **'Your schedules and goals'**
  String get yourSchedulesAndGoals;

  /// App preferences and settings
  ///
  /// In en, this message translates to:
  /// **'App preferences and settings'**
  String get appPreferencesAndSettings;

  /// Permissions we use section title
  ///
  /// In en, this message translates to:
  /// **'Permissions we use:'**
  String get permissionsWeUse;

  /// Accessibility service permission
  ///
  /// In en, this message translates to:
  /// **'Accessibility Service - to block apps during focus'**
  String get accessibilityService;

  /// Usage stats permission
  ///
  /// In en, this message translates to:
  /// **'Usage Stats - to track your screen time'**
  String get usageStats;

  /// Complete control message
  ///
  /// In en, this message translates to:
  /// **'You have complete control - delete all data anytime or uninstall to remove everything permanently.'**
  String get youHaveCompleteControl;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
        'de',
        'en',
        'es',
        'fr',
        'ja',
        'pt',
        'zh'
      ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'pt':
      return AppLocalizationsPt();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
