import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/no_internet_exception.dart';
import '../providers/global_offline_provider.dart';

/// Routes any provider failure from [NoInternetException] / [NoConnectionException] to global offline UI.
class GlobalOfflineProviderObserver extends ProviderObserver {
  const GlobalOfflineProviderObserver();

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    if (!isGlobalOfflineTriggerError(error)) return;
    scheduleMicrotask(() {
      try {
        container.read(globalOfflineProvider.notifier).block();
      } catch (_) {}
    });
  }
}
