import 'package:flutter_riverpod/flutter_riverpod.dart';

/// When `true`, [GlobalOfflineShell] replaces the entire app UI with the connection error screen.
final globalOfflineProvider =
    NotifierProvider<GlobalOfflineNotifier, bool>(GlobalOfflineNotifier.new);

class GlobalOfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void block() => state = true;

  void unblock() => state = false;
}

/// Call from notifiers or widgets when the app should show full-screen offline UI.
/// Accepts [Ref] or [WidgetRef] (same `read` API).
void flagGlobalOfflineFromRef(dynamic ref) {
  ref.read(globalOfflineProvider.notifier).block();
}
