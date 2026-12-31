import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'app_container.dart';

// Every widget that watches part of a provider needs `select`.
export 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;

/// Reads providers from a [LiveConsumer] or [LiveConsumerWidget].
abstract interface class LiveRef {
  /// Returns the current value and rebuilds the widget when it changes. For an
  /// auto-dispose provider this is also what keeps it alive.
  T watch<T>(ProviderListenable<T> provider);
}

/// A `Consumer` that keeps listening while its screen is covered.
///
/// Riverpod's own `Consumer` pauses its subscriptions whenever tickers are
/// off, which is every screen underneath the current one, and catches up on
/// return. This app relies on covered screens staying current: a list swaps to
/// its loading state and back while the form above it saves, for one, which is
/// what makes its rows animate in again when the form closes.
class LiveConsumer extends LiveConsumerWidget {
  const LiveConsumer({super.key, required this.builder});

  final Widget Function(LiveRef ref) builder;

  @override
  Widget build(BuildContext context, LiveRef ref) => builder(ref);
}

/// The class to extend for a whole widget that reads providers; see
/// [LiveConsumer].
abstract class LiveConsumerWidget extends StatefulWidget {
  const LiveConsumerWidget({super.key});

  Widget build(BuildContext context, LiveRef ref);

  @override
  State<LiveConsumerWidget> createState() => _LiveConsumerState();
}

class _LiveConsumerState extends State<LiveConsumerWidget> implements LiveRef {
  List<ProviderSubscription<Object?>> _subscriptions = [];

  @override
  T watch<T>(ProviderListenable<T> provider) {
    final subscription = appContainer.listen<T>(provider, (_, _) {
      if (mounted) setState(() {});
    });
    _subscriptions.add(subscription);
    return subscription.read();
  }

  @override
  Widget build(BuildContext context) {
    // Subscribe anew on each build and only then let go of the old ones, so an
    // auto-dispose provider is never without a listener in between.
    final previous = _subscriptions;
    _subscriptions = [];
    try {
      return widget.build(context, this);
    } finally {
      _close(previous);
    }
  }

  @override
  void dispose() {
    _close(_subscriptions);
    super.dispose();
  }

  static void _close(List<ProviderSubscription<Object?>> subscriptions) {
    for (final subscription in subscriptions) {
      subscription.close();
    }
  }
}
