import 'package:flutter/material.dart';

import '../../Services/auth_service.dart';
import '../../screens/welcome_screen.dart';
import 'admin_drawer.dart';
import 'admin_home_screen.dart';
import 'admin_settings_screen.dart';
import 'admin_theme.dart';
import 'manage_feedback_screen.dart';
import 'manage_users_screen.dart';
import 'upload_resources_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final AuthService _authService = AuthService();
  int _selectedIndex = 0;

  static const List<String> _titles = [
    'Home',
    'Upload Resources',
    'Manage Users',
    'Manage Feedback',
    'Setting',
  ];

  Widget _bodyForIndex() {
    switch (_selectedIndex) {
      case 0:
        return const AdminHomeScreen();
      case 1:
        return const UploadResourcesScreen();
      case 2:
        return const ManageUsersScreen();
      case 3:
        return const ManageFeedbackScreen();
      case 4:
        return const AdminSettingsScreen();
      default:
        return const AdminHomeScreen();
    }
  }

  Future<void> _logout() async {
    Navigator.pop(context);
    await _authService.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AppBar(
        backgroundColor: AdminTheme.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      drawer: AdminDrawer(
        selectedIndex: _selectedIndex,
        onSelect: (index) {
          setState(() {
            _selectedIndex = index;
          });
          Navigator.pop(context);
        },
        onLogout: _logout,
      ),
      body: _bodyForIndex(),
    );
  }
}
