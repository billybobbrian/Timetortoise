import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../l10n/app_localizations.dart';
import 'privacy_screen.dart';
import '../main.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<bool> _notificationsEnabledFuture;

  static const MethodChannel _channel =
      MethodChannel('com.example.time_tortoise/usage_stats');

  Future<void> _openUsageAccessSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openUsageAccessSettings');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to open settings: $e')),
      );
    }
  }

  Future<void> _openAccessibilitySettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to open accessibility settings: $e')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _notificationsEnabledFuture = _loadNotificationPreference();
  }

  Future<bool> _loadNotificationPreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('notifications_enabled') ?? true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.settings),
          centerTitle: true),
      body: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return ListView(
            children: [
              _buildSection(
                title: AppLocalizations.of(context)!.notifications,
                children: [
                  FutureBuilder<bool>(
                    future: _notificationsEnabledFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        // Show a loading indicator while the preference is being read.
                        return ListTile(
                          title: Text(AppLocalizations.of(context)!
                              .enableNotifications),
                          subtitle: Text(AppLocalizations.of(context)!
                              .notificationsSubtitle),
                          trailing: const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.0),
                          ),
                        );
                      }

                      bool currentVal = snapshot.data ?? true;

                      return SwitchListTile(
                        title: Text(
                            AppLocalizations.of(context)!.enableNotifications),
                        subtitle: Text(AppLocalizations.of(context)!
                            .notificationsSubtitle),
                        value: currentVal,
                        onChanged: (value) async {
                          bool next = value;
                          if (value) {
                            final granted =
                                await NotificationsHelper.requestPermission();
                            if (!granted) {
                              next = false;
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Notification permission denied')),
                                );
                              }
                            }
                          }
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setBool('notifications_enabled', next);
                          if (mounted) {
                            setState(() {
                              // Re-fetch the future to update the UI correctly
                              _notificationsEnabledFuture = Future.value(next);
                            });
                          }
                        },
                      );
                    },
                  ),
                ],
              ),
              _buildSection(
                title: 'Permissions',
                children: [
                  ListTile(
                    leading: const Icon(Icons.security),
                    title: const Text('Enable Screen Time Tracking'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openUsageAccessSettings,
                  ),
                  ListTile(
                    leading: const Icon(Icons.block),
                    title: const Text('Enable App Blocking'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openAccessibilitySettings,
                  ),
                ],
              ),
              _buildSection(
                title: AppLocalizations.of(context)!.appearance,
                children: [
                  Consumer<LanguageProvider>(
                    builder: (context, languageProvider, child) {
                      return ListTile(
                        title: Text(AppLocalizations.of(context)!.language),
                        subtitle: Text(languageProvider.getLanguageName(
                            languageProvider.currentLocale.languageCode)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          _showLanguageSelectionDialog(
                              context, languageProvider);
                        },
                      );
                    },
                  ),
                  SwitchListTile(
                    title: const Text('Dark Mode'),
                    value: Provider.of<ThemeProvider>(context).isDarkMode,
                    onChanged: (_) =>
                        Provider.of<ThemeProvider>(context, listen: false)
                            .toggleTheme(),
                  ),
                ],
              ),
              _buildSection(
                title: AppLocalizations.of(context)!.account,
                children: [
                  ListTile(
                    title: const Text('Reset Onboarding (Dev)'),
                    leading: const Icon(Icons.replay),
                    onTap: () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('onboarding_complete', false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Onboarding reset. Please restart the app.'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                  ),
                  ListTile(
                    title: Text(AppLocalizations.of(context)!.profile),
                    leading: const Icon(Icons.person),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      // TODO: Implement profile settings
                    },
                  ),
                  ListTile(
                    title: Text(AppLocalizations.of(context)!.privacy),
                    leading: const Icon(Icons.privacy_tip),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrivacyScreen(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    title: Text(AppLocalizations.of(context)!.helpSupport),
                    leading: const Icon(Icons.help),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      // TODO: Implement help & support
                    },
                  ),
                  ListTile(
                    title: Text(AppLocalizations.of(context)!.about),
                    leading: const Icon(Icons.info),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      _showAbout(context);
                    },
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
        ),
        ...children,
        const Divider(),
      ],
    );
  }

  void _showLanguageSelectionDialog(
      BuildContext context, LanguageProvider languageProvider) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.language),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: languageProvider.supportedLanguages.length,
              itemBuilder: (context, index) {
                final language = languageProvider.supportedLanguages[index];
                final isSelected = language['code'] ==
                    languageProvider.currentLocale.languageCode;

                return ListTile(
                  title: Text(language['name']!),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: Colors.blue)
                      : null,
                  onTap: () {
                    languageProvider.setLanguage(language['code']!);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
          ],
        );
      },
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Time Tortoise',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(Icons.adb, size: 40),
      children: [
        const SizedBox(height: 8),
        const Text(
          'Time Tortoise v1.0\n\n'
          'Built around the philosophy that slow and steady wins the race. '
          'Time Tortoise helps you get your time back by building sustainable '
          'digital wellness habits through gentle accountability and positive reinforcement.\n\n'
          'Features:',
          style: TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.only(left: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('• Block distracting apps during focus sessions'),
              Text('• Schedule focused work periods throughout your day'),
              Text('• Set and track personalized screen time goals'),
              Text('• Earn achievement belts as you build better habits'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text('Version 1.0\nCreated by Brian Gay'),
      ],
    );
  }
}
