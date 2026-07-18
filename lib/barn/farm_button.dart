import 'package:flutter/material.dart';

import '../widgets/stroke_text.dart';

/// Buttons used on the gray-flow full-screen stages (Notice, Offline,
/// Portal spinner). Cluck-Jump farm-styled: warm gradient, rounded rail,
/// visible outlined label so it reads on any background artwork.
///
/// Pattern per `.cursor/rules/gray_part_pitfalls.md`:
///   • §12 — Skip is a real gradient button, not a translucent link
///   • §13 — label uses `height: 1.0` + `CrossAxisAlignment.center`
///   • §18 — parents cap width instead of the button being infinity
class FarmPillButton extends StatefulWidget {
  const FarmPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = const Color(0xFFF6A821),
    this.height = 58,
    this.fontSize = 20,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;
  final double height;
  final double fontSize;

  @override
  State<FarmPillButton> createState() => _FarmPillButtonState();
}

class _FarmPillButtonState extends State<FarmPillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color dark = Color.alphaBlend(
      Colors.black.withValues(alpha: 0.30),
      widget.color,
    );
    final Color light = Color.alphaBlend(
      Colors.white.withValues(alpha: 0.35),
      widget.color,
    );

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[light, widget.color, dark],
            ),
            borderRadius: BorderRadius.circular(widget.height * 0.36),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: dark.withValues(alpha: 0.55),
                blurRadius: 0,
                offset: const Offset(0, 4),
              ),
              const BoxShadow(
                color: Color(0x55000000),
                blurRadius: 9,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: StrokeText(
              widget.label,
              fontSize: widget.fontSize,
              strokeWidth: 3,
            ),
          ),
        ),
      ),
    );
  }
}
