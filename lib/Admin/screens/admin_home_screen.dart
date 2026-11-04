import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'admin_stat_card.dart';
import 'admin_theme.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome, Admin',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Overview of users, resources, and feedback.',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 25),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, userSnapshot) {
                int totalUsers = 0;
                int adminCount = 0;
                int blockedCount = 0;

                if (userSnapshot.hasData) {
                  totalUsers = userSnapshot.data!.docs.length;
                  for (final doc in userSnapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    if (data['isAdmin'] == true) adminCount++;
                    if (data['isBlocked'] == true) blockedCount++;
                  }
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('resources')
                      .snapshots(),
                  builder: (context, resourceSnapshot) {
                    final resourceCount = resourceSnapshot.data?.docs.length ?? 0;

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('feedback')
                          .snapshots(),
                      builder: (context, feedbackSnapshot) {
                        final feedbackCount =
                            feedbackSnapshot.data?.docs.length ?? 0;

                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: AdminStatCard(
                                    title: 'Total Users',
                                    value: totalUsers.toString(),
                                    icon: Icons.people,
                                    color: AdminTheme.accent,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: AdminStatCard(
                                    title: 'Admins',
                                    value: adminCount.toString(),
                                    icon: Icons.admin_panel_settings,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: AdminStatCard(
                                    title: 'Resources',
                                    value: resourceCount.toString(),
                                    icon: Icons.folder_copy_outlined,
                                    color: Colors.lightBlueAccent,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: AdminStatCard(
                                    title: 'Feedback',
                                    value: feedbackCount.toString(),
                                    icon: Icons.star,
                                    color: AdminTheme.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            AdminStatCard(
                              title: 'Blocked Users',
                              value: blockedCount.toString(),
                              icon: Icons.block,
                              color: Colors.orangeAccent,
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 28),
            const Text(
              'Quick tips',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AdminTheme.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
              ),
              child: const Text(
                'Use Upload Resources to add files that appear on the user Resources screen. Manage Users lets you block, promote, or remove accounts.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
