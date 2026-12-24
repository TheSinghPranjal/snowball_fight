import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/achievements/achievements_screen.dart';
import '../../features/gameplay/presentation/screens/battle_screen.dart';
import '../../features/gameplay/domain/entities/game_item.dart';
import '../../features/home/home_screen.dart';
import '../../features/inventory/inventory_screen.dart';
import '../../features/missions/missions_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/rewards/daily_rewards_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shop/shop_screen.dart';
import '../../features/tutorial/how_to_play_screen.dart';
import '../../features/world_map/level_select_screen.dart';
import '../../features/world_map/world_map_screen.dart';

abstract final class Routes {
  static const home = '/';
  static const map = '/map';
  static const itemShop = '/shop/offensive';
  static const defenseShop = '/shop/defensive';
  static const inventory = '/inventory';
  static const daily = '/daily';
  static const missions = '/missions';
  static const achievements = '/achievements';
  static const profile = '/profile';
  static const settings = '/settings';
  static const howToPlay = '/how-to-play';

  static String region(String id) => '/region/$id';
  static String battle(String levelId) => '/battle/$levelId';
}

GoRouter buildRouter({String initialLocation = Routes.home}) => GoRouter(
  initialLocation: initialLocation,
  // Other apps can start this one with a route of their choice; ignore it.
  overridePlatformDefaultLocation: true,
  routes: [
    GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
    GoRoute(path: Routes.map, builder: (_, _) => const WorldMapScreen()),
    GoRoute(
      path: '/region/:id',
      builder: (_, s) => LevelSelectScreen(regionId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '/battle/:id',
      builder: (_, s) => BattleScreen(
        key: ValueKey(s.pathParameters['id']),
        levelId: s.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: Routes.itemShop,
      builder: (_, _) => const ShopScreen(shop: ItemShop.offensive),
    ),
    GoRoute(
      path: Routes.defenseShop,
      builder: (_, _) => const ShopScreen(shop: ItemShop.defensive),
    ),
    GoRoute(path: Routes.inventory, builder: (_, _) => const InventoryScreen()),
    GoRoute(path: Routes.daily, builder: (_, _) => const DailyRewardsScreen()),
    GoRoute(path: Routes.missions, builder: (_, _) => const MissionsScreen()),
    GoRoute(path: Routes.achievements, builder: (_, _) => const AchievementsScreen()),
    GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen()),
    GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
    GoRoute(path: Routes.howToPlay, builder: (_, _) => const HowToPlayScreen()),
  ],
);
