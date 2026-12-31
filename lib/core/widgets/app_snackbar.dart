// The look, timing and queueing here are adapted from GetX's GetSnackBar and
// SnackbarController (https://pub.dev/packages/get), reduced to the one kind
// of snackbar this app shows.
//
// MIT License
//
// Copyright (c) 2019 Jonny Borges
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../navigation/app_navigator.dart';

/// Messages that slide up from the bottom, one at a time.
///
/// They live in the navigator's overlay rather than in a Scaffold, so they
/// stay up across a page change and sit above dialogs.
class AppSnackbar {
  AppSnackbar._({
    required this._body,
    required this._animationDuration,
  });

  final Widget _body;
  final Duration _animationDuration;

  static const Duration _showFor = Duration(seconds: 3);

  // ─── Queue ────────────────────────────────────────────────────────────────

  /// The one on screen first, then those waiting for it to go.
  static final List<AppSnackbar> _pending = [];
  static bool _busy = false;

  /// Whether a snackbar is on screen, coming in or going out.
  static bool get isShowing => _pending.isNotEmpty;

  static void show({
    required String title,
    required String message,
    required Color backgroundColor,
    required IconData icon,
    Duration animationDuration = const Duration(seconds: 1),
  }) {
    _pending.add(AppSnackbar._(
      body: _SnackbarBody(
        title: title,
        message: message,
        backgroundColor: backgroundColor,
        icon: icon,
      ),
      animationDuration: animationDuration,
    ));
    _showNext();
  }

  static Future<void> _showNext() async {
    if (_busy || _pending.isEmpty) return;
    _busy = true;
    final snackbar = _pending.first;
    await snackbar._show();
    _pending.remove(snackbar);
    _busy = false;
    _showNext();
  }

  /// Slides the visible snackbar away early.
  static void closeCurrent() {
    if (_pending.isNotEmpty) _pending.first._close();
  }

  /// Drops everything, so each test starts clean.
  @visibleForTesting
  static void reset() {
    _pending.clear();
    _busy = false;
  }

  // ─── One snackbar ─────────────────────────────────────────────────────────

  final Completer<void> _gone = Completer<void>();
  late final AnimationController _controller;
  late final Animation<Alignment> _position;
  late final OverlayEntry _entry;
  Timer? _timer;
  bool _swipedAway = false;

  Future<void> _show() {
    final overlay = AppNavigator.key.currentState!.overlay!;
    _entry = OverlayEntry(builder: _build);
    overlay.insert(_entry);

    _controller = AnimationController(
      duration: _animationDuration,
      debugLabel: 'AppSnackbar',
      vsync: overlay,
    );
    _position = AlignmentTween(
      begin: const Alignment(-1, 2),
      end: const Alignment(-1, 1),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCirc,
      reverseCurve: Curves.easeOutCirc,
    ))
      ..addStatusListener((status) {
        if (status == AnimationStatus.dismissed) _remove();
      });
    _timer = Timer(_showFor, _close);
    _controller.forward();
    return _gone.future;
  }

  void _close() {
    _timer?.cancel();
    if (_swipedAway) {
      Timer(const Duration(milliseconds: 200), _controller.reset);
      _swipedAway = false;
    } else {
      _controller.reverse();
    }
  }

  void _remove() {
    _entry.remove();
    _controller.dispose();
    _gone.complete();
  }

  Widget _build(BuildContext context) => Semantics(
        focused: false,
        container: true,
        explicitChildNodes: true,
        child: AlignTransition(
          alignment: _position,
          child: Dismissible(
            key: const Key('dismissible'),
            direction: DismissDirection.down,
            resizeDuration: null,
            // Not while it is still sliding in or out.
            confirmDismiss: (_) async =>
                _controller.status == AnimationStatus.completed,
            onDismissed: (_) {
              _swipedAway = true;
              _close();
            },
            child: Container(margin: const EdgeInsets.all(16), child: _body),
          ),
        ),
      );
}

class _SnackbarBody extends StatefulWidget {
  const _SnackbarBody({
    required this.title,
    required this.message,
    required this.backgroundColor,
    required this.icon,
  });

  final String title;
  final String message;
  final Color backgroundColor;
  final IconData icon;

  @override
  State<_SnackbarBody> createState() => _SnackbarBodyState();
}

class _SnackbarBodyState extends State<_SnackbarBody>
    with SingleTickerProviderStateMixin {
  static final BorderRadius _radius = BorderRadius.circular(12);

  /// The icon fades down and back up for as long as the message is up.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) _pulse.reverse();
      if (status == AnimationStatus.dismissed) _pulse.forward();
    });

  late final Animation<double> _iconOpacity =
      Tween<double>(begin: 1, end: 0.4).animate(_pulse);

  final GlobalKey _boxKey = GlobalKey();
  Size? _boxSize;

  @override
  void initState() {
    super.initState();
    _pulse.forward();
    // The blur behind the box has to be given the box's size, which is only
    // known once it has been laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _boxKey.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && mounted) setState(() => _boxSize = box.size);
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
        heightFactor: 1,
        child: Material(
          color: Colors.transparent,
          child: SafeArea(
            minimum: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            top: false,
            left: false,
            right: false,
            child: Stack(
              children: [
                if (_boxSize != null)
                  ClipRRect(
                    borderRadius: _radius,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                      child: SizedBox.fromSize(size: _boxSize),
                    ),
                  ),
                _buildBox(),
              ],
            ),
          ),
        ),
      );

  Widget _buildBox() => Container(
        key: _boxKey,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: _radius,
        ),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints.tightFor(width: 42),
              child: FadeTransition(
                opacity: _iconOpacity,
                child: Icon(widget.icon, color: Colors.white),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 16, left: 4, right: 16),
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                        top: 6, left: 4, right: 16, bottom: 16),
                    child: Text(
                      widget.message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w300,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
