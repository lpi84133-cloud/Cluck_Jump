import 'package:flutter/material.dart';

import '../game_data.dart';
import 'farm_button.dart';

/// Shown when the device has no connection. Uses the project's dedicated
/// no-wifi artwork (orientation-aware) with a Retry pill overlaid at the
/// bottom. Retry rebuilds whatever screen the caller supplies.
///
/// Design rules (gray_part_pitfalls.md §18 + user requirement):
///   • No SafeArea — the horizontal centre must not shift when the
///     landscape display-cutout inset differs by side, so the buttons
///     stay horizontally centered on the artwork's illustration.
///   • Width is capped proportional to screen so the button never spans
///     the whole landscape width.
class OfflineBarn extends StatefulWidget {
  const OfflineBarn({super.key, required this.onRetryBuild});

  final WidgetBuilder onRetryBuild;

  @override
  State<OfflineBarn> createState() => _OfflineBarnState();
}

class _OfflineBarnState extends State<OfflineBarn> {
  bool _busy = false;

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: widget.onRetryBuild),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape
        ? AppAssets.horizontalNoWifi
        : AppAssets.verticalNoWifi;

    return Scaffold(
      backgroundColor: const Color(0xFF0E2238),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            bg,
            fit: BoxFit.cover,
            width: size.width,
            height: size.height,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0x88000000)],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: size.height * 0.09,
            child: Center(
              child: SizedBox(
                width: landscape
                    ? (size.width * 0.32).clamp(220.0, 360.0)
                    : (size.width * 0.68).clamp(220.0, 380.0),
                child: _busy
                    ? const Center(
                        child: SizedBox(
                          width: 34,
                          height: 34,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                      )
                    : FarmPillButton(label: 'Retry', onTap: _retry),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
