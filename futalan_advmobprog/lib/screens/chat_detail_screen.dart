import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final Map<String, dynamic> otherUser;

  const ChatDetailScreen({super.key, required this.otherUser});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _messageFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  bool _isSending = false;
  bool _isMarkingSeen = false;

  @override
  void dispose() {
    _messageController.dispose();
    _messageFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String receiverId) async {
    final text = _messageController.text.trim();

    if (text.isEmpty || _isSending) return;

    _messageController.clear();

    setState(() {
      _isSending = true;
    });

    try {
      await _chatService.sendMessage(receiverId: receiverId, message: text);

      if (_scrollController.hasClients) {
        await _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }

      _messageFocusNode.requestFocus();
    } catch (error) {
      _messageController.text = text;

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Future<void> _markMessagesAsSeen(String otherUserId) async {
    if (_isMarkingSeen) return;

    _isMarkingSeen = true;

    try {
      await _chatService.markMessagesAsSeen(otherUserId: otherUserId);
    } finally {
      _isMarkingSeen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final receiverId = widget.otherUser['uid']?.toString() ?? '';
    final receiverName = _displayName(widget.otherUser);
    final theme = Theme.of(context);

    if (currentUser == null || receiverId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat')),
        body: const Center(child: Text('Unable to open this conversation.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                _initials(widget.otherUser),
                style: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    receiverName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text(
                    widget.otherUser['email']?.toString() ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.getMessages(
                currentUserId: currentUser.uid,
                otherUserId: receiverId,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load messages.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator.adaptive(),
                  );
                }

                final documents = snapshot.data!.docs;

                final hasUnseenMessages = documents.any((document) {
                  final data = document.data();

                  return data['senderId'] != currentUser.uid &&
                      data['seen'] != true;
                });

                if (hasUnseenMessages) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _markMessagesAsSeen(receiverId);
                    }
                  });
                }

                if (documents.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.forum_outlined,
                          size: 52,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text('Start a conversation with $receiverName'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                  itemCount: documents.length,
                  itemBuilder: (context, index) {
                    final document = documents[index];
                    final data = document.data();
                    final isMine =
                        data['senderId']?.toString() == currentUser.uid;
                    final pending = document.metadata.hasPendingWrites;
                    final seen = data['seen'] == true;

                    return _AnimatedMessageBubble(
                      key: ValueKey(document.id),
                      fromRight: isMine,
                      child: _MessageBubble(
                        message: data['message']?.toString() ?? '',
                        timestamp: data['timestamp'],
                        isMine: isMine,
                        pending: pending,
                        seen: seen,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      focusNode: _messageFocusNode,
                      minLines: 1,
                      maxLines: 4,
                      enabled: !_isSending,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) {
                        if (!_isSending) {
                          _sendMessage(receiverId);
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: 'Send',
                    onPressed: _isSending
                        ? null
                        : () => _sendMessage(receiverId),
                    icon: _isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _displayName(Map<String, dynamic> user) {
    final firstName = user['firstName']?.toString().trim() ?? '';
    final lastName = user['lastName']?.toString().trim() ?? '';
    final fullName = '$firstName $lastName'.trim();

    if (fullName.isNotEmpty) return fullName;

    final username = user['username']?.toString().trim() ?? '';

    if (username.isNotEmpty) return username;

    return user['email']?.toString().trim() ?? 'Unknown User';
  }

  String _initials(Map<String, dynamic> user) {
    final words = _displayName(
      user,
    ).split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();

    if (words.isEmpty) return '?';

    if (words.length == 1) {
      return words.first[0].toUpperCase();
    }

    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }
}

class _AnimatedMessageBubble extends StatefulWidget {
  final Widget child;
  final bool fromRight;

  const _AnimatedMessageBubble({
    super.key,
    required this.child,
    required this.fromRight,
  });

  @override
  State<_AnimatedMessageBubble> createState() => _AnimatedMessageBubbleState();
}

class _AnimatedMessageBubbleState extends State<_AnimatedMessageBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );

    final curvedAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _opacity = curvedAnimation;
    _slide = Tween<Offset>(
      begin: Offset(widget.fromRight ? 0.10 : -0.10, 0.08),
      end: Offset.zero,
    ).animate(curvedAnimation);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final String message;
  final Object? timestamp;
  final bool isMine;
  final bool pending;
  final bool seen;

  const _MessageBubble({
    required this.message,
    required this.timestamp,
    required this.isMine,
    required this.pending,
    required this.seen,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final backgroundColor = isMine
        ? colorScheme.primary
        : colorScheme.surfaceContainerHighest;
    final foregroundColor = isMine
        ? colorScheme.onPrimary
        : colorScheme.onSurfaceVariant;

    String status = '';

    if (isMine) {
      if (pending) {
        status = 'Sending...';
      } else if (seen) {
        status = '✓✓ Seen';
      } else {
        status = '✓ Delivered';
      }
    }

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 7),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMine ? 18 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                message,
                style: TextStyle(color: foregroundColor, fontSize: 15),
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  _formattedTime(context),
                  style: TextStyle(
                    color: foregroundColor.withValues(alpha: 0.72),
                    fontSize: 10,
                  ),
                ),
                if (isMine)
                  Text(
                    status,
                    style: TextStyle(
                      color: foregroundColor.withValues(alpha: 0.82),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formattedTime(BuildContext context) {
    if (timestamp is! Timestamp) return '';

    final dateTime = (timestamp as Timestamp).toDate();

    return MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(dateTime));
  }
}
