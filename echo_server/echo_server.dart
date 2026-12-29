import 'dart:io';

/// Zero-dependency Dart WebSocket echo server on port 8080 (`/echo`),
/// useful when the Go toolchain is not installed locally.
Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.anyIPv4, 8081);
  stdout.writeln('WebSocket echo server listening on ws://0.0.0.0:8080/echo');

  await for (final HttpRequest req in server) {
    if (req.uri.path == '/echo' && WebSocketTransformer.isUpgradeRequest(req)) {
      final socket = await WebSocketTransformer.upgrade(req);
      final remote = req.connectionInfo?.remoteAddress.address ?? 'unknown';
      stdout.writeln('Client connected: $remote');

      socket.listen(
        (data) {
          stdout.writeln('Echo ($remote): $data');
          socket.add(data);
        },
        onDone: () {
          stdout.writeln('Client disconnected: $remote');
        },
        onError: (Object error) {
          stdout.writeln('Socket error ($remote): $error');
        },
      );
    } else {
      req.response
        ..statusCode = HttpStatus.notFound
        ..write('Use WebSocket endpoint /echo')
        ..close();
    }
  }
}
