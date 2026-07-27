import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../settings/data/settings_repository.dart';
import 'dashboard_screen.dart';
import 'welcome_screen.dart';

class RootScreen extends ConsumerStatefulWidget {
  const RootScreen({super.key});

  @override
  ConsumerState<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends ConsumerState<RootScreen> {
  bool _isLoading = true;
  bool _showWelcome = false;

  @override
  void initState() {
    super.initState();
    _checkWelcomeScreen();
  }

  Future<void> _checkWelcomeScreen() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final lastShownDateStr = prefs.getString('last_welcome_date');
    
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    
    if (lastShownDateStr != todayStr) {
      // Show welcome and update the date
      await prefs.setString('last_welcome_date', todayStr);
      setState(() {
        _showWelcome = true;
        _isLoading = false;
      });
    } else {
      // Already shown today
      setState(() {
        _showWelcome = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_showWelcome) {
      return const WelcomeScreen();
    } else {
      return const DashboardScreen();
    }
  }
}
