import 'package:flutter/material.dart';

import '../../Models/user_model.dart';
import '../../Services/user_admin_service.dart';
import 'admin_theme.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final UserAdminService _userAdminService = UserAdminService();

  Future<void> _confirmAndRun({
    required String title,
    required String message,
    required Future<void> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AdminTheme.card,
          title: Text(title, style: const TextStyle(color: Colors.white)),
          content: Text(message, style: const TextStyle(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Confirm',
                style: TextStyle(color: AdminTheme.accent),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title completed'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll(RegExp(r'\[.*\]'), '').trim()),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<UserModel>>(
        stream: _userAdminService.watchUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AdminTheme.accent),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'No registered users found.',
                style: TextStyle(color: Colors.white60),
              ),
            );
          }

          final users = snapshot.data!;
          final currentUid = _userAdminService.currentUserId;

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final isSelf = user.uid == currentUid;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AdminTheme.card,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: user.isAdmin
                            ? Colors.redAccent.withOpacity(0.12)
                            : AdminTheme.accent.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        user.isAdmin
                            ? Icons.admin_panel_settings
                            : Icons.person,
                        color: user.isAdmin
                            ? Colors.redAccent
                            : AdminTheme.accent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name.isEmpty ? 'No Name' : user.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.email.isEmpty ? 'No Email' : user.email,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 13,
                            ),
                          ),
                          if (user.isBlocked) ...[
                            const SizedBox(height: 6),
                            const Text(
                              'Blocked',
                              style: TextStyle(
                                color: Colors.orangeAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (user.isAdmin)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: Colors.redAccent.withOpacity(0.3),
                          ),
                        ),
                        child: const Text(
                          'Admin',
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    PopupMenuButton<String>(
                      enabled: !isSelf,
                      color: AdminTheme.background,
                      icon: Icon(
                        Icons.more_vert,
                        color: isSelf ? Colors.white24 : Colors.white70,
                      ),
                      onSelected: (value) {
                        if (value == 'admin') {
                          _confirmAndRun(
                            title: user.isAdmin ? 'Remove admin' : 'Make admin',
                            message: user.isAdmin
                                ? 'Remove admin access for ${user.name}?'
                                : 'Give admin access to ${user.name}?',
                            action: () => _userAdminService.setAdmin(
                              uid: user.uid,
                              isAdmin: !user.isAdmin,
                            ),
                          );
                        } else if (value == 'block') {
                          _confirmAndRun(
                            title: user.isBlocked
                                ? 'Unblock user'
                                : 'Block user',
                            message: user.isBlocked
                                ? 'Allow ${user.name} to sign in again?'
                                : 'Restrict ${user.name} from signing in?',
                            action: () => _userAdminService.setBlocked(
                              uid: user.uid,
                              isBlocked: !user.isBlocked,
                            ),
                          );
                        } else if (value == 'delete') {
                          _confirmAndRun(
                            title: 'Delete user',
                            message:
                                'Delete ${user.name} from the app database? This cannot be undone.',
                            action: () =>
                                _userAdminService.deleteUser(user.uid),
                          );
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'admin',
                          child: Text(
                            user.isAdmin ? 'Remove admin' : 'Make admin',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'block',
                          child: Text(
                            user.isBlocked ? 'Unblock user' : 'Block / restrict',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Delete user',
                            style: TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
