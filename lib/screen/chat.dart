import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../provider/auth_provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late Future<DatabaseReference> _databaseInit;
  bool _isLoading = false;
  final Map<String, String> _userNames = {};

  @override
  void initState() {
    super.initState();
    FirebaseDatabase.instance.databaseURL =
        'https://fireflutter-68996-default-rtdb.firebaseio.com';
    _databaseInit = _initializeDatabase();
    _loadUserNames();
    _markMessagesAsRead();
  }

  Future<DatabaseReference> _initializeDatabase() async {
    await Firebase.initializeApp();
    final database = FirebaseDatabase.instance;
    return database.ref('chats/global/messages');
  }

  Future<void> _loadUserNames() async {
    try {
      final usersSnapshot =
          await FirebaseFirestore.instance.collection('users').get();
      setState(() {
        for (var doc in usersSnapshot.docs) {
          _userNames[doc.id] = doc.data()['displayName'] ?? 'Guest';
        }
      });
    } catch (e) {
      print('Error loading user names: $e');
    }
  }

  Future<void> _markMessagesAsRead() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final snapshot = await FirebaseDatabase.instance
        .ref('chats/global/messages')
        .orderByChild('read')
        .equalTo(false)
        .get();

    if (snapshot.value != null) {
      final messages = Map<String, dynamic>.from(snapshot.value as Map);
      final updates = <String, dynamic>{};

      // Only mark messages sent by others as read
      messages.forEach((key, value) {
        if (value['senderId'] != auth.currentUserId) {
          updates['chats/global/messages/$key/read'] = true;
        }
      });

      if (updates.isNotEmpty) {
        await FirebaseDatabase.instance.ref().update(updates);
      }
    }
  }

  String _getUserName(String userId) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (userId == auth.currentUserId) {
      // If current user, display "You"
      return 'You';
    }

    // Get other user's displayName from Firestore
    return _userNames[userId] ?? 'Guest';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    if (!auth.isAuthenticated) {
      return const Scaffold(
        body: Center(child: Text('Silakan login terlebih dahulu')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Color(0xFFFF6B88),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, color: Color(0xFFFF6B88)),
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ayangggg'),
                Text(
                  'Online',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
                ),
              ],
            ),
          ],
        ),
      ),
      body: FutureBuilder<DatabaseReference>(
        future: _databaseInit,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final messagesRef = snapshot.data!;

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE4E8), Color(0xFFFFF0F2)],
              ),
            ),
            child: Column(
              children: [
                Expanded(
                  child: StreamBuilder<DatabaseEvent>(
                    stream: messagesRef.onValue,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(child: Text('Error: ${snapshot.error}'));
                      }

                      if (!snapshot.hasData ||
                          snapshot.data?.snapshot.value == null) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.chat_bubble_outline,
                                  size: 64, color: Colors.grey[400]),
                              SizedBox(height: 16),
                              Text('Belum ada pesan',
                                  style: TextStyle(color: Colors.grey[600])),
                            ],
                          ),
                        );
                      }

                      final data = snapshot.data!.snapshot.value
                          as Map<dynamic, dynamic>;
                      final List<Map<String, dynamic>> messages = [];

                      data.forEach((key, value) {
                        if (value is Map) {
                          messages.add(Map<String, dynamic>.from(
                              value)); // Removed unnecessary cast
                        }
                      });

                      messages.sort((a, b) => (a['timestamp'] as int)
                          .compareTo(b['timestamp'] as int));

                      return ListView.builder(
                        controller: _scrollController,
                        padding: EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isMe =
                              message['senderId'] == auth.currentUserId;

                          return _buildMessageBubble(message, isMe);
                        },
                      );
                    },
                  ),
                ),
                _buildMessageInput(auth.currentUserId!, messagesRef),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessageInput(String userId, DatabaseReference messagesRef) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: 'Ketik pesan...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
              ),
              maxLines: null,
            ),
          ),
          SizedBox(width: 8),
          CircleAvatar(
            radius: 24,
            backgroundColor: Color(0xFFFF6B88),
            child: IconButton(
              icon: _isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(Icons.send, color: Colors.white),
              onPressed:
                  _isLoading ? null : () => _sendMessage(userId, messagesRef),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage(
      String userId, DatabaseReference messagesRef) async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      await messagesRef.push().set({
        'text': text,
        'senderId': userId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'read': false,
        'recipientId': 'all', // You could specify recipient here if needed
      });

      _messageController.clear();

      // Scroll to bottom after message is sent
      if (_scrollController.hasClients) {
        await _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim pesan')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildMessageBubble(Map<String, dynamic> message, bool isMe) {
    return Column(
      crossAxisAlignment:
          isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          isMe ? 'You' : _getUserName(message['senderId']),
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 4),
        _MessageBubble(
          message: message['text'] as String,
          timestamp: message['timestamp'] as int,
          isMe: isMe,
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final String message;
  final int timestamp;
  final bool isMe;

  const _MessageBubble({
    required this.message,
    required this.timestamp,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 8,
          left: isMe ? 64 : 0,
          right: isMe ? 0 : 64,
        ),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? Color(0xFFFF6B88) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: TextStyle(
                color: isMe ? Colors.white : Colors.black87,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 4),
            Text(
              DateFormat('HH:mm').format(
                DateTime.fromMillisecondsSinceEpoch(timestamp),
              ),
              style: TextStyle(
                color: isMe ? Colors.white70 : Colors.black54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
