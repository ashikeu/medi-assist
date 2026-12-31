import 'package:material_ui/material_ui.dart';

import '../widgets/app_snackbar.dart';

/// Navigation without a `BuildContext`, for the controllers, services and
/// notification callbacks that have none.
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

  /// The navigator's own context, or null while the app is not on screen.
  static BuildContext? get context => key.currentContext;

  static final _RouteTracker _tracker = _RouteTracker();

  static NavigatorObserver get observer => _tracker;

  /// The arguments of whichever route is on top — a dialog included, which has
  /// none.
  static Object? get arguments => _tracker.arguments;

  /// Whether a dialog opened with [dialog] is showing. Flutter's own pickers
  /// do not count.
  static bool get isDialogOpen => _tracker.isDialogOpen;

  /// Opens [route], unless it is already the current page.
  static Future<T?>? toNamed<T>(String route, {Object? arguments}) {
    if (route == _tracker.current) return null;
    return key.currentState?.pushNamed<T>(route, arguments: arguments);
  }

  /// Opens [route] and removes everything underneath it.
  static Future<T?>? offAllNamed<T>(String route) =>
      key.currentState?.pushNamedAndRemoveUntil<T>(route, (_) => false);

  /// Closes the current page or dialog, handing [result] to whoever opened it.
  ///
  /// While a snackbar is showing or waiting, this closes the snackbar and
  /// nothing else. Code that wants to leave a screen *and* show a message must
  /// therefore call this first.
  static void back<T>({T? result}) {
    if (AppSnackbar.isShowing) {
      AppSnackbar.closeCurrent();
      return;
    }
    if (key.currentState?.canPop() == true) key.currentState?.pop<T>(result);
  }

  /// Shows [widget] as a dialog, faded in over a dark barrier.
  static Future<T?> dialog<T>(
    Widget widget, {
    bool barrierDismissible = true,
    Color barrierColor = Colors.black54,
  }) {
    final context = AppNavigator.context!;
    final theme = Theme.of(context);
    return key.currentState!.push<T>(
      _DialogRoute<T>(
        child: SafeArea(
          child: Builder(builder: (_) => Theme(data: theme, child: widget)),
        ),
        barrierDismissible: barrierDismissible,
        barrierColor: barrierColor,
        barrierLabel:
            MaterialLocalizations.of(context).modalBarrierDismissLabel,
      ),
    );
  }

  /// Forgets where the app was, so each test starts clean.
  @visibleForTesting
  static void reset() => _tracker.reset();
}

class _DialogRoute<T> extends PopupRoute<T> {
  _DialogRoute({
    required this.child,
    required this.barrierDismissible,
    required this.barrierColor,
    required this.barrierLabel,
  }) : super(settings: const RouteSettings());

  final Widget child;

  @override
  final bool barrierDismissible;

  @override
  final Color barrierColor;

  @override
  final String barrierLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) =>
      Semantics(scopesRoute: true, explicitChildNodes: true, child: child);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation, Widget child) =>
      FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutQuad),
        child: child,
      );
}

/// Remembers what is on top of the navigator.
class _RouteTracker extends NavigatorObserver {
  String current = '';
  String _previous = '';
  Object? arguments;
  bool isDialogOpen = false;

  void reset() {
    current = '';
    _previous = '';
    arguments = null;
    isDialogOpen = false;
  }

  static String? _nameOf(Route<dynamic>? route) =>
      route?.settings.name ??
      (route is _DialogRoute ? 'DIALOG ${route.hashCode}' : null);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) current = _nameOf(route) ?? '';
    _previous = _nameOf(previousRoute) ?? _previous;
    arguments = route.settings.arguments;
    if (route is _DialogRoute) isDialogOpen = true;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute is PageRoute) {
      current = _nameOf(previousRoute) ?? '';
      _previous = _nameOf(previousRoute) ?? '';
    } else if (_previous.isNotEmpty) {
      current = _previous;
    }
    arguments = previousRoute?.settings.arguments;
    isDialogOpen = previousRoute is _DialogRoute;
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _previous = _nameOf(route) ?? '';
    if (route is _DialogRoute) isDialogOpen = false;
  }
}
