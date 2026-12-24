enum ItemShop { offensive, defensive }

enum ItemCategory { offensive, defensive, consumable, equipment }

enum ItemRarity { common, special, magical }

enum ItemEffect {
  megaBall,
  rapidBall,
  stickyBall,
  tripleThrow,
  rainbowBall,
  mittens,
  shield,
  heal,
  speed,
  chillGuard,
}

class GameItem {
  const GameItem({
    required this.id,
    required this.name,
    required this.description,
    required this.shop,
    required this.category,
    required this.price,
    required this.rarity,
    required this.effect,
    this.power = 0,
    this.duration = 0,
    this.cooldown = 0,
    this.packSize = 1,
    this.unlockLevelId,
  });

  final String id;
  final String name;
  final String description;
  final ItemShop shop;
  final ItemCategory category;
  final int price;
  final ItemRarity rarity;
  final ItemEffect effect;

  /// Effect strength; its meaning depends on [effect].
  final double power;

  /// Seconds the effect lasts, or 0 when instant.
  final double duration;

  /// Seconds before the same item can be used again.
  final double cooldown;

  /// How many uses one purchase gives.
  final int packSize;

  /// Level that must be won before the item is sold.
  final String? unlockLevelId;

  /// Equipment is owned once and works for the whole battle.
  bool get isPermanent => category == ItemCategory.equipment;
}

abstract final class ItemCatalog {
  static const items = <GameItem>[
    GameItem(
      id: 'mega_snowball',
      name: 'Mega Snowball',
      description: 'A giant snowball that does double the bonk.',
      shop: ItemShop.offensive,
      category: ItemCategory.offensive,
      price: 30,
      rarity: ItemRarity.common,
      effect: ItemEffect.megaBall,
      power: 2,
      cooldown: 2,
      packSize: 2,
    ),
    GameItem(
      id: 'rapid_snowball',
      name: 'Rapid Snowball',
      description: 'Zooms through the air so nobody can dodge it.',
      shop: ItemShop.offensive,
      category: ItemCategory.offensive,
      price: 25,
      rarity: ItemRarity.common,
      effect: ItemEffect.rapidBall,
      power: 1.3,
      cooldown: 1.5,
      packSize: 2,
    ),
    GameItem(
      id: 'sticky_snowball',
      name: 'Sticky Snowball',
      description: 'Gooey snow that slows an opponent for 6 seconds.',
      shop: ItemShop.offensive,
      category: ItemCategory.offensive,
      price: 35,
      rarity: ItemRarity.special,
      effect: ItemEffect.stickyBall,
      power: 0.45,
      duration: 6,
      cooldown: 2,
      packSize: 2,
      unlockLevelId: 'w1_l04',
    ),
    GameItem(
      id: 'snowball_pack',
      name: 'Snowball Pack',
      description: 'Your next 3 throws launch three snowballs at once.',
      shop: ItemShop.offensive,
      category: ItemCategory.offensive,
      price: 50,
      rarity: ItemRarity.special,
      effect: ItemEffect.tripleThrow,
      power: 3,
      cooldown: 6,
      unlockLevelId: 'w1_l08',
    ),
    GameItem(
      id: 'rainbow_snowball',
      name: 'Rainbow Snowball',
      description: 'Bursts into colour and bonks everyone nearby.',
      shop: ItemShop.offensive,
      category: ItemCategory.offensive,
      price: 60,
      rarity: ItemRarity.magical,
      effect: ItemEffect.rainbowBall,
      power: 1.5,
      cooldown: 3,
      packSize: 2,
      unlockLevelId: 'w2_l03',
    ),
    GameItem(
      id: 'warm_mittens',
      name: 'Warm Mittens',
      description: 'Wear them to soften every hit a little. Keep forever!',
      shop: ItemShop.defensive,
      category: ItemCategory.equipment,
      price: 180,
      rarity: ItemRarity.special,
      effect: ItemEffect.mittens,
      power: 0.85,
      unlockLevelId: 'w1_l05',
    ),
    GameItem(
      id: 'winter_shield',
      name: 'Winter Shield',
      description: 'Halves incoming hits for 10 seconds.',
      shop: ItemShop.defensive,
      category: ItemCategory.defensive,
      price: 40,
      rarity: ItemRarity.special,
      effect: ItemEffect.shield,
      power: 0.5,
      duration: 10,
      cooldown: 14,
      unlockLevelId: 'w1_l03',
    ),
    GameItem(
      id: 'health_cocoa',
      name: 'Health Cocoa',
      description: 'A warm sip that gives back 40 health.',
      shop: ItemShop.defensive,
      category: ItemCategory.consumable,
      price: 25,
      rarity: ItemRarity.common,
      effect: ItemEffect.heal,
      power: 40,
      cooldown: 8,
    ),
    GameItem(
      id: 'snow_boots',
      name: 'Snow Boots',
      description: 'Run much faster for 12 seconds.',
      shop: ItemShop.defensive,
      category: ItemCategory.consumable,
      price: 30,
      rarity: ItemRarity.common,
      effect: ItemEffect.speed,
      power: 1.45,
      duration: 12,
      cooldown: 14,
    ),
    GameItem(
      id: 'ice_guard',
      name: 'Ice Guard',
      description: 'Chilly snowballs cannot slow you for 25 seconds.',
      shop: ItemShop.defensive,
      category: ItemCategory.defensive,
      price: 35,
      rarity: ItemRarity.magical,
      effect: ItemEffect.chillGuard,
      duration: 25,
      cooldown: 25,
      unlockLevelId: 'w2_l08',
    ),
  ];

  static final Map<String, GameItem> _byId = {for (final i in items) i.id: i};

  static GameItem? byId(String id) => _byId[id];

  static List<GameItem> forShop(ItemShop shop) => [
    for (final i in items)
      if (i.shop == shop) i,
  ];
}
