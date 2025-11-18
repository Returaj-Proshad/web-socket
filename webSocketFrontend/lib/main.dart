// main_clean.dart
import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket/ws_provider.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'WebSocket Chat', theme: ThemeData(primarySwatch: Colors.blue), home: const HomePage());
  }
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final sender = ref.read(messageSenderProvider);
    sender.sendText(text);
    _controller.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(messagesProvider);
    final connectionState = ref.watch(connectionStateProvider);
    final mySessionId = ref.watch(mySessionIdProvider);

    _scrollToBottom();

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(title: const Text('WebSocket Chat'), bottom: PreferredSize(preferredSize: const Size.fromHeight(30), child: _buildConnectionIndicator(connectionState))),
      body: Column(
        children: [
          Expanded(child: ListView.builder(controller: _scrollController, itemCount: messages.length, itemBuilder: (_, index) => _buildMessage(messages[index], mySessionId))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                      enabled: connectionState == ConnectionState.connected,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send),
                    color: connectionState == ConnectionState.connected ? Theme.of(context).primaryColor : Colors.grey,
                    onPressed: connectionState == ConnectionState.connected ? _sendMessage : null,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(ChatMessage message, String? mySessionId) {
    final sender = message.metadata['sender'] as String? ?? 'Server';
    final isMe = sender == mySessionId;

    switch (message.type) {
      case MessageType.welcome:
      case MessageType.user_joined:
      case MessageType.user_left:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(16)),
              child: Text(message.content, style: TextStyle(color: Colors.grey[700], fontStyle: FontStyle.italic)),
            ),
          ),
        );

      case MessageType.error:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.red[100], borderRadius: BorderRadius.circular(16)),
            child: Row(children: [Icon(Icons.error, color: Colors.red[700], size: 20), const SizedBox(width: 8), Expanded(child: Text(message.content, style: TextStyle(color: Colors.red[700])))]),
          ),
        );

      case MessageType.message:
      default:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
          child: Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isMe) CircleAvatar(backgroundColor: Colors.blue[300], child: Text(sender.isNotEmpty ? sender[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white))),
              if (!isMe) const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: isMe ? Colors.blue[300] : Colors.grey[200], borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMe) Text(sender, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700], fontSize: 12)),
                      Text(message.content, style: TextStyle(color: isMe ? Colors.white : Colors.black)),
                    ],
                  ),
                ),
              ),
              if (isMe) const SizedBox(width: 8),
              if (isMe) CircleAvatar(backgroundColor: Colors.blue[300], child: const Text('Me', style: TextStyle(color: Colors.white))),
            ],
          ),
        );
    }
  }

  Widget _buildConnectionIndicator(ConnectionState state) {
    Color color;
    String text;
    switch (state) {
      case ConnectionState.connected:
        color = Colors.green;
        text = 'Connected';
        break;
      case ConnectionState.connecting:
      case ConnectionState.reconnecting:
        color = Colors.orange;
        text = 'Connecting...';
        break;
      case ConnectionState.disconnected:
      case ConnectionState.error:
        color = Colors.red;
        text = 'Disconnected';
        break;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(children: [Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 8), Text(text)]),
    );
  }
}
