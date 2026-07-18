import 'package:flutter/material.dart';

/// A single egg/basket color pairing used throughout the game.
class EggType {
  const EggType({
    required this.id,
    required this.label,
    required this.eggAsset,
    required this.basketAsset,
    required this.color,
  });

  final String id;
  final String label;
  final String eggAsset;
  final String basketAsset;
  final Color color;
}

/// Egg <-> basket color mapping (verified against the provided art assets).
const List<EggType> kEggTypes = <EggType>[
  EggType(
    id: 'red',
    label: 'Red',
    eggAsset: 'assets/egg5_asset.webp',
    basketAsset: 'assets/wicker_basket1_asset.webp',
    color: Color(0xFFE53935),
  ),
  EggType(
    id: 'yellow',
    label: 'Yellow',
    eggAsset: 'assets/egg6_asset.webp',
    basketAsset: 'assets/wicker_basket2_asset.webp',
    color: Color(0xFFFFC107),
  ),
  EggType(
    id: 'green',
    label: 'Green',
    eggAsset: 'assets/egg2_asset.webp',
    basketAsset: 'assets/wicker_basket3_asset.webp',
    color: Color(0xFF66BB6A),
  ),
  EggType(
    id: 'purple',
    label: 'Purple',
    eggAsset: 'assets/egg4_asset.webp',
    basketAsset: 'assets/wicker_basket4_asset.webp',
    color: Color(0xFF8E24AA),
  ),
  EggType(
    id: 'orange',
    label: 'Orange',
    eggAsset: 'assets/egg3_asset.webp',
    basketAsset: 'assets/wicker_basket5_asset.webp',
    color: Color(0xFFFB8C00),
  ),
  EggType(
    id: 'blue',
    label: 'Blue',
    eggAsset: 'assets/egg1_asset.webp',
    basketAsset: 'assets/wicker_basket6_asset.webp',
    color: Color(0xFF1E88E5),
  ),
];

/// Shared asset paths.
class AppAssets {
  static const String chicken = 'assets/chicken_asset.webp';
  static const String coin = 'assets/coin_asset.webp';
  static const String gameName = 'assets/Game_Name.webp';

  static const String bgField = 'assets/bg1_asset.webp';
  static const String bgAlt2 = 'assets/bg2_asset.webp';
  static const String bgAlt3 = 'assets/bg3_asset.webp';

  static const String verticalLoading = 'assets/Vertical_Loading_Screen.webp';
  static const String horizontalLoading = 'assets/Horizontal_Loading_Screen.webp';

  // Gray-flow stage backgrounds (orientation-aware).
  static const String verticalNoWifi = 'assets/Vertical_Nowifi_Screen.webp';
  static const String horizontalNoWifi = 'assets/Horizontal_Nowifi_Screen.webp';
  static const String verticalNotifications =
      'assets/Vertical_Notifications_Screen.webp';
  static const String horizontalNotifications =
      'assets/Horizontal_Notifications_Screen.webp';
}
