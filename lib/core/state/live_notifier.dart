import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Base class of the screen controllers.
///
/// Two things differ from a plain [Notifier]:
///  * [state] can be read and written from [onInit], so a controller can load
///    its data while it is being created, before the first frame shows it;
///  * after the screen is gone, reading and writing [state] still works and
///    reaches nobody. A save that is still scheduling reminders when the user
///    leaves must run to its end, where a plain notifier would throw half-way.
abstract class LiveNotifier<S> extends Notifier<S> {
  late S _state;
  bool _built = false;

  /// The state before [onInit] runs.
  S get initialState;

  /// Runs once, while the controller is being created.
  void onInit() {}

  /// Runs after the frame in which the controller was created.
  void onReady() {}

  /// Runs once, when nothing uses the controller any more.
  void onClose() {}

  @override
  S build() {
    _state = initialState;
    ref.onDispose(onClose);
    onInit();
    WidgetsBinding.instance.addPostFrameCallback((_) => onReady());
    _built = true;
    return _state;
  }

  @override
  S get state => _state;

  @override
  set state(S value) {
    _state = value;
    if (_built && ref.mounted) super.state = value;
  }
}

/// A counter other parts of the app listen to; its value means nothing beyond
/// "something changed".
class RevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}
