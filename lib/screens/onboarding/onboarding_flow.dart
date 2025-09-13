import 'package:flutter/material.dart';
import 'dart:io';
import 'intro_screen.dart';
import 'goal_setting_screen.dart';
import 'permission_appusage_screen.dart';
import 'permission_blocking_screen.dart';
import 'summary_screen.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key, required this.onFinish});

  final VoidCallback onFinish;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int _step = 0;

  int get _maxStep => Platform.isAndroid ? 4 : 2; // last index per platform

  void _next() {
    setState(() {
      if (_step < _maxStep) _step++;
    });
  }

  void _back() {
    setState(() {
      if (_step > 0) _step--;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = Platform.isAndroid
        ? <Widget>[
            IntroScreen(onNext: _next, onBack: null),
            GoalSettingScreen(onNext: _next, onBack: _back),
            PermissionAppUsageScreen(onNext: _next, onBack: _back),
            PermissionBlockingScreen(onNext: _next, onBack: _back),
            SummaryScreen(onFinish: widget.onFinish, onBack: _back),
          ]
        : <Widget>[
            IntroScreen(onNext: _next, onBack: null),
            GoalSettingScreen(onNext: _next, onBack: _back),
            SummaryScreen(onFinish: widget.onFinish, onBack: _back),
          ];

    final idx = _step.clamp(0, pages.length - 1);
    return pages[idx];
  }
}
