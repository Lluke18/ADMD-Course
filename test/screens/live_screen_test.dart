import 'dart:async';

import 'package:admd/screens/live_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class FakeWebSocketSink extends Fake implements WebSocketSink {
  final List<dynamic> added = [];
  bool closed = false;

  @override
  void add(dynamic data) {
    added.add(data);
  }

  @override
  Future close([int? closeCode, String? closeReason]) async {
    closed = true;
  }
}

class FakeWebSocketChannel extends Fake implements WebSocketChannel {
  FakeWebSocketChannel({Completer<void>? readyCompleter})
      : _readyCompleter = readyCompleter ?? (Completer<void>()..complete());

  final Completer<void> _readyCompleter;
  final controller = StreamController<dynamic>.broadcast();
  final fakeSink = FakeWebSocketSink();

  @override
  Future<void> get ready => _readyCompleter.future;

  @override
  Stream<dynamic> get stream => controller.stream;

  @override
  WebSocketSink get sink => fakeSink;
}

void main() {
  Finder bannerText(String substring) => find.descendant(
        of: find.byKey(const Key('connection_banner')),
        matching: find.textContaining(substring),
      );

  testWidgets('shows connecting then live, sends and displays echo messages',
      (tester) async {
    final readyCompleter = Completer<void>();
    final channel = FakeWebSocketChannel(readyCompleter: readyCompleter);

    await tester.pumpWidget(
      MaterialApp(
        home: LiveScreen(
          uri: Uri.parse('ws://10.0.2.2:8080/echo'),
          channelFactory: (_) => channel,
        ),
      ),
    );

    expect(bannerText('Connecting'), findsOneWidget);

    readyCompleter.complete();
    await tester.pumpAndSettle();

    expect(bannerText('Live'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('live_message_input')),
      'Hello WebSocket',
    );
    await tester.tap(find.byKey(const Key('live_send_button')));
    await tester.pump();

    expect(channel.fakeSink.added, ['Hello WebSocket']);

    channel.controller.add('Hello WebSocket');
    await tester.pumpAndSettle();

    expect(find.text('Hello WebSocket'), findsOneWidget);
  });

  testWidgets('keeps only last N messages and closes socket on dispose',
      (tester) async {
    final channel = FakeWebSocketChannel();

    await tester.pumpWidget(
      MaterialApp(
        home: LiveScreen(
          uri: Uri.parse('ws://10.0.2.2:8080/echo'),
          channelFactory: (_) => channel,
          maxMessages: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();

    channel.controller.add('msg-1');
    channel.controller.add('msg-2');
    channel.controller.add('msg-3');
    await tester.pumpAndSettle();

    expect(find.text('msg-1'), findsNothing);
    expect(find.text('msg-2'), findsOneWidget);
    expect(find.text('msg-3'), findsOneWidget);

    // Navigate away / unmount to trigger dispose()
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(channel.fakeSink.closed, isTrue);

    // Emitting after dispose must not throw setState() called after dispose()
    channel.controller.add('after-dispose');
    await tester.pump();
    await channel.controller.close();
  });

  testWidgets('shows disconnected and recovers automatically on reconnect',
      (tester) async {
    final first = FakeWebSocketChannel();
    final second = FakeWebSocketChannel();
    var calls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: LiveScreen(
          uri: Uri.parse('ws://10.0.2.2:8080/echo'),
          reconnectDelay: const Duration(milliseconds: 500),
          channelFactory: (_) => (calls++ == 0) ? first : second,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(bannerText('Live'), findsOneWidget);

    // Simulate network drop (e.g. airplane mode toggled on)
    await first.controller.close();
    await tester.pump();
    expect(bannerText('Disconnected'), findsOneWidget);

    // Wait for reconnect timer and verify recovery
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(bannerText('Live'), findsOneWidget);
  });

  testWidgets('times out hanging handshake and allows changing WebSocket URL',
      (tester) async {
    final hanging = FakeWebSocketChannel(readyCompleter: Completer<void>());
    final working = FakeWebSocketChannel();
    Uri? lastUri;

    await tester.pumpWidget(
      MaterialApp(
        home: LiveScreen(
          uri: Uri.parse('ws://10.0.2.2:8080/echo'),
          connectTimeout: const Duration(milliseconds: 50),
          reconnectDelay: const Duration(seconds: 5),
          channelFactory: (uri) {
            lastUri = uri;
            return uri.port == 8081 ? working : hanging;
          },
        ),
      ),
    );

    expect(bannerText('Connecting'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(bannerText('Disconnected'), findsOneWidget);

    await tester.tap(find.byKey(const Key('edit_uri_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('endpoint_input')),
      'ws://10.0.2.2:8081/echo',
    );
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();

    expect(lastUri.toString(), 'ws://10.0.2.2:8081/echo');
    expect(bannerText('Live'), findsOneWidget);
  });
}
