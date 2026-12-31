import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

ProviderContainer _create() => ProviderContainer(
      // A failed provider stays failed, as a failed service or controller
      // always has; Riverpod would otherwise retry it on a timer.
      retry: (_, _) => null,
    );

ProviderContainer _container = _create();

/// The one container behind the whole app.
///
/// It lives outside the widget tree because much of the app does too: the
/// alarm listener in `main.dart`, the notification callbacks and
/// `ReminderScheduler` all reach services with no `BuildContext` in sight.
/// Widgets read it through `LiveConsumer`, so there is no `ProviderScope`.
ProviderContainer get appContainer => _container;

/// Throws every service and controller away, so each test starts clean.
@visibleForTesting
void resetAppContainer() {
  _container.dispose();
  _container = _create();
}
