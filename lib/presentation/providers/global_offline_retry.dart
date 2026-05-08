import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';
import 'global_offline_provider.dart';
import 'home_carousel_provider.dart';

/// Re-checks connectivity; if OK, clears global offline and refreshes main data sources.
/// Accepts [Ref] or [WidgetRef].
Future<void> performGlobalOfflineRetry(dynamic ref) async {
  try {
    // ignore: unused_result
    ref.invalidate(connectivityProvider);
    final ok = await ref.read(connectivityProvider.future);
    if (!ok) return;
  } catch (_) {
    return;
  }

  ref.read(globalOfflineProvider.notifier).unblock();

  unawaited(ref.read(homeCarouselProvider.notifier).refresh());
  for (final g in homeGenreIds) {
    ref.invalidate(moviesByGenreProvider(g));
  }
  unawaited(ref.read(allMoviesProvider.notifier).load());
  unawaited(ref.read(userMoviesProvider.notifier).load());
  final kw = ref.read(searchMoviesProvider).keyword;
  if (kw.isNotEmpty) {
    unawaited(ref.read(searchMoviesProvider.notifier).load(kw));
  }
  ref.invalidate(currentUserProvider);
  ref.invalidate(membershipProvider);
}
