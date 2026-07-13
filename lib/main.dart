import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/loading_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CluckJumpApp());
}

class CluckJumpApp extends StatelessWidget {
  const CluckJumpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cluck Jump',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'sans-serif',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF6A821),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFF8FD14F),
      ),
      home: const LoadingScreen(),
    );
  }
}

/// Locks the app to portrait for gameplay/menu screens.
Future<void> lockPortrait() {
  return SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
}

/// Allows both orientations (used only by the loading screen).
Future<void> allowAllOrientations() {
  return SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}
