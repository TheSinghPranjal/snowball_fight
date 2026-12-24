import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/constants/game_constants.dart';
import '../../app/providers.dart';
import '../../app/router/app_router.dart';
import '../../app/theme/palette.dart';
import '../../app/widgets/game_icon.dart';
import '../../app/widgets/sketch_box.dart';
import '../../app/widgets/sketch_button.dart';
import '../../app/widgets/story_page.dart';
import '../gameplay/domain/entities/game_item.dart';
import '../shop/shop_screen.dart' show rarityColor;

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String? _selected;

  static const _groups = {
    ItemCategory.offensive: 'Snowballs',
    ItemCategory.defensive: 'Defence',
    ItemCategory.consumable: 'Treats',
    ItemCategory.equipment: 'Clothes',
  };

  @override
  Widget build(BuildContext context) {
    final save = ref.watch(progressProvider);
    final owned = [
      for (final i in ItemCatalog.items)
        if (save.quantityOf(i.id) > 0) i,
    ];
    final selected = owned.where((i) => i.id == _selected).firstOrNull ?? owned.firstOrNull;
    final carried = save.equipped.where((id) => !(ItemCatalog.byId(id)?.isPermanent ?? true)).length;
    return StoryPage(
      title: 'My Bag',
      region: 'forest',
      actions: [
        SketchButton(
          label: 'Shop',
          icon: 'ui/shop',
          color: Palette.coral,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          onPressed: () => context.push(Routes.itemShop),
        ),
      ],
      child: owned.isEmpty
          ? const Center(
              child: SketchBox(
                padding: EdgeInsets.all(22),
                child: SketchText('Your bag is empty. Visit the shop to fill it!', style: AppText.body),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(
                  flex: 3,
                  child: SketchBox(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        SketchText('Carrying $carried of ${GameConstants.battleBagSize} into battle', style: AppText.small),
                        for (final g in _groups.entries)
                          if (owned.any((i) => i.category == g.key)) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 6),
                              child: SketchText(g.value, style: AppText.button),
                            ),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final i in owned.where((i) => i.category == g.key))
                                  _Tile(
                                    item: i,
                                    quantity: save.quantityOf(i.id),
                                    equipped: save.equipped.contains(i.id),
                                    selected: i == selected,
                                    onTap: () => setState(() => _selected = i.id),
                                  ),
                              ],
                            ),
                          ],
                      ],
                    ),
                  ),
                ),
                Expanded(flex: 2, child: _Details(item: selected!)),
              ],
            ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.item,
    required this.quantity,
    required this.equipped,
    required this.selected,
    required this.onTap,
  });

  final GameItem item;
  final int quantity;
  final bool equipped;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${item.name}, $quantity${equipped ? ', equipped' : ''}',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: SizedBox.square(
        dimension: 78,
        child: SketchBox(
          color: rarityColor(item.rarity),
          border: selected ? 5 : 2.5,
          radius: 18,
          padding: const EdgeInsets.all(6),
          child: Stack(
            fit: StackFit.expand,
            children: [
              GameIcon('items/${item.id}', size: 56),
              if (!item.isPermanent)
                Align(
                  alignment: Alignment.bottomRight,
                  child: SketchBox(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    border: 1.5,
                    shadow: false,
                    child: SketchText('$quantity', style: AppText.small),
                  ),
                ),
              if (equipped)
                const Align(alignment: Alignment.topLeft, child: GameIcon('ui/check', size: 22)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Details extends ConsumerWidget {
  const _Details({required this.item});

  final GameItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final equipped = ref.watch(progressProvider.select((s) => s.equipped.contains(item.id)));
    return SketchBox(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  GameIcon('items/${item.id}', size: 76),
                  const SizedBox(height: 4),
                  SketchText(item.name, style: AppText.title.copyWith(fontSize: 20), textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  SketchText(item.description, style: AppText.body, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SketchButton(
              label: equipped
                  ? (item.isPermanent ? 'Take off' : 'Leave at home')
                  : (item.isPermanent ? 'Wear it' : 'Carry in battle'),
              color: equipped ? Palette.coral : Palette.mint,
              onPressed: () {
                if (!ref.read(progressProvider.notifier).toggleEquipped(item)) {
                  showSketchMessage(context, 'Your battle bag is full. Leave something at home first!');
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
