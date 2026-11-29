import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/gestures.dart';
import '../../../core/layout/safe_zone_calculator.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/safe_asset_image.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';
import '../game/merge_flame_game.dart';
import '../../../core/season/season_manager.dart';

class MergeOrderModel {
  final String id;
  final MergeChainType chain;
  final int requiredLevel;
  final int rewardStardust;

  const MergeOrderModel({
    required this.id,
    required this.chain,
    required this.requiredLevel,
    required this.rewardStardust,
  });

  String get itemAsset =>
      'assets/images/${chain.levelAssets[requiredLevel - 1]}';
}

class MergeScreen extends StatefulWidget {
  const MergeScreen({super.key});

  @override
  State<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends State<MergeScreen> {
  final StorageService _storage = StorageService();
  late final MergeFlameGame _game;

  final List<MergeOrderModel> _orders = [
    const MergeOrderModel(
      id: 'ord_1',
      chain: MergeChainType.idea,
      requiredLevel: 3,
      rewardStardust: 25,
    ),
    const MergeOrderModel(
      id: 'ord_2',
      chain: MergeChainType.resource,
      requiredLevel: 4,
      rewardStardust: 45,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _game = MergeFlameGame(
      onResourcesChanged: () => setState(() {}),
      onGridUpdated: () => setState(() {}),
      onBubbleTapped: _showBubbleUnlockDialog,
      onOutOfEnergy: _showOutOfEnergySheet,
    );

    // Автоматический показ инструкции при первом посещении Мастерской
    if (!_storage.getBool('merge_tutorial_seen')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _storage.setBool('merge_tutorial_seen', true);
        _showHowToPlaySheet();
      });
    }
  }

  void _showHowToPlaySheet() {
    AudioService().playSfx('sfx/sfx_tap.mp3');
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.creamBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(ctx).padding.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.champagne,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Как играть в Мастерской ✨',
              style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                    fontSize: 21,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            const _TutorialStepRow(
              stepNumber: '1',
              title: 'Нажимай на генераторы',
              subtitle:
                  'Коснись изумрудного медальона на поле, чтобы создать предмет (тратит 1 ⚡ энергии).',
            ),
            const SizedBox(height: 10),
            const _TutorialStepRow(
              stepNumber: '2',
              title: 'Соединяй одинаковые пары',
              subtitle:
                  'Перетащи два одинаковых предмета друг на друга, чтобы повысить их уровень.',
            ),
            const SizedBox(height: 10),
            const _TutorialStepRow(
              stepNumber: '3',
              title: 'Сдавай заказы мечты',
              subtitle:
                  'Когда карточка вверху станет зелёной, нажми на неё и забери Звёздную пыль ✨.',
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Понятно, начать ✨',
                    style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                          fontSize: 15,
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _canFulfillOrder(MergeOrderModel order) {
    return _game.items.any(
      (item) =>
          !item.isGenerator &&
          !item.isBubble &&
          item.chain == order.chain &&
          item.level == order.requiredLevel,
    );
  }

  Future<void> _fulfillOrder(MergeOrderModel order) async {
    if (!_canFulfillOrder(order)) return;

    await AudioService().playSfx('sfx/sfx_merge.mp3');
    AudioService().triggerMediumHaptic();

    _game.consumeItemForOrder(order.chain, order.requiredLevel);
    await _storage.addStardust(order.rewardStardust);

    setState(() {
      final idx = _orders.indexWhere((o) => o.id == order.id);
      if (idx != -1) {
        final availableChains = [
          MergeChainType.idea,
          MergeChainType.resource,
          if (SeasonManager().isNewYearActive()) MergeChainType.holiday,
        ];
        final currentChainIdx = availableChains.indexOf(order.chain);
        final nextChain = currentChainIdx == -1
            ? availableChains.first
            : availableChains[(currentChainIdx + 1) % availableChains.length];

        _orders[idx] = MergeOrderModel(
          id: 'ord_${DateTime.now().millisecondsSinceEpoch}',
          chain: nextChain,
          requiredLevel: 3 + (idx % 2),
          rewardStardust: 30 + (idx * 15),
        );
      }
    });
  }

  void _showBubbleUnlockDialog(GridItemData bubble) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.creamBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppTheme.matteGold),
        ),
        title: Text(
          'Волшебный пузырь ✨',
          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontSize: 20),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SafeAssetImage(
              'assets/images/${bubble.assetPath}',
              width: 76,
              height: 76,
            ),
            const SizedBox(height: 12),
            Text(
              'Открой редкий дубликат предмета ${bubble.level}-го уровня, пока пузырь не лопнул!',
              style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                final ok = await PlatformService.instance
                    .showRewardedAdWithAudioGuard();
                if (ok) {
                  await _game.unlockBubble(bubble);
                }
              },
              icon: const Icon(Icons.play_circle_outline_rounded, size: 22),
              label: const Text(
                'Открыть за рекламу 🎬',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showOutOfEnergySheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.creamBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).padding.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Энергия на исходе ⚡',
              style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                    fontSize: 22,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Энергия восстанавливается сама (+1 ед. каждые 2 минуты) или её можно пополнить прямо сейчас.',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  final ok = await PlatformService.instance
                      .showRewardedAdWithAudioGuard();
                  if (ok) {
                    await _storage.addEnergy(25);
                    setState(() {});
                  }
                },
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '🎬 Получить +25 энергии за рекламу',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.push('/shop');
              },
              child: const Text(
                'Открыть наборы энергии в разделе «Бонусы и декор»',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepGold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets platformInsets =
        PlatformService.instance.getPlatformInsets();

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SafeAssetImage(
            'assets/images/boards/merge_grid_bg.webp',
            fit: BoxFit.cover,
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.only(
                top: platformInsets.top + 8,
                bottom:
                    SafeZoneCalculator.getEffectiveSafeInsets(context).bottom +
                        12,
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: AppTheme.buildGlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      borderRadius: 20,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _MergeHudChip(
                            svgPath: 'assets/ui/hud/ic_energy.svg',
                            value: '${_storage.energy}/100',
                          ),
                          _MergeHudChip(
                            svgPath: 'assets/ui/hud/ic_star.svg',
                            value: '${_storage.stardust}',
                          ),
                          _MergeHudChip(
                            svgPath: 'assets/ui/hud/ic_crystal.svg',
                            value: '${_storage.crystals}',
                          ),
                          // Кнопка подсказки «Как играть»
                          GestureDetector(
                            onTap: _showHowToPlaySheet,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    AppTheme.matteGold.withValues(alpha: 0.2),
                                border: Border.all(
                                  color: AppTheme.matteGold,
                                  width: 1.2,
                                ),
                              ),
                              child: const Center(
                                child: Text(
                                  '?',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppTheme.deepGold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 74,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      scrollDirection: Axis.horizontal,
                      itemCount: _orders.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final order = _orders[index];
                        final bool isReady = _canFulfillOrder(order);

                        return GestureDetector(
                          onTap: isReady ? () => _fulfillOrder(order) : null,
                          child: AppTheme.buildGlassCard(
                            tintColor: isReady
                                ? AppTheme.sageGreen
                                : AppTheme.creamBackground,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            borderRadius: 18,
                            child: Row(
                              children: [
                                SafeAssetImage(
                                  order.itemAsset,
                                  width: 44,
                                  height: 44,
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isReady ? 'Готово! ✨' : 'Заказ мечты',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isReady
                                            ? AppTheme.nyEmerald
                                            : AppTheme.softTaupe,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        SvgPicture.asset(
                                          'assets/ui/hud/ic_star.svg',
                                          width: 14,
                                          height: 18,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '+${order.rewardStardust}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.darkEspresso,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(child: GameWidget(game: _game)),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: AppTheme.buildGlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      borderRadius: 22,
                      child: Row(
                        children: [
                          Expanded(
                            child: _MergeNavButton(
                              svgPath: 'assets/ui/nav/ic_nav_board.svg',
                              label: 'Доска',
                              isActive: false,
                              onTap: () {
                                AudioService().playSfx('sfx/sfx_tap.mp3');
                                context.go('/board');
                              },
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _MergeNavButton(
                              svgPath: 'assets/ui/nav/ic_nav_merge.svg',
                              label: 'Мастерская',
                              isActive: true,
                              onTap: () {},
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _MergeNavButton(
                              svgPath: 'assets/ui/nav/ic_nav_shop.svg',
                              label: 'Покупки',
                              isActive: false,
                              onTap: () {
                                AudioService().playSfx('sfx/sfx_tap.mp3');
                                context.push('/shop');
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MergeHudChip extends StatelessWidget {
  final String svgPath;
  final String value;

  const _MergeHudChip({required this.svgPath, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(svgPath, width: 18, height: 24),
        const SizedBox(width: 6),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 13.sp.clamp(12.0, 14.0),
              ),
        ),
      ],
    );
  }
}

class _MergeNavButton extends StatelessWidget {
  final String svgPath;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _MergeNavButton({
    required this.svgPath,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.matteGold.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(svgPath, width: 18, height: 24),
            const SizedBox(width: 5),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        fontWeight:
                            isActive ? FontWeight.w600 : FontWeight.w500,
                        color: isActive
                            ? AppTheme.deepGold
                            : AppTheme.darkEspresso,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorialStepRow extends StatelessWidget {
  final String stepNumber;
  final String title;
  final String subtitle;

  const _TutorialStepRow({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return AppTheme.buildGlassCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.matteGold,
            ),
            child: Center(
              child: Text(
                stepNumber,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        height: 1.35,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
