import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/sketch_button.dart';
import '../../app/widgets/story_page.dart';
import '../../core/audio/game_audio.dart';
import '../gameplay/domain/entities/game_item.dart';
import '../profile/progress_controller.dart';

Color rarityColor(ItemRarity r) => switch (r) {
  ItemRarity.common => Palette.icyBlue,
  ItemRarity.special => Palette.lavender,
  ItemRarity.magical => Palette.sunshine,
};

class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key, required this.shop});

  final ItemShop shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offensive = shop == ItemShop.offensive;
    return StoryPage(
      title: offensive ? 'Snowball Shop' : 'Cosy Defence Shop',
      region: offensive ? 'village' : 'bay',
      actions: [
        SketchButton(
          label: offensive ? 'Defence' : 'Snowballs',
          icon: offensive ? 'ui/shield_shop' : 'ui/shop',
          color: Palette.mint,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          onPressed: () => context.pushReplacement(
            offensive ? Routes.defenseShop : Routes.itemShop,
          ),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, box) => Center(
          child: SizedBox(
            height: box.maxHeight.clamp(0, 330),
            child: ListView(
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              clipBehavior: Clip.none,
              children: [
                for (final item in ItemCatalog.forShop(shop))
                  Padding(
                    padding: const EdgeInsets.only(right: 12, bottom: 6),
                    child: SizedBox(width: 188, child: _ItemCard(item: item)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemCard extends ConsumerWidget {
  const _ItemCard({required this.item});

  final GameItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final save = ref.watch(progressProvider);
    final unlocked = ref.read(progressProvider.notifier).isItemUnlocked(item);
    final owned = save.quantityOf(item.id);
    final complete = item.isPermanent && owned > 0;
    final equipped = save.equipped.contains(item.id);
    final unlockName = item.unlockLevelId == null
        ? null
        : ref.watch(campaignProvider).levelById(item.unlockLevelId!)?.name;
    return SketchBox(
      seed: item.price,
      color: unlocked ? Palette.snow : Palette.disabled,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Expanded(
            child: SketchBox(
              color: rarityColor(item.rarity),
              shadow: false,
              border: 2,
              radius: 16,
              padding: const EdgeInsets.all(5),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: unlocked ? 1 : 0.35,
                    child: Image.asset('assets/images/items/${item.id}.webp'),
                  ),
                  if (owned > 0)
                    Align(
                      alignment: Alignment.topRight,
                      child: SketchBox(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                        shadow: false,
                        border: 2,
                        child: SketchText(item.isPermanent ? 'Owned' : 'x$owned', style: AppText.small),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SketchText(
              item.packSize > 1 ? '${item.name} x${item.packSize}' : item.name,
              style: AppText.button.copyWith(fontSize: 16),
            ),
          ),
          const SizedBox(height: 2),
          SketchText(
            unlocked ? item.description : 'Win "$unlockName" to unlock.',
            style: AppText.small,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            child: complete
                ? SketchButton(
                    label: equipped ? 'Wearing' : 'In your bag',
                    icon: 'ui/check',
                    color: Palette.mint,
                    fontSize: 16,
                    onPressed: () => context.push(Routes.inventory),
                  )
                : SketchButton(
                    label: unlocked ? '${item.price}' : 'Locked',
                    icon: unlocked ? 'ui/coin' : 'ui/lock',
                    semanticLabel: unlocked
                        ? 'Buy ${item.name} for ${item.price} coins'
                        : '${item.name} is locked',
                    color: save.coins >= item.price ? Palette.sunshine : Palette.disabled,
                    onPressed: unlocked ? () => _confirm(context, ref) : null,
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final coins = ref.read(progressProvider).coins;
    if (coins < item.price) {
      showSketchMessage(context, 'You need ${item.price - coins} more coins. Win battles to earn some!');
      return;
    }
    final yes = await showSketchDialog<bool>(
      context,
      title: 'Buy ${item.name}?',
      content: Column(
        children: [
          GameIcon('items/${item.id}', size: 84),
          const SizedBox(height: 6),
          SketchText(
            'It costs ${item.price} coins. You will have ${coins - item.price} left.',
            style: AppText.body,
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: (context) => [
        SketchButton(label: 'No, thanks', color: Palette.snow, onPressed: () => Navigator.pop(context, false)),
        SketchButton(label: 'Yes, buy it!', color: Palette.mint, onPressed: () => Navigator.pop(context, true)),
      ],
    );
    if (yes != true || !context.mounted) return;
    final outcome = ref.read(progressProvider.notifier).buy(item);
    if (outcome == PurchaseOutcome.bought) ref.read(audioProvider).play(Sfx.purchase);
    showSketchMessage(context, switch (outcome) {
      PurchaseOutcome.bought => '${item.name} is in your bag!',
      PurchaseOutcome.notEnoughCoins => 'Not enough coins yet.',
      PurchaseOutcome.locked => 'This one is still locked.',
      PurchaseOutcome.alreadyOwned => 'You already have this!',
    });
  }
}
