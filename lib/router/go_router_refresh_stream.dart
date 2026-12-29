import 'dart:async';
import 'package:flutter/foundation.dart';

/// Notifies [GoRouter] to re-evaluate redirects whenever [stream] emits.
///
/// Copied from the `go_router` example because it is not exported by the
/// package.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
