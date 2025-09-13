import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/goals_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/settings_screen.dart';
import 'package:provider/provider.dart';
import 'providers/theme_provider.dart';
import 'services/stats_data_manager.dart';
import 'l10n/app_localizations.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  Map<String, dynamic>? _activeScheduleToHighlight;
  late StatsDataManager _statsDataManager;

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return HomeScreen(
          onNavigateToSchedule: (activeSchedule) =>
              _navigateToScheduleWithHighlight(activeSchedule),
        );
      case 1:
        return const GoalsScreen();
      case 2:
        return ScheduleScreen(activeSchedule: _activeScheduleToHighlight);
      case 3:
      default:
        return const StatsScreen();
    }
  }

  @override
  void initState() {
    super.initState();
    _statsDataManager = StatsDataManager();
    _statsDataManager.initialize(); // Start background loading
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _navigateToScheduleWithHighlight(Map<String, dynamic>? activeSchedule) {
    setState(() {
      _selectedIndex = 2; // Switch to schedule tab (now index 2)
      _activeScheduleToHighlight = activeSchedule;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<StatsDataManager>.value(
      value: _statsDataManager,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.appTitle),
          // Removed settings button from actions
        ),
        drawer: Drawer(
          child: Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) => ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: BoxDecoration(
                    color: Colors.green,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppLocalizations.of(context)!.appTitle,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('Productivity & Screen Time',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 14)),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.home),
                  title: Text(AppLocalizations.of(context)!.home),
                  selected: _selectedIndex == 0,
                  onTap: () {
                    Navigator.pop(context);
                    _onItemTapped(0);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.flag),
                  title: Text(AppLocalizations.of(context)!.goals),
                  selected: _selectedIndex == 1,
                  onTap: () {
                    Navigator.pop(context);
                    _onItemTapped(1);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: Text(AppLocalizations.of(context)!.schedule),
                  selected: _selectedIndex == 2,
                  onTap: () {
                    Navigator.pop(context);
                    _onItemTapped(2);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.bar_chart),
                  title: Text(AppLocalizations.of(context)!.stats),
                  selected: _selectedIndex == 3,
                  onTap: () {
                    Navigator.pop(context);
                    _onItemTapped(3);
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.settings),
                  title: Text(AppLocalizations.of(context)!.settings),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const SettingsScreen()),
                    );
                  },
                ),
                SwitchListTile(
                  title: const Text('Dark Mode'),
                  secondary: const Icon(Icons.dark_mode),
                  value: themeProvider.isDarkMode,
                  onChanged: (value) {
                    themeProvider.toggleTheme();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.volunteer_activism),
                  title: const Text('Donate'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const _DonatePlaceholderScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        body: _buildBody(),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onItemTapped,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: AppLocalizations.of(context)!.home,
            ),
            NavigationDestination(
              icon: Icon(Icons.flag_outlined),
              selectedIcon: Icon(Icons.flag),
              label: AppLocalizations.of(context)!.goals,
            ),
            NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule),
              label: AppLocalizations.of(context)!.schedule,
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: AppLocalizations.of(context)!.stats,
            ),
          ],
        ),
      ),
    );
  }
}

class _DonatePlaceholderScreen extends StatelessWidget {
  const _DonatePlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Donate')),
      body: const Center(
        child: Text('Donation screen coming soon'),
      ),
    );
  }
}
