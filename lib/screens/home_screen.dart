import 'package:flutter/material.dart';

import '../game_data.dart';
import '../main.dart' show lockPortrait;
import '../storage.dart';
import '../widgets/candy_button.dart';
import '../widgets/stroke_text.dart';
import 'game_screen.dart';
import 'web_page_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameStorage? _storage;

  @override
  void initState() {
    super.initState();
    lockPortrait();
    _load();
  }

  Future<void> _load() async {
    final GameStorage storage = await GameStorage.create();
    if (!mounted) return;
    setState(() => _storage = storage);
  }

  Future<void> _openGame() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const GameScreen()),
    );
    // Refresh stats after a round.
    await _load();
  }

  void _openWeb(String title, String assetPath) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WebPageScreen(title: title, assetPath: assetPath),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final GameStorage? s = _storage;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(AppAssets.bgAlt2, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x22000000), Color(0x55000000)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: <Widget>[
                  const SizedBox(height: 8),
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: Image.asset(
                        AppAssets.gameName,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  if (s != null) _StatsCard(storage: s),
                  const SizedBox(height: 20),
                  CandyButton(
                    label: 'PLAY',
                    icon: Icons.play_arrow_rounded,
                    onTap: _openGame,
                    height: 70,
                    fontSize: 30,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: CandyButton(
                          label: 'Privacy',
                          icon: Icons.privacy_tip_rounded,
                          color: const Color(0xFF4FA3E8),
                          fontSize: 17,
                          height: 54,
                          onTap: () => _openWeb(
                            'Privacy Policy',
                            'assets/privacy_policy.html',
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: CandyButton(
                          label: 'Support',
                          icon: Icons.support_agent_rounded,
                          color: const Color(0xFF6BBE4A),
                          fontSize: 17,
                          height: 54,
                          onTap: () => _openWeb(
                            'Support',
                            'assets/support.html',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.storage});

  final GameStorage storage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xCC5A3410),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF6C56B), width: 3),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          _StatItem(
            iconAsset: AppAssets.coin,
            value: '${storage.coins}',
            label: 'Coins',
          ),
          _StatItem(
            icon: Icons.emoji_events_rounded,
            value: '${storage.bestScore}',
            label: 'Best',
          ),
          _StatItem(
            icon: Icons.local_fire_department_rounded,
            value: '${storage.bestStreak}',
            label: 'Streak',
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    this.iconAsset,
    this.icon,
    required this.value,
    required this.label,
  });

  final String? iconAsset;
  final IconData? icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (iconAsset != null)
          Image.asset(iconAsset!, width: 30, height: 30)
        else
          Icon(icon, color: const Color(0xFFFFD54F), size: 30),
        const SizedBox(height: 4),
        StrokeText(value, fontSize: 20),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFFFE9C2),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
