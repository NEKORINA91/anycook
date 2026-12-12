import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:anycook/theme/app_theme.dart';

/// Day/night switch with a circular reveal: takes a picture of the current
/// screen, swaps the theme underneath, then opens a growing circle from the
/// tapped point so the new theme spreads out across the app.
///
/// Put it in MaterialApp.builder; call `ThemeReveal.of(context).toggle(...)`.
class ThemeReveal extends StatefulWidget {
  final Widget child;
  const ThemeReveal({super.key, required this.child});

  static ThemeRevealState of(BuildContext context) =>
      context.findAncestorStateOfType<ThemeRevealState>()!;

  @override
  State<ThemeReveal> createState() => ThemeRevealState();
}

class ThemeRevealState extends State<ThemeReveal> with SingleTickerProviderStateMixin {
  final _boundaryKey = GlobalKey();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );
  ui.Image? _snapshot;
  Offset _center = Offset.zero;
  bool _running = false;

  @override
  void dispose() {
    _controller.dispose();
    _snapshot?.dispose();
    super.dispose();
  }

  /// [center] is where the circle starts, in global coordinates (usually
  /// the middle of the button that was tapped). [apply] actually switches
  /// the theme, e.g. `appState.toggleDarkMode`.
  Future<void> toggle({required Offset center, required VoidCallback apply}) async {
    if (_running) return;
    if (reduceMotion(context)) {
      apply();
      return;
    }
    _running = true;
    ui.Image? image;
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        image = await boundary.toImage(pixelRatio: MediaQuery.devicePixelRatioOf(context));
      }
    } catch (_) {
      image = null; // if the snapshot fails, just switch without the effect
    }
    if (!mounted) return;
    if (image == null) {
      apply();
      _running = false;
      return;
    }
    setState(() {
      _snapshot = image;
      _center = center;
    });
    apply(); // the new theme renders underneath the old picture
    await _controller.forward(from: 0);
    if (!mounted) return;
    final old = _snapshot;
    setState(() => _snapshot = null);
    old?.dispose();
    _running = false;
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _boundaryKey, child: widget.child),
        if (snapshot != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final size = MediaQuery.sizeOf(context);
                  // Far enough to cover the furthest corner from the tap point.
                  final maxRadius = [
                    Offset.zero,
                    Offset(size.width, 0),
                    Offset(0, size.height),
                    Offset(size.width, size.height),
                  ].map((c) => (c - _center).distance).reduce(math.max);
                  final t = Curves.easeInOutCubic.transform(_controller.value);
                  return ClipPath(
                    clipper: _HoleClipper(center: _center, radius: maxRadius * t),
                    child: RawImage(image: snapshot, fit: BoxFit.fill),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// Everything except a circle: shows the old screen outside the growing hole.
class _HoleClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;
  _HoleClipper({required this.center, required this.radius});

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(Rect.fromCircle(center: center, radius: radius));

  @override
  bool shouldReclip(_HoleClipper old) => old.radius != radius || old.center != center;
}

/// Sun / moon button that triggers the reveal from its own centre.
class ThemeToggleButton extends StatelessWidget {
  final bool dark;
  final VoidCallback onToggle;
  final double size;

  const ThemeToggleButton({super.key, required this.dark, required this.onToggle, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Builder(builder: (buttonContext) {
      return Tooltip(
        message: dark ? 'Switch to day mode' : 'Switch to night mode',
        child: Semantics(
          button: true,
          label: dark ? 'Switch to day mode' : 'Switch to night mode',
          child: Pressable(
            onTap: () {
              final box = buttonContext.findRenderObject() as RenderBox?;
              final center = box == null
                  ? Offset.zero
                  : box.localToGlobal(box.size.center(Offset.zero));
              ThemeReveal.of(context).toggle(center: center, apply: onToggle);
            },
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.lineStrong),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (child, anim) => RotationTransition(
                  turns: Tween(begin: 0.6, end: 1.0).animate(anim),
                  child: ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
                ),
                child: Icon(
                  dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  key: ValueKey(dark),
                  size: size * 0.48,
                  color: dark ? AppColors.star : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
