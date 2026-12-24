import 'dart:math' as math;

import '../../domain/entities/game_item.dart';
import '../components/fighters/player.dart';
import '../components/projectiles/snowball_kind.dart';
import '../hud_state.dart';

class _Slot {
  _Slot(this.item, this.quantity);
  final GameItem item;
  int quantity;
  double cooldown = 0;
}

/// The battle bag: which items are loaded, left and cooling down.
class InventorySystem {
  InventorySystem(
    List<({GameItem item, int quantity})> loadout,
    List<String>? allowed,
  ) : _slots = [
        for (final e in loadout)
          if (!e.item.isPermanent &&
              e.quantity > 0 &&
              (allowed == null || allowed.contains(e.item.id)))
            _Slot(e.item, e.quantity),
      ],
      damageTakenFactor = loadout
          .where((e) => e.item.effect == ItemEffect.mittens)
          .fold(1, (f, e) => f * e.item.power);

  final List<_Slot> _slots;

  /// Passive protection from worn equipment.
  final double damageTakenFactor;

  /// The special snowball waiting for the next throw.
  GameItem? loadedBall;
  int tripleThrows = 0;

  void update(double dt) {
    for (final s in _slots) {
      s.cooldown = math.max(0, s.cooldown - dt);
    }
  }

  /// Uses an item, returning it, or null when it cannot be used right now.
  GameItem? use(String id, Player player) {
    final i = _slots.indexWhere((s) => s.item.id == id);
    if (i < 0) return null;
    final slot = _slots[i];
    final item = slot.item;
    if (slot.quantity <= 0 || slot.cooldown > 0) return null;
    switch (item.effect) {
      case ItemEffect.megaBall:
      case ItemEffect.rapidBall:
      case ItemEffect.stickyBall:
      case ItemEffect.rainbowBall:
        // Only one special ball fits in a mitten; do not waste a second.
        if (loadedBall != null) return null;
        loadedBall = item;
      case ItemEffect.tripleThrow:
        if (tripleThrows > 0) return null;
        tripleThrows = item.power.round();
      case ItemEffect.heal:
        if (player.health >= player.maxHealth) return null;
        player.heal(item.power);
      case ItemEffect.shield:
        player
          ..shieldTime = item.duration
          ..shieldFactor = item.power;
      case ItemEffect.speed:
        player
          ..speedTime = item.duration
          ..speedFactor = item.power;
      case ItemEffect.chillGuard:
        player.chillGuardTime = item.duration;
      case ItemEffect.mittens:
        return null;
    }
    slot
      ..quantity -= 1
      ..cooldown = item.cooldown;
    return item;
  }

  /// Takes the loaded ball for a throw.
  ({SnowballKind kind, int count, GameItem? item}) takeForThrow() {
    final item = loadedBall;
    loadedBall = null;
    var count = 1;
    if (tripleThrows > 0) {
      tripleThrows--;
      count = 3;
    }
    final kind = switch (item?.effect) {
      ItemEffect.megaBall => SnowballKind.mega,
      ItemEffect.rapidBall => SnowballKind.rapid,
      ItemEffect.stickyBall => SnowballKind.sticky,
      ItemEffect.rainbowBall => SnowballKind.rainbow,
      _ => SnowballKind.normal,
    };
    return (kind: kind, count: count, item: item);
  }

  List<HudItem> get hud => [
    for (final s in _slots)
      HudItem(
        s.item.id,
        s.quantity,
        s.item.cooldown == 0
            ? 0
            : HudState.round(s.cooldown / s.item.cooldown, 20),
        active:
            loadedBall?.id == s.item.id ||
            (s.item.effect == ItemEffect.tripleThrow && tripleThrows > 0),
      ),
  ];
}
