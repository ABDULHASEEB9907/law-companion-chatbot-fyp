import 'package:flutter/material.dart';

import 'admin_theme.dart';

class AdminDrawer extends StatelessWidget {
  const AdminDrawer({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AdminTheme.card,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: const BoxDecoration(
                color: AdminTheme.background,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'Assets/image/logo.png',
                    width: 56,
                    height: 56,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Admin Panel',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Law Companion',
                    style: TextStyle(
                      color: AdminTheme.accent,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _item(
              index: 0,
              icon: Icons.home_outlined,
              selectedIcon: Icons.home,
              label: 'Home',
            ),
            _item(
              index: 1,
              icon: Icons.cloud_upload_outlined,
              selectedIcon: Icons.cloud_upload,
              label: 'Upload Resources',
            ),
            _item(
              index: 2,
              icon: Icons.people_outline,
              selectedIcon: Icons.people,
              label: 'Manage Users',
            ),
            _item(
              index: 3,
              icon: Icons.feedback_outlined,
              selectedIcon: Icons.feedback,
              label: 'Manage Feedback',
            ),
            _item(
              index: 4,
              icon: Icons.settings_outlined,
              selectedIcon: Icons.settings,
              label: 'Setting',
            ),
            const Spacer(),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.logout, color: AdminTheme.accent),
              title: const Text(
                'Logout',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: onLogout,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _item({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
  }) {
    final selected = selectedIndex == index;
    return ListTile(
      selected: selected,
      selectedTileColor: AdminTheme.accent.withOpacity(0.12),
      leading: Icon(
        selected ? selectedIcon : icon,
        color: selected ? AdminTheme.accent : Colors.white70,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: selected ? AdminTheme.accent : Colors.white,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
        ),
      ),
      onTap: () => onSelect(index),
    );
  }
}
