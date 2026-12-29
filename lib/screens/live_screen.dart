import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Connection lifecycle states displayed in the live screen banner.
enum LiveConnectionState { connecting, live, disconnected }

/// Factory signature for creating WebSocket channels (overridable in tests).
typedef WebSocketChannelFactory = WebSocketChannel Function(Uri uri);

const int _echoPort = int.fromEnvironment('ECHO_PORT', defaultValue: 8081);

/// Default echo server endpoint matching the Android emulator host alias.
Uri defaultEchoUri() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return Uri.parse('ws://10.0.2.2:$_echoPort/echo');
  }
  return Uri.parse('ws://127.0.0.1:$_echoPort/echo');
}

/// Real-time WebSocket echo screen with connection banner and auto-reconnect.
class LiveScreen extends StatefulWidget {
  const LiveScreen({
    super.key,
    this.uri,
    this.channelFactory,
    this.maxMessages = 50,
    this.reconnectDelay = const Duration(seconds: 2),
    this.connectTimeout = const Duration(seconds: 5),
  });

  final Uri? uri;
  final WebSocketChannelFactory? channelFactory;
  final int maxMessages;
  final Duration reconnectDelay;
  final Duration connectTimeout;

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  final _messageController = TextEditingController();
  final List<String> _messages = [];

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;

  LiveConnectionState _connectionState = LiveConnectionState.connecting;
  String? _errorDetail;
  int _connectGeneration = 0;
  bool _disposed = false;
  late Uri _uri = widget.uri ?? defaultEchoUri();

  WebSocketChannelFactory get _channelFactory =>
      widget.channelFactory ?? WebSocketChannel.connect;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void dispose() {
    _disposed = true;
    _connectGeneration++;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    // Cancel the stream subscription before closing the sink to avoid
    // setState() calls after dispose().
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_disposed) return;

    final generation = ++_connectGeneration;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    final oldSubscription = _subscription;
    _subscription = null;
    final oldChannel = _channel;
    _channel = null;
    if (oldSubscription != null) {
      unawaited(oldSubscription.cancel());
    }
    if (oldChannel != null) {
      unawaited(oldChannel.sink.close());
    }

    if (!mounted || _disposed || generation != _connectGeneration) return;

    setState(() {
      _connectionState = LiveConnectionState.connecting;
      _errorDetail = null;
    });

    final channel = _channelFactory(_uri);
    _channel = channel;

    try {
      await channel.ready.timeout(widget.connectTimeout);
    } catch (e) {
      if (_disposed || !mounted || generation != _connectGeneration) {
        await channel.sink.close();
        return;
      }
      await channel.sink.close();
      _channel = null;
      _onDisconnected(generation, detail: e.toString());
      return;
    }

    if (_disposed || !mounted || generation != _connectGeneration) {
      await channel.sink.close();
      return;
    }

    setState(() {
      _connectionState = LiveConnectionState.live;
      _errorDetail = null;
    });

    _subscription = channel.stream.listen(
      (data) {
        if (_disposed || !mounted || generation != _connectGeneration) return;
        setState(() {
          _messages.add(data.toString());
          while (_messages.length > widget.maxMessages) {
            _messages.removeAt(0);
          }
        });
      },
      onError: (Object err) {
        _onDisconnected(generation, detail: err.toString());
      },
      onDone: () {
        _onDisconnected(generation);
      },
    );
  }

  void _onDisconnected(int generation, {String? detail}) {
    if (_disposed || !mounted || generation != _connectGeneration) return;
    setState(() {
      _connectionState = LiveConnectionState.disconnected;
      _errorDetail = detail;
    });
    _scheduleReconnect(generation);
  }

  void _scheduleReconnect(int generation) {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(widget.reconnectDelay, () {
      if (_disposed || !mounted || generation != _connectGeneration) return;
      _connect();
    });
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    if (_connectionState != LiveConnectionState.live || _channel == null) return;

    _channel!.sink.add(text);
    _messageController.clear();
  }

  Widget _buildStatusBanner() {
    final (Color bg, Color fg, IconData icon, String label) =
        switch (_connectionState) {
      LiveConnectionState.connecting => (
          Colors.amber.shade100,
          Colors.amber.shade900,
          Icons.sync,
          'Connecting to $_uri...',
        ),
      LiveConnectionState.live => (
          Colors.green.shade100,
          Colors.green.shade900,
          Icons.wifi,
          'Live · $_uri',
        ),
      LiveConnectionState.disconnected => (
          Colors.red.shade100,
          Colors.red.shade900,
          Icons.wifi_off,
          _errorDetail == null
              ? 'Disconnected'
              : 'Disconnected · $_errorDetail',
        ),
    };

    return Container(
      key: const Key('connection_banner'),
      width: double.infinity,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontWeight: FontWeight.w600),
            ),
          ),
          if (_connectionState == LiveConnectionState.disconnected)
            TextButton(
              key: const Key('reconnect_button'),
              onPressed: _connect,
              child: const Text('Reconnect'),
            ),
        ],
      ),
    );
  }

  Future<void> _editEndpoint() async {
    final updated = await showDialog<String>(
      context: context,
      builder: (context) => _EndpointDialog(initialUrl: _uri.toString()),
    );
    if (!mounted || updated == null || updated.isEmpty) return;

    final parsed = Uri.tryParse(updated);
    if (parsed == null || !parsed.hasScheme || !parsed.hasAuthority) return;
    setState(() => _uri = parsed);
    unawaited(_connect());
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _connectionState == LiveConnectionState.live;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Echo'),
        actions: [
          IconButton(
            key: const Key('edit_uri_button'),
            tooltip: 'Change WebSocket URL',
            onPressed: _editEndpoint,
            icon: const Icon(Icons.settings_ethernet),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildStatusBanner(),
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Text('No messages yet. Send one below.'),
                  )
                : ListView.builder(
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: const Icon(Icons.bolt_outlined),
                        title: Text(_messages[index]),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('live_message_input'),
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('live_send_button'),
                    onPressed: canSend ? _sendMessage : null,
                    icon: const Icon(Icons.send),
                    tooltip: 'Send',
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

class _EndpointDialog extends StatefulWidget {
  const _EndpointDialog({required this.initialUrl});

  final String initialUrl;

  @override
  State<_EndpointDialog> createState() => _EndpointDialogState();
}

class _EndpointDialogState extends State<_EndpointDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialUrl,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('WebSocket URL'),
      content: TextField(
        key: const Key('endpoint_input'),
        controller: _controller,
        decoration: const InputDecoration(
          hintText: 'ws://10.0.2.2:8080/echo',
          border: OutlineInputBorder(),
        ),
        autofocus: true,
        onSubmitted: (value) => Navigator.pop(context, value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Connect'),
        ),
      ],
    );
  }
}
