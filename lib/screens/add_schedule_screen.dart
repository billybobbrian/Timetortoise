import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../models/focus_schedule.dart';
import 'package:uuid/uuid.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'dart:io' show Platform;
import 'package:shared_preferences/shared_preferences.dart';

class AddScheduleScreen extends StatefulWidget {
  const AddScheduleScreen({super.key});

  @override
  _AddScheduleScreenState createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _searchController = TextEditingController();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 17, minute: 0);
  String _searchQuery = '';

  final List<String> _allDays = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat'
  ];
  final List<String> _selectedDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  // Helper method to get display text for days
  String _getDayDisplayText(String day) {
    final dayMap = {
      'Mon': 'M',
      'Tue': 'T',
      'Wed': 'W',
      'Thu': 'Th',
      'Fri': 'F',
      'Sat': 'S',
      'Sun': 'S',
    };
    return dayMap[day] ?? day;
  }

  bool _notifyForSchedule = true;

  List<AppInfo> _installedApps = [];
  bool _loadingApps = false;
  List<String> _selectedBlockedApps = [];

  @override
  void initState() {
    super.initState();
    _fetchInstalledApps();
    _bellController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
  }

  Future<void> _fetchInstalledApps() async {
    setState(() {
      _loadingApps = true;
    });
    final apps = await InstalledApps.getInstalledApps(true, true);
    setState(() {
      _installedApps = apps;
      _loadingApps = false;
    });
  }

  List<Map<String, dynamic>> get _filteredApps {
    if (_searchQuery.isEmpty) {
      return _installedApps
          .map((app) => {
                'name': app.name,
                'package': app.packageName,
                'icon': app.icon,
                'isSelected': _selectedBlockedApps.contains(app.packageName)
              })
          .toList();
    }
    return _installedApps
        .where((app) =>
            app.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .map((app) => {
              'name': app.name,
              'package': app.packageName,
              'icon': app.icon,
              'isSelected': _selectedBlockedApps.contains(app.packageName)
            })
        .toList();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  void _clearSearch() {
    setState(() {
      _searchQuery = '';
      _searchController.clear();
    });
  }

  void _showCupertinoTimePicker(BuildContext context, bool isStartTime) {
    final initialTime = isStartTime ? _startTime : _endTime;
    int selectedHour = initialTime.hour;
    int selectedMinute = initialTime.minute;

    showModalBottomSheet(
      context: context,
      builder: (BuildContext builder) {
        return SizedBox(
          height: 250,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: FixedExtentScrollController(
                          initialItem: selectedHour,
                        ),
                        itemExtent: 32.0,
                        onSelectedItemChanged: (int value) {
                          selectedHour = value;
                        },
                        children: List<Widget>.generate(24, (int index) {
                          return Center(
                            child: Text(index.toString().padLeft(2, '0')),
                          );
                        }),
                      ),
                    ),
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: FixedExtentScrollController(
                          initialItem: selectedMinute,
                        ),
                        itemExtent: 32.0,
                        onSelectedItemChanged: (int value) {
                          selectedMinute = value;
                        },
                        children: List<Widget>.generate(60, (int index) {
                          return Center(
                            child: Text(index.toString().padLeft(2, '0')),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              CupertinoButton(
                child: const Text('Set'),
                onPressed: () {
                  setState(() {
                    if (isStartTime) {
                      _startTime =
                          TimeOfDay(hour: selectedHour, minute: selectedMinute);
                    } else {
                      _endTime =
                          TimeOfDay(hour: selectedHour, minute: selectedMinute);
                    }
                  });
                  Navigator.of(context).pop();
                },
              )
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickTime(BuildContext context, bool isStartTime) async {
    if (Platform.isIOS) {
      _showCupertinoTimePicker(context, isStartTime);
    } else if (Platform.isAndroid) {
      final initialTime = isStartTime ? _startTime : _endTime;
      final picked = await showTimePicker(
        context: context,
        initialTime: initialTime,
      );
      if (picked != null) {
        setState(() {
          if (isStartTime) {
            _startTime = picked;
          } else {
            _endTime = picked;
          }
        });
      }
    }
  }

  void _toggleAppSelection(int index) {
    final app = _installedApps[index];
    setState(() {
      if (_selectedBlockedApps.contains(app.packageName)) {
        _selectedBlockedApps.remove(app.packageName);
      } else {
        _selectedBlockedApps.add(app.packageName);
      }
    });
  }

  void _toggleDay(String day) {
    setState(() {
      if (_selectedDays.contains(day)) {
        _selectedDays.remove(day);
      } else {
        _selectedDays.add(day);
      }
    });
  }

  void _saveSchedule() {
    if (_formKey.currentState?.validate() != true) return;
    final blockedApps = List<String>.from(_selectedBlockedApps);
    final schedule = FocusSchedule(
      id: const Uuid().v4(),
      name: _nameController.text.trim(),
      startHour: _startTime.hour,
      startMinute: _startTime.minute,
      endHour: _endTime.hour,
      endMinute: _endTime.minute,
      blockedApps: blockedApps,
      days: List<String>.from(_selectedDays),
      isEnabled: true,
      notificationsEnabled: _notifyForSchedule,
    );
    // Persist allowBreaks flag keyed by schedule id (default true)
    SharedPreferences.getInstance().then((prefs) async {
      await prefs.setBool('schedule_allow_breaks_${schedule.id}', _allowBreaks);
    });
    Navigator.of(context).pop(schedule);
  }

  // Break settings
  bool _allowBreaks = true;
  int _breakFrequency = 30; // in minutes
  int _breakDuration = 5; // in minutes
  final List<String> _breakAllowedApps = [];
  String _breakSearch = '';
  bool _notifyForBreaks = true;
  late AnimationController _bellController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Schedule'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            // Schedule Name
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Schedule Name',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        hintText: 'Enter schedule name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a schedule name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    // Days of the week selector
                    Row(
                      children: _allDays.map((day) {
                        final bool isSelected = _selectedDays.contains(day);
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: day == 'Sat' ? 0 : 4,
                            ),
                            child: ChoiceChip(
                              label: Text(
                                _getDayDisplayText(day),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      isSelected ? Colors.white : Colors.black,
                                ),
                              ),
                              selected: isSelected,
                              onSelected: (_) => _toggleDay(day),
                              selectedColor: Colors.blue,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : Colors.black,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              backgroundColor: Colors.grey[200],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 2, vertical: 6),
                              showCheckmark: false,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Notify when schedule starts/stops'),
                      value: _notifyForSchedule,
                      onChanged: (val) {
                        setState(() {
                          _notifyForSchedule = val;
                          if (val) {
                            _bellController.forward(from: 0).then((_) {
                              _bellController.reverse();
                            });
                          }
                        });
                      },
                      secondary: RotationTransition(
                        turns: Tween(begin: 0.0, end: 0.1)
                            .chain(CurveTween(curve: Curves.elasticIn))
                            .animate(_bellController),
                        child: Icon(
                          _notifyForSchedule
                              ? Icons.notifications_active
                              : Icons.notifications_off,
                          color: _notifyForSchedule ? Colors.blue : Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      title: const Text('Allow breaks during session'),
                      value: _allowBreaks,
                      onChanged: (val) {
                        setState(() => _allowBreaks = val);
                      },
                      secondary: Icon(
                        _allowBreaks ? Icons.coffee : Icons.coffee_outlined,
                        color: _allowBreaks ? Colors.orange : Colors.grey,
                      ),
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Time Selection
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Time',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Start Time'),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () => _pickTime(context, true),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.grey),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _startTime.format(context),
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                      const Icon(Icons.access_time),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('End Time'),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () => _pickTime(context, false),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.grey),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _endTime.format(context),
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                      const Icon(Icons.access_time),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // App Selection
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Text(
                              'Apps to Block',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.block, color: Colors.red, size: 20),
                          ],
                        ),
                        Text(
                          '${_installedApps.where((app) => _selectedBlockedApps.contains(app.packageName)).length} selected',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Select apps that should be blocked during this schedule',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search apps...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: _clearSearch,
                              )
                            : null,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                      onChanged: _onSearchChanged,
                    ),
                    const SizedBox(height: 16),
                    _loadingApps
                        ? const Center(child: CircularProgressIndicator())
                        : SizedBox(
                            height: 360,
                            child: GridView.builder(
                              itemCount: _filteredApps.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 0.8,
                              ),
                              itemBuilder: (context, idx) {
                                final app = _filteredApps[idx];
                                final isSelected = app['isSelected'];
                                return GestureDetector(
                                  onTap: () => _toggleAppSelection(idx),
                                  child: Column(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? Colors.red.withOpacity(0.2)
                                              : Colors.grey[200],
                                          border: Border.all(
                                            color: isSelected
                                                ? Colors.red
                                                : Colors.transparent,
                                            width: 2,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.all(10),
                                        child: app['icon'] != null
                                            ? Image.memory(app['icon']!,
                                                width: 32, height: 32)
                                            : const Icon(Icons.apps, size: 32),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(app['name'],
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: isSelected
                                                  ? Colors.red
                                                  : (Theme.of(context)
                                                              .brightness ==
                                                          Brightness.dark
                                                      ? Colors.white
                                                      : Colors.black))),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                  ],
                ),
              ),
            ),

            // Removed extra bottom padding to avoid gap above buttons
            const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 16),
        child: Container(
          padding:
              const EdgeInsets.fromLTRB(16, 8, 16, 0), // remove bottom padding
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Colors.grey),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saveSchedule,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    _bellController.dispose();
    super.dispose();
  }
}
