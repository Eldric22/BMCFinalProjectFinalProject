
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String receiverId;
  final String receiverEmail;
  final bool isAdmin;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.receiverId,
    required this.receiverEmail,
    required this.isAdmin,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _messageController = TextEditingController();

  Future<void> _sendMessage() async {
    final currentUser = _auth.currentUser;
    final text = _messageController.text.trim();

    if (currentUser == null || text.isEmpty) return;
    _messageController.clear();

    final chatRef = _firestore.collection('chats').doc(widget.chatId);
    final chatDoc = await chatRef.get();

    // Create chat thread if not yet existing
    if (!chatDoc.exists) {
      await chatRef.set({
        'participants': [
          currentUser.uid,
          widget.receiverId,
        ],
        'lastMessage': text,
        'lastUpdated': FieldValue.serverTimestamp(),
        'userEmail': widget.receiverEmail,
        'adminEmail': 'admin@system.com',
      });
    }

    // Add new message
    await chatRef.collection('messages').add({
      'senderId': currentUser.uid,
      'senderEmail': currentUser.email,
      'receiverId': widget.receiverId,
      'message': text,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Update latest chat info
    await chatRef.update({
      'lastMessage': text,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      appBar: AppBar(
        title: Text(
          widget.isAdmin
              ? "Chat with ${widget.receiverEmail}"
              : "Support (Admin)",
        ),
        backgroundColor: const Color(0xFFFC6C85),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // =======================
          // MESSAGE LIST
          // =======================
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('No messages yet. Start the conversation! 💬'),
                  );
                }

                final messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data() as Map<String, dynamic>;
                    final isMe = data['senderId'] == currentUser?.uid;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMe
                              ? const Color(0xFFFC6C85).withOpacity(0.15)
                              : Colors.grey.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          data['message'] ?? '',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // =======================
          // MESSAGE INPUT
          // =======================
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            color: Colors.white,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: const Color(0xFFFFF7FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: const BorderSide(
                            color: Color(0xFFFC6C85),
                          ),
                        ),
                        contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    backgroundColor: const Color(0xFFFC6C85),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
