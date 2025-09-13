import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';

// Add Firebase imports
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'package:hive_flutter/hive_flutter.dart';
import 'models/focus_schedule.dart';

import 'providers/theme_provider.dart';
import 'providers/language_provider.dart';
import 'login_screen.dart';
import 'main_screen.dart';
import 'screens/onboarding/onboarding_flow.dart';
import 'root_screen.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';

// Import ScheduleManager
import 'services/schedule_manager.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

class NotificationsHelper {
  static Future<void> initialize() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
    );
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  static Future<bool> requestPermission() async {
    // Android 13+ requires explicit notification permission
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  static Future<void> showNotification(
      {required int id, required String title, required String body}) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'schedule_channel',
      'Schedule Notifications',
      channelDescription: 'Notifications for schedule start and end',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );
    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      platformChannelSpecifics,
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('Firebase initialized successfully');

    // Initialize SharedPreferences
    await SharedPreferences.getInstance();
    print('SharedPreferences initialized');

    // Initialize Hive
    await Hive.initFlutter();
    Hive.registerAdapter(FocusScheduleAdapter());
    await Hive.openBox<FocusSchedule>('schedules');
    print('Hive initialized successfully');

    // Initialize notifications
    await NotificationsHelper.initialize();
    await NotificationsHelper.requestPermission();
    print('Notifications initialized');

    // Initialize ScheduleManager - This is crucial for app blocking
    await ScheduleManager.initialize();
    print('ScheduleManager initialized successfully');
  } catch (e) {
    print('Initialization error: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Consumer<LanguageProvider>(
          builder: (context, languageProvider, child) {
            return MaterialApp(
              title: 'Time Tortoise',
              theme: themeProvider.theme,
              locale: languageProvider.currentLocale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [
                Locale('en'), // English
                Locale('es'), // Spanish
                Locale('fr'), // French
                Locale('de'), // German
                Locale('pt'), // Portuguese
                Locale('ja'), // Japanese
                Locale('zh'), // Chinese Simplified
              ],
              home: const RootScreen(),
              routes: {'/main': (context) => const MainScreen()},
            );
          },
        );
      },
    );
  }
}
