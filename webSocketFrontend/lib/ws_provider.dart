// ws_provider_clean.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

enum ConnectionState { connected, disconnected, connecting, reconnecting, error }

// ignore: constant_identifier_names
enum MessageType { welcome, message, user_joined, user_left, private_message, heartbeat, error }

class ChatMessage {
  final MessageType type;
  final String content;
  final Map<String, dynamic> metadata;
  final DateTime timestamp;

  ChatMessage({required this.type, required this.content, required this.metadata, DateTime? timestamp}) : timestamp = timestamp ?? DateTime.now();

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String? ?? 'message';
    final type = MessageType.values.firstWhere((e) => e.toString() == 'MessageType.$typeStr', orElse: () => MessageType.message);
    final metadata = (json['metadata'] as Map<String, dynamic>?) ?? {};
    return ChatMessage(type: type, content: json['content'] as String? ?? '', metadata: metadata);
  }

  Map<String, dynamic> toJson() => {'type': type.toString().replaceFirst('MessageType.', ''), 'content': content, 'metadata': metadata};
}

// --- Providers ---
final messagesProvider = StateProvider<List<ChatMessage>>((ref) => []);
final mySessionIdProvider = StateProvider<String?>((ref) => null);
final wsUrlProvider = Provider<Uri>((ref) {
  const bool isProd = bool.fromEnvironment('dart.vm.product');
  return isProd ? Uri.parse('wss://your-production-server.com/websocket') : Uri.parse('ws://10.0.2.2:8080/websocket');
});
final connectionStateProvider = StateNotifierProvider<WebSocketNotifier, ConnectionState>((ref) => WebSocketNotifier(ref));
final messageSenderProvider = Provider<MessageSender>((ref) {
  final notifier = ref.watch(connectionStateProvider.notifier);
  return MessageSender(notifier);
});

// --- WebSocket Notifier ---
class WebSocketNotifier extends StateNotifier<ConnectionState> {
  final Ref ref;
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  int _attempts = 0;

  static const _maxAttempts = 5;

  WebSocketNotifier(this.ref) : super(ConnectionState.disconnected) {
    connect();
  }

  void connect() {
    final uri = ref.read(wsUrlProvider);
    if (state == ConnectionState.connecting || state == ConnectionState.connected) return;

    state = ConnectionState.connecting;
    _channel = WebSocketChannel.connect(uri);

    _subscription = _channel!.stream.listen(_onMessage, onError: (_) => _scheduleReconnect(), onDone: () => _scheduleReconnect(), cancelOnError: true);

    _channel!.sink.done.then((_) => _scheduleReconnect());
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
    _channel = null;
    state = ConnectionState.disconnected;
  }

  void _scheduleReconnect() {
    if (_attempts >= _maxAttempts) {
      state = ConnectionState.error;
      return;
    }
    _attempts++;
    state = ConnectionState.reconnecting;
    _reconnectTimer = Timer(Duration(seconds: 2 << _attempts), connect);
  }

  void _onMessage(dynamic data) {
    ChatMessage message;

    try {
      if (data is String) {
        try {
          final jsonMap = jsonDecode(data) as Map<String, dynamic>;
          message = ChatMessage.fromJson(jsonMap);
        } catch (_) {
          message = ChatMessage(type: MessageType.message, content: data, metadata: {});
        }
      } else {
        message = ChatMessage(type: MessageType.message, content: data.toString(), metadata: {});
      }

      if (message.type == MessageType.welcome) {
        final sessionId = message.metadata['sessionId'] as String?;
        if (sessionId != null) ref.read(mySessionIdProvider.notifier).state = sessionId;
      }

      if (message.type != MessageType.heartbeat) {
        ref.read(messagesProvider.notifier).update((state) => [...state, message]);
      }

      state = ConnectionState.connected;
      _attempts = 0;
    } catch (e) {
      final errorMessage = ChatMessage(type: MessageType.error, content: 'Invalid message format: $e', metadata: {});
      ref.read(messagesProvider.notifier).update((state) => [...state, errorMessage]);
    }
  }

  void send(dynamic data) {
    if (_channel?.sink != null) _channel!.sink.add(data);
  }
}

// --- Message Sender ---
class MessageSender {
  final WebSocketNotifier _notifier;
  MessageSender(this._notifier);

  void sendText(String text) => _notifier.send(text);

  void sendJson(Map<String, dynamic> json) => _notifier.send(jsonEncode(json));
}
