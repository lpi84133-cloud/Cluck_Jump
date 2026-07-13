import 'package:flutter/material.dart';

/// White text with a dark outline so it stays readable on any background.
class StrokeText extends StatelessWidget {
  const StrokeText(
    this.text, {
    super.key,
    required this.fontSize,
    this.strokeColor = const Color(0xFF6B3F0B),
    this.fillColor = Colors.white,
    this.strokeWidth = 4,
    this.letterSpacing = 0.5,
  });

  final String text;
  final double fontSize;
  final Color strokeColor;
  final Color fillColor;
  final double strokeWidth;
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: letterSpacing,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..color = strokeColor,
          ),
        ),
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: letterSpacing,
            color: fillColor,
          ),
        ),
      ],
    );
  }
}
