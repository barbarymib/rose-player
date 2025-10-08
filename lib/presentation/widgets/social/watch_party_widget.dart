import 'package:flutter/material.dart';
import 'package:rose_player/core/social/watch_party_service.dart';
import 'package:rose_player/core/social/social_sharing_service.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/domain/entities/media_entities.dart';

/// Widget for watch party interface with chat and participant management
class WatchPartyWidget extends StatefulWidget {
  final WatchPartyService watchPartyService;
  final SocialSharingService sharingService;
  final AnalyticsManager analyticsManager;
  final String contentId;
  final String contentTitle;
  final String contentType;
  final VoidCallback? onPartyEnded;
  final bool showChat;
  final bool showParticipants;
  final bool isCompact;

  const WatchPartyWidget({
    Key? key,
    required this.watchPartyService,
    required this.sharingService,
    required this.analyticsManager,
    required this.contentId,
    required this.contentTitle,
    required this.contentType,
    this.onPartyEnded,
    this.showChat = true,
    this.showParticipants = true,
    this.isCompact = false,
  }) : super(key: key);

  @override
  State<WatchPartyWidget> createState() => _WatchPartyWidgetState();
}

class _WatchPartyWidgetState extends State<WatchPartyWidget> {
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  bool _isChatExpanded = true;
  bool _isParticipantsExpanded = true;
  String? _selectedParticipantId;

  @override
  void initState() {
    super.initState();
    
    // Scroll to bottom when new messages arrive
    widget.watchPartyService.chatStream.listen((_) {
      if (mounted) {
        _scrollToBottom();
      }
    });
  }

  @override
  void dispose() {
    _chatController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_chatScrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _sendChatMessage() async {
    final message = _chatController.text.trim();
    if (message.isEmpty) return;

    try {
      await widget.watchPartyService.sendChatMessage(message: message);
      _chatController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _leaveParty() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Watch Party'),
        content: const Text('Are you sure you want to leave this watch party?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await widget.watchPartyService.leaveWatchParty();
        widget.onPartyEnded?.call();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to leave party: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  void _showParticipantMenu(WatchPartyParticipant participant) {
    if (!widget.watchPartyService.isHost) return;
    if (participant.userId == widget.watchPartyService.currentState?.hostUserId) return;

    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.person_remove),
            title: const Text('Remove Participant'),
            textColor: Theme.of(context).colorScheme.error,
            onTap: () async {
              Navigator.pop(context);
              await _removeParticipant(participant.userId);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _removeParticipant(String userId) async {
    try {
      await widget.watchPartyService.removeParticipant(participantUserId: userId);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove participant: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _inviteFriends() async {
    final partyId = widget.watchPartyService.currentPartyId;
    if (partyId == null) return;

    try {
      await widget.sharingService.shareWatchParty(
        partyId: partyId,
        partyName: widget.watchPartyService.currentState?.partyName ?? 'Watch Party',
        contentTitle: widget.contentTitle,
        maxParticipants: widget.watchPartyService.currentState?.maxParticipants ?? 10,
        context: context,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to share invitation: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.isCompact) {
      return _buildCompactView(theme);
    }

    return StreamBuilder<WatchPartyState>(
      stream: widget.watchPartyService.partyStateStream,
      builder: (context, stateSnapshot) {
        final partyState = stateSnapshot.data;
        
        return Card(
          elevation: 4,
          margin: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withOpacity(0.1),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.group,
                      color: theme.primaryColor,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            partyState?.partyName ?? 'Watch Party',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (partyState != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              '${widget.watchPartyService.participants.length} participants',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.share),
                          onPressed: _inviteFriends,
                          tooltip: 'Invite Friends',
                        ),
                        IconButton(
                          icon: const Icon(Icons.exit_to_app),
                          onPressed: _leaveParty,
                          tooltip: 'Leave Party',
                          color: theme.colorScheme.error,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              if (widget.showChat) ...[
                // Chat Section
                ExpansionTile(
                  title: const Text('Chat'),
                  leading: const Icon(Icons.chat_bubble_outline),
                  initiallyExpanded: _isChatExpanded,
                  onExpansionChanged: (expanded) {
                    setState(() {
                      _isChatExpanded = expanded;
                    });
                  },
                  children: [
                    Container(
                      height: 200,
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          // Chat messages
                          Expanded(
                            child: StreamBuilder<List<ChatMessage>>(
                              stream: widget.watchPartyService.chatStream
                                  .scan<List<ChatMessage>>(
                                    (acc, message, _) => [...acc, message],
                                    <ChatMessage>[],
                                  ),
                              initialData: const [],
                              builder: (context, snapshot) {
                                final messages = snapshot.data ?? [];
                                
                                if (messages.isEmpty) {
                                  return Center(
                                    child: Text(
                                      'No messages yet. Start the conversation!',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: Colors.grey,
                                      ),
                                    ),
                                  );
                                }
                                
                                return ListView.builder(
                                  controller: _chatScrollController,
                                  padding: const EdgeInsets.all(8),
                                  itemCount: messages.length,
                                  itemBuilder: (context, index) {
                                    final message = messages[index];
                                    return _ChatMessageWidget(
                                      message: message,
                                      isCurrentUser: message.userId == widget.watchPartyService.currentState?.hostUserId,
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          
                          // Chat input
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              border: Border(top: BorderSide(color: Colors.grey.shade300)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _chatController,
                                    decoration: const InputDecoration(
                                      hintText: 'Type a message...',
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                                    ),
                                    onSubmitted: (_) => _sendChatMessage(),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.send),
                                  onPressed: _sendChatMessage,
                                  color: theme.primaryColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              
              if (widget.showParticipants) ...[
                // Participants Section
                ExpansionTile(
                  title: const Text('Participants'),
                  leading: const Icon(Icons.people_outline),
                  initiallyExpanded: _isParticipantsExpanded,
                  onExpansionChanged: (expanded) {
                    setState(() {
                      _isParticipantsExpanded = expanded;
                    });
                  },
                  children: [
                    Container(
                      height: 150,
                      margin: const EdgeInsets.all(16),
                      child: StreamBuilder<Map<String, WatchPartyParticipant>>(
                        stream: widget.watchPartyService.participantStream
                            .scan<Map<String, WatchPartyParticipant>>(
                              (acc, event, _) {
                                if (event.eventType == 'joined') {
                                  acc[event.participant.userId] = event.participant;
                                } else if (event.eventType == 'left') {
                                  acc.remove(event.participant.userId);
                                }
                                return acc;
                              },
                              <String, WatchPartyParticipant>{},
                            ),
                        initialData: widget.watchPartyService.participants,
                        builder: (context, snapshot) {
                          final participants = snapshot.data ?? {};
                          
                          if (participants.isEmpty) {
                            return Center(
                              child: Text(
                                'No participants',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          }
                          
                          return ListView.builder(
                            itemCount: participants.length,
                            itemBuilder: (context, index) {
                              final participant = participants.values.elementAt(index);
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: participant.isHost 
                                      ? theme.primaryColor 
                                      : Colors.grey,
                                  child: Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                title: Text(participant.userName),
                                subtitle: Text(
                                  participant.isHost ? 'Host' : 'Participant',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey,
                                  ),
                                ),
                                trailing: participant.isOnline
                                    ? Icon(
                                        Icons.circle,
                                        color: Colors.green,
                                        size: 12,
                                      )
                                    : Icon(
                                        Icons.circle,
                                        color: Colors.grey,
                                        size: 12,
                                      ),
                                onLongPress: widget.watchPartyService.isHost && !participant.isHost
                                    ? () => _showParticipantMenu(participant)
                                    : null,
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCompactView(ThemeData theme) {
    return StreamBuilder<WatchPartyState>(
      stream: widget.watchPartyService.partyStateStream,
      builder: (context, stateSnapshot) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: theme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.group,
                color: theme.primaryColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                '${widget.watchPartyService.participants.length}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 16),
              IconButton(
                icon: const Icon(Icons.chat_bubble_outline, size: 20),
                onPressed: () {
                  // Show compact chat dialog
                  showDialog(
                    context: context,
                    builder: (context) => _CompactChatDialog(
                      watchPartyService: widget.watchPartyService,
                    ),
                  );
                },
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
              ),
              IconButton(
                icon: const Icon(Icons.exit_to_app, size: 20),
                onPressed: _leaveParty,
                color: theme.colorScheme.error,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ChatMessageWidget extends StatelessWidget {
  final ChatMessage message;
  final bool isCurrentUser;

  const _ChatMessageWidget({
    required this.message,
    required this.isCurrentUser,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Align(
      alignment: isCurrentUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isCurrentUser 
              ? theme.primaryColor.withOpacity(0.8)
              : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isCurrentUser) ...[
              Text(
                message.userName,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
            ],
            Text(
              message.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isCurrentUser ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _formatTime(message.timestamp),
              style: theme.textTheme.bodySmall?.copyWith(
                color: isCurrentUser 
                    ? Colors.white.withOpacity(0.7) 
                    : Colors.grey.shade600,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

class _CompactChatDialog extends StatefulWidget {
  final WatchPartyService watchPartyService;

  const _CompactChatDialog({
    required this.watchPartyService,
  });

  @override
  State<_CompactChatDialog> createState() => _CompactChatDialogState();
}

class _CompactChatDialogState extends State<_CompactChatDialog> {
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();

  @override
  void dispose() {
    _chatController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  Future<void> _sendChatMessage() async {
    final message = _chatController.text.trim();
    if (message.isEmpty) return;

    try {
      await widget.watchPartyService.sendChatMessage(message: message);
      _chatController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      child: Container(
        height: 400,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  color: theme.primaryColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Watch Party Chat',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Chat messages
            Expanded(
              child: StreamBuilder<List<ChatMessage>>(
                stream: widget.watchPartyService.chatStream
                    .scan<List<ChatMessage>>(
                      (acc, message, _) => [...acc, message],
                      <ChatMessage>[],
                    ),
                initialData: const [],
                builder: (context, snapshot) {
                  final messages = snapshot.data ?? [];
                  
                  if (messages.isEmpty) {
                    return Center(
                      child: Text(
                        'No messages yet',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }
                  
                  return ListView.builder(
                    controller: _chatScrollController,
                    padding: const EdgeInsets.all(8),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return _ChatMessageWidget(
                        message: message,
                        isCurrentUser: false, // Simplified for compact view
                      );
                    },
                  );
                },
              ),
            ),
            
            // Chat input
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatController,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onSubmitted: (_) => _sendChatMessage(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _sendChatMessage,
                    color: theme.primaryColor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}