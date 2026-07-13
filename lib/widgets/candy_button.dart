import 'package:flutter/material.dart';

import 'stroke_text.dart';

/// A chunky, glossy game button with a pressed animation.
class CandyButton extends StatefulWidget {
  const CandyButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color = const Color(0xFFF6A821),
    this.height = 60,
    this.fontSize = 22,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color color;
  final double height;
  final double fontSize;

  @override
  State<CandyButton> createState() => _CandyButtonState();
}

class _CandyButtonState extends State<CandyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color dark = Color.alphaBlend(Colors.black.withValues(alpha: 0.28), widget.color);
    final Color light = Color.alphaBlend(Colors.white.withValues(alpha: 0.35), widget.color);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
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
            borderRadius: BorderRadius.circular(widget.height * 0.34),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: dark.withValues(alpha: 0.6),
                blurRadius: 0,
                offset: const Offset(0, 4),
              ),
              const BoxShadow(
                color: Color(0x55000000),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (widget.icon != null) ...<Widget>[
                Icon(widget.icon, color: Colors.white, size: widget.fontSize + 6),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: StrokeText(
                  widget.label,
                  fontSize: widget.fontSize,
                  strokeWidth: 3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
