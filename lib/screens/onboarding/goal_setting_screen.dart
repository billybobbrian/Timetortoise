import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GoalSettingScreen extends StatefulWidget {
  const GoalSettingScreen(
      {super.key, required this.onNext, required this.onBack});

  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  State<GoalSettingScreen> createState() => _GoalSettingScreenState();
}

class _GoalSettingScreenState extends State<GoalSettingScreen> {
  double _minutes = 120;

  @override
  void initState() {
    super.initState();
    _loadSavedMinutes();
  }

  Future<void> _loadSavedMinutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt('daily_screen_time_goal');
      if (saved != null && mounted) {
        // clamp to slider range (30..480)
        final clamped = saved.clamp(30, 480);
        setState(() {
          _minutes = clamped.toDouble();
        });
      }
    } catch (_) {}
  }

  Future<void> _persistMinutes(int minutes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('daily_screen_time_goal', minutes.clamp(30, 480));
    } catch (_) {}
  }

  String _formatTime(double minutes) {
    final int h = minutes ~/ 60;
    final int m = minutes.toInt() % 60;
    if (h > 0) {
      return '${h}h ${m}m';
    } else {
      return '${m}m';
    }
  }

  void _onSetGoalAndContinue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('daily_screen_time_goal', _minutes.toInt());
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                children: [
                  const Text(
                    "Let's set your first goal. How much daily screen time do you want to aim for?",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 32),
                  Column(
                    children: [
                      Text(
                        _formatTime(_minutes),
                        style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue),
                      ),
                      SizedBox(
                        height: 180,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 2,
                            thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 18),
                            overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 28),
                          ),
                          child: Slider(
                            min: 30,
                            max: 480,
                            divisions: 90,
                            value: _minutes,
                            onChanged: (v) {
                              setState(() => _minutes = v);
                              _persistMinutes(v.toInt());
                            },
                            activeColor: Colors.blue,
                            inactiveColor: Colors.blue[100],
                          ),
                        ),
                      ),
                      const Text('Set between 30 minutes and 8 hours',
                          style: TextStyle(fontSize: 14)),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios),
                    onPressed: widget.onBack,
                    color: Colors.blue,
                    iconSize: 32,
                  ),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _onSetGoalAndContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(32),
                        ),
                      ),
                      child: const Text('Set Goal & Continue',
                          style: TextStyle(fontSize: 20)),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_ios),
                    onPressed: _onSetGoalAndContinue,
                    color: Colors.blue,
                    iconSize: 32,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
