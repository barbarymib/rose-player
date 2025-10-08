import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/io.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/domain/entities/media_entities.dart';

/// Service for managing watch parties (collaborative viewing sessions)
class WatchPartyService {
  final AnalyticsManager _analyticsManager;
  WebSocketChannel? _webSocketChannel;
  Timer? _heartbeatTimer;
  
  // Party state
  String? _currentPartyId;
  String? _currentUserId;
  bool _isHost = false;
  
  // Event streams
  final _partyStateController = StreamController<WatchPartyState>.broadcast();
  final _chatController = StreamController<ChatMessage>.broadcast();
  final _syncController = StreamController<SyncEvent>.broadcast();
  final _participantController = StreamController<ParticipantEvent>.broadcast();
  
  // Current state
  WatchPartyState? _currentState;
  final Map<String, WatchPartyParticipant> _participants = {};
  final List<ChatMessage> _chatHistory = [];
  
  WatchPartyService({required AnalyticsManager analyticsManager})
      : _analyticsManager = analyticsManager;

  // Getters
  Stream<WatchPartyState> get partyStateStream => _partyStateController.stream;
  Stream<ChatMessage> get chatStream => _chatController.stream;
  Stream<SyncEvent> get syncStream => _syncController.stream;
  Stream<ParticipantEvent> get participantStream => _participantController.stream;
  
  String? get currentPartyId => _currentPartyId;
  bool get isConnected => _webSocketChannel != null;
  bool get isHost => _isHost;
  WatchPartyState? get currentState => _currentState;
  Map<String, WatchPartyParticipant> get participants => Map.unmodifiable(_participants);
  List<ChatMessage> get chatHistory => List.unmodifiable(_chatHistory);

  /// Create a new watch party
  Future<String> createWatchParty({
    required String userId,
    required String contentId,
    required String contentTitle,
    required String contentType,
    String? partyName,
    int maxParticipants = 10,
    bool isPrivate = false,
    String? password,
  }) async {
    try {
      final partyId = _generatePartyId();
      
      // Connect to WebSocket server
      await _connectToWebSocket(partyId, userId);
      
      // Send create party message
      final createMessage = {
        'type': 'create_party',
        'partyId': partyId,
        'userId': userId,
        'contentId': contentId,
        'contentTitle': contentTitle,
        'contentType': contentType,
        'partyName': partyName ?? 'Watch Party - $contentTitle',
        'maxParticipants': maxParticipants,
        'isPrivate': isPrivate,
        'password': password,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      _webSocketChannel?.sink.add(jsonEncode(createMessage));
      
      // Set local state
      _currentPartyId = partyId;
      _currentUserId = userId;
      _isHost = true;
      
      // Track analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyCreated,
        properties: {
          'partyId': partyId,
          'contentId': contentId,
          'contentTitle': contentTitle,
          'contentType': contentType,
          'maxParticipants': maxParticipants,
          'isPrivate': isPrivate,
        },
      );
      
      return partyId;
    } catch (e) {
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyError,
        properties: {
          'errorType': 'create_failed',
          'error': e.toString(),
        },
      );
      rethrow;
    }
  }

  /// Join an existing watch party
  Future<void> joinWatchParty({
    required String partyId,
    required String userId,
    required String userName,
    String? password,
  }) async {
    try {
      // Connect to WebSocket server
      await _connectToWebSocket(partyId, userId);
      
      // Send join party message
      final joinMessage = {
        'type': 'join_party',
        'partyId': partyId,
        'userId': userId,
        'userName': userName,
        'password': password,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      _webSocketChannel?.sink.add(jsonEncode(joinMessage));
      
      // Set local state
      _currentPartyId = partyId;
      _currentUserId = userId;
      _isHost = false;
      
      // Track analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyJoined,
        properties: {
          'partyId': partyId,
          'userId': userId,
        },
      );
    } catch (e) {
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyError,
        properties: {
          'errorType': 'join_failed',
          'error': e.toString(),
        },
      );
      rethrow;
    }
  }

  /// Leave the current watch party
  Future<void> leaveWatchParty() async {
    if (_currentPartyId == null || _currentUserId == null) return;
    
    try {
      final leaveMessage = {
        'type': 'leave_party',
        'partyId': _currentPartyId,
        'userId': _currentUserId,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      _webSocketChannel?.sink.add(jsonEncode(leaveMessage));
      
      // Track analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyLeft,
        properties: {
          'partyId': _currentPartyId,
          'userId': _currentUserId,
        },
      );
      
      await _disconnectFromWebSocket();
    } catch (e) {
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyError,
        properties: {
          'errorType': 'leave_failed',
          'error': e.toString(),
        },
      );
      rethrow;
    }
  }

  /// Send playback sync event
  Future<void> sendSyncEvent({
    required SyncEventType eventType,
    required int position,
    int? duration,
    double? playbackRate,
  }) async {
    if (_currentPartyId == null || _currentUserId == null) return;
    
    try {
      final syncMessage = {
        'type': 'sync_event',
        'partyId': _currentPartyId,
        'userId': _currentUserId,
        'eventType': eventType.toString().split('.').last,
        'position': position,
        'duration': duration,
        'playbackRate': playbackRate,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      _webSocketChannel?.sink.add(jsonEncode(syncMessage));
      
      // Track analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartySync,
        properties: {
          'partyId': _currentPartyId,
          'eventType': eventType.toString(),
          'position': position,
        },
      );
    } catch (e) {
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyError,
        properties: {
          'errorType': 'sync_failed',
          'error': e.toString(),
        },
      );
      rethrow;
    }
  }

  /// Send chat message
  Future<void> sendChatMessage({
    required String message,
    String? replyToMessageId,
  }) async {
    if (_currentPartyId == null || _currentUserId == null) return;
    
    try {
      final chatMessage = {
        'type': 'chat_message',
        'partyId': _currentPartyId,
        'userId': _currentUserId,
        'message': message,
        'replyToMessageId': replyToMessageId,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      _webSocketChannel?.sink.add(jsonEncode(chatMessage));
      
      // Track analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyChat,
        properties: {
          'partyId': _currentPartyId,
          'messageLength': message.length,
          'hasReply': replyToMessageId != null,
        },
      );
    } catch (e) {
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyError,
        properties: {
          'errorType': 'chat_failed',
          'error': e.toString(),
        },
      );
      rethrow;
    }
  }

  /// Update party settings (host only)
  Future<void> updatePartySettings({
    String? partyName,
    int? maxParticipants,
    bool? isPrivate,
    String? password,
    bool? allowChat,
    bool? allowSync,
  }) async {
    if (!_isHost || _currentPartyId == null || _currentUserId == null) {
      throw Exception('Only party host can update settings');
    }
    
    try {
      final settingsMessage = {
        'type': 'update_party_settings',
        'partyId': _currentPartyId,
        'userId': _currentUserId,
        'partyName': partyName,
        'maxParticipants': maxParticipants,
        'isPrivate': isPrivate,
        'password': password,
        'allowChat': allowChat,
        'allowSync': allowSync,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      _webSocketChannel?.sink.add(jsonEncode(settingsMessage));
      
      // Track analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartySettingsUpdated,
        properties: {
          'partyId': _currentPartyId,
          'settingsChanged': {
            if (partyName != null) 'partyName': true,
            if (maxParticipants != null) 'maxParticipants': true,
            if (isPrivate != null) 'isPrivate': true,
            if (allowChat != null) 'allowChat': true,
            if (allowSync != null) 'allowSync': true,
          },
        },
      );
    } catch (e) {
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyError,
        properties: {
          'errorType': 'settings_update_failed',
          'error': e.toString(),
        },
      );
      rethrow;
    }
  }

  /// Remove participant (host only)
  Future<void> removeParticipant({
    required String participantUserId,
  }) async {
    if (!_isHost || _currentPartyId == null || _currentUserId == null) {
      throw Exception('Only party host can remove participants');
    }
    
    try {
      final removeMessage = {
        'type': 'remove_participant',
        'partyId': _currentPartyId,
        'userId': _currentUserId,
        'targetUserId': participantUserId,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      _webSocketChannel?.sink.add(jsonEncode(removeMessage));
      
      // Track analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyParticipantRemoved,
        properties: {
          'partyId': _currentPartyId,
          'removedUserId': participantUserId,
        },
      );
    } catch (e) {
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyError,
        properties: {
          'errorType': 'remove_participant_failed',
          'error': e.toString(),
        },
      );
      rethrow;
    }
  }

  // Private methods
  Future<void> _connectToWebSocket(String partyId, String userId) async {
    try {
      // In a real implementation, this would connect to your WebSocket server
      // For now, we'll simulate the connection
      _webSocketChannel = IOWebSocketChannel.connect(
        'wss://api.roseplayer.app/watch-party/$partyId',
        headers: {
          'Authorization': 'Bearer ${await _getAuthToken()}',
          'User-Agent': 'RosePlayer/1.0',
        },
      );
      
      // Listen for messages
      _webSocketChannel!.stream.listen(
        _handleWebSocketMessage,
        onError: _handleWebSocketError,
        onDone: _handleWebSocketDone,
      );
      
      // Start heartbeat
      _startHeartbeat();
      
    } catch (e) {
      throw Exception('Failed to connect to watch party server: $e');
    }
  }

  Future<void> _disconnectFromWebSocket() async {
    _heartbeatTimer?.cancel();
    _webSocketChannel?.sink.close();
    _webSocketChannel = null;
    _currentPartyId = null;
    _currentUserId = null;
    _isHost = false;
    _participants.clear();
    _chatHistory.clear();
  }

  void _handleWebSocketMessage(dynamic message) {
    try {
      final data = jsonDecode(message);
      final type = data['type'] as String;
      
      switch (type) {
        case 'party_state':
          _handlePartyStateUpdate(WatchPartyState.fromJson(data));
          break;
        case 'participant_joined':
          _handleParticipantJoined(ParticipantEvent.fromJson(data));
          break;
        case 'participant_left':
          _handleParticipantLeft(ParticipantEvent.fromJson(data));
          break;
        case 'sync_event':
          _handleSyncEvent(SyncEvent.fromJson(data));
          break;
        case 'chat_message':
          _handleChatMessage(ChatMessage.fromJson(data));
          break;
        case 'party_settings_updated':
          _handlePartySettingsUpdate(data);
          break;
        case 'error':
          _handleError(data);
          break;
      }
    } catch (e) {
      print('Error handling WebSocket message: $e');
    }
  }

  void _handleWebSocketError(dynamic error) {
    print('WebSocket error: $error');
    _analyticsManager.trackEvent(
      AnalyticsEventType.watchPartyError,
      properties: {
        'errorType': 'websocket_error',
        'error': error.toString(),
      },
    );
  }

  void _handleWebSocketDone() {
    print('WebSocket connection closed');
    _disconnectFromWebSocket();
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_webSocketChannel != null) {
        final heartbeatMessage = {
          'type': 'heartbeat',
          'timestamp': DateTime.now().toIso8601String(),
        };
        _webSocketChannel?.sink.add(jsonEncode(heartbeatMessage));
      }
    });
  }

  // Event handlers
  void _handlePartyStateUpdate(WatchPartyState state) {
    _currentState = state;
    _partyStateController.add(state);
  }

  void _handleParticipantJoined(ParticipantEvent event) {
    _participants[event.participant.userId] = event.participant;
    _participantController.add(event);
  }

  void _handleParticipantLeft(ParticipantEvent event) {
    _participants.remove(event.participant.userId);
    _participantController.add(event);
  }

  void _handleSyncEvent(SyncEvent event) {
    _syncController.add(event);
  }

  void _handleChatMessage(ChatMessage message) {
    _chatHistory.add(message);
    _chatController.add(message);
  }

  void _handlePartySettingsUpdate(Map<String, dynamic> data) {
    // Handle settings update
    print('Party settings updated: $data');
  }

  void _handleError(Map<String, dynamic> errorData) {
    final errorMessage = errorData['message'] ?? 'Unknown error';
    print('Watch party error: $errorMessage');
    
    _analyticsManager.trackEvent(
      AnalyticsEventType.watchPartyError,
      properties: {
        'errorType': errorData['errorType'] ?? 'unknown',
        'error': errorMessage,
      },
    );
  }

  // Helper methods
  String _generatePartyId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }

  Future<String> _getAuthToken() async {
    // In a real implementation, this would get the actual auth token
    return 'dummy_auth_token';
  }

  void dispose() {
    _partyStateController.close();
    _chatController.close();
    _syncController.close();
    _participantController.close();
    _heartbeatTimer?.cancel();
    _webSocketChannel?.sink.close();
  }
}

// Data models
class WatchPartyState {
  final String partyId;
  final String partyName;
  final String contentId;
  final String contentTitle;
  final String contentType;
  final int maxParticipants;
  final bool isPrivate;
  final bool allowChat;
  final bool allowSync;
  final DateTime createdAt;
  final String hostUserId;

  WatchPartyState({
    required this.partyId,
    required this.partyName,
    required this.contentId,
    required this.contentTitle,
    required this.contentType,
    required this.maxParticipants,
    required this.isPrivate,
    required this.allowChat,
    required this.allowSync,
    required this.createdAt,
    required this.hostUserId,
  });

  factory WatchPartyState.fromJson(Map<String, dynamic> json) {
    return WatchPartyState(
      partyId: json['partyId'],
      partyName: json['partyName'],
      contentId: json['contentId'],
      contentTitle: json['contentTitle'],
      contentType: json['contentType'],
      maxParticipants: json['maxParticipants'],
      isPrivate: json['isPrivate'],
      allowChat: json['allowChat'],
      allowSync: json['allowSync'],
      createdAt: DateTime.parse(json['createdAt']),
      hostUserId: json['hostUserId'],
    );
  }
}

class WatchPartyParticipant {
  final String userId;
  final String userName;
  final bool isHost;
  final DateTime joinedAt;
  final bool isOnline;
  final int? currentPosition;
  final DateTime? lastSyncAt;

  WatchPartyParticipant({
    required this.userId,
    required this.userName,
    required this.isHost,
    required this.joinedAt,
    required this.isOnline,
    this.currentPosition,
    this.lastSyncAt,
  });
}

class ChatMessage {
  final String messageId;
  final String userId;
  final String userName;
  final String message;
  final DateTime timestamp;
  final String? replyToMessageId;

  ChatMessage({
    required this.messageId,
    required this.userId,
    required this.userName,
    required this.message,
    required this.timestamp,
    this.replyToMessageId,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      messageId: json['messageId'],
      userId: json['userId'],
      userName: json['userName'],
      message: json['message'],
      timestamp: DateTime.parse(json['timestamp']),
      replyToMessageId: json['replyToMessageId'],
    );
  }
}

class SyncEvent {
  final String userId;
  final SyncEventType eventType;
  final int position;
  final int? duration;
  final double? playbackRate;
  final DateTime timestamp;

  SyncEvent({
    required this.userId,
    required this.eventType,
    required this.position,
    this.duration,
    this.playbackRate,
    required this.timestamp,
  });

  factory SyncEvent.fromJson(Map<String, dynamic> json) {
    return SyncEvent(
      userId: json['userId'],
      eventType: SyncEventType.values.firstWhere(
        (type) => type.toString().split('.').last == json['eventType'],
      ),
      position: json['position'],
      duration: json['duration'],
      playbackRate: json['playbackRate']?.toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class ParticipantEvent {
  final String eventType; // 'joined' or 'left'
  final WatchPartyParticipant participant;
  final DateTime timestamp;

  ParticipantEvent({
    required this.eventType,
    required this.participant,
    required this.timestamp,
  });

  factory ParticipantEvent.fromJson(Map<String, dynamic> json) {
    return ParticipantEvent(
      eventType: json['eventType'],
      participant: WatchPartyParticipant(
        userId: json['participant']['userId'],
        userName: json['participant']['userName'],
        isHost: json['participant']['isHost'],
        joinedAt: DateTime.parse(json['participant']['joinedAt']),
        isOnline: json['participant']['isOnline'],
        currentPosition: json['participant']['currentPosition'],
        lastSyncAt: json['participant']['lastSyncAt'] != null 
            ? DateTime.parse(json['participant']['lastSyncAt']) 
            : null,
      ),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

enum SyncEventType {
  play,
  pause,
  seek,
  rateChange,
  buffer,
  ready,
}