import 'package:material_ui/material_ui.dart';

/// How a page comes in. Going back plays the same movement in reverse.
enum PageTransition { fade, fadeIn, rightToLeft, downToUp }

/// One entry of the route table.
class AppPage {
  const AppPage({
    required this.name,
    required this.page,
    required this.transition,
  });

  final String name;
  final Widget Function() page;
  final PageTransition transition;
}

class AppPageRoute<T> extends PageRoute<T> {
  AppPageRoute({required this.page, super.settings});

  final AppPage page;

  /// Built once, so the page widget keeps its identity however often the route
  /// around it is rebuilt.
  late final Widget _child = page.page();

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) =>
      Semantics(scopesRoute: true, explicitChildNodes: true, child: _child);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    switch (page.transition) {
      case PageTransition.fade:
        return const FadeUpwardsPageTransitionsBuilder().buildTransitions(
            this, context, animation, secondaryAnimation, child);
      case PageTransition.fadeIn:
        return FadeTransition(opacity: animation, child: child);
      case PageTransition.rightToLeft:
        return _slide(const Offset(1, 0), animation, child);
      case PageTransition.downToUp:
        return _slide(const Offset(0, 1), animation, child);
    }
  }

  static Widget _slide(
          Offset from, Animation<double> animation, Widget child) =>
      SlideTransition(
        position:
            Tween<Offset>(begin: from, end: Offset.zero).animate(animation),
        child: child,
      );
}
