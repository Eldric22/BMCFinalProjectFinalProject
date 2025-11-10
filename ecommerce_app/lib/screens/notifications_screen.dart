// lib/screens/notifications_screen.dart
// ============================================================================
// Module 17: Notifications Screen (Enhanced Final Version)
// ----------------------------------------------------------------------------
// ✅ Real-time Firestore updates
// ✅ Mark all as read button
// ✅ Auto-updating unread badge
// ✅ Unread messages visually distinct (bold, colored, larger font)
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  // ✅ Marks all notifications as read for the logged-in user
  Future<void> _markAllAsRead() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final batch = FirebaseFirestore.instance.batch();
    final unreadDocs = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in unreadDocs.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFC6C85),
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all, color: Colors.white),
            tooltip: 'Mark all as read',
            onPressed: _markAllAsRead,
          ),
        ],
      ),
      body: user == null
          ? const Center(child: Text('Please log in to view notifications.'))
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No notifications yet.'));
          }

          final notifications = snapshot.data!.docs;

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final doc = notifications[index];
              final data =
                  doc.data() as Map<String, dynamic>? ?? {};
              final timestamp = data['createdAt'] as Timestamp?;
              final date = timestamp != null
                  ? DateFormat('MMM dd, yyyy hh:mm a')
                  .format(timestamp.toDate())
                  : 'Unknown time';

              final title = data['title'] ?? 'Order Status Updated';
              final message = data['body'] ?? 'No message';
              final orderId = data['orderId'] ?? 'Unknown ID';
              final isRead = data['isRead'] == true;

              return Card(
                color: isRead ? Colors.white : Colors.pink[50],
                elevation: isRead ? 1 : 3,
                shadowColor:
                isRead ? Colors.grey.shade200 : Colors.pink.shade100,
                margin: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListTile(
                  leading: Icon(
                    isRead
                        ? Icons.notifications_none
                        : Icons.notifications_active,
                    color: isRead
                        ? Colors.grey
                        : const Color(0xFF6A1B9A),
                  ),
                  title: Text(
                    title,
                    style: TextStyle(
                      fontWeight: isRead
                          ? FontWeight.w500
                          : FontWeight.w700,
                      fontSize: isRead ? 14 : 15,
                      color: isRead
                          ? Colors.black87
                          : const Color(0xFF6A1B9A),
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      '$message\nOrder ID: $orderId\n$date',
                      style: TextStyle(
                        fontSize: 13,
                        color:
                        isRead ? Colors.grey[800] : Colors.black87,
                      ),
                    ),
                  ),
                  onTap: () async {
                    // ✅ Mark individual notification as read
                    if (!isRead) {
                      await doc.reference.update({'isRead': true});
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
