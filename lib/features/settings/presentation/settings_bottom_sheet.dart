import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/season/season_manager.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/zodiac_calculator.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/notification_service.dart';
import '../../../services/storage_service.dart';
import '../../home_menu/presentation/birth_date_dialog.dart';

class SettingsBottomSheet extends StatefulWidget {
  const SettingsBottomSheet({super.key});

  @override
  State<SettingsBottomSheet> createState() => _SettingsBottomSheetState();
}

class _SettingsBottomSheetState extends State<SettingsBottomSheet> {
  final AudioService _audio = AudioService();
  final StorageService _storage = StorageService();

  late bool _pushZodiac10;
  late bool _pushCard12;
  ZodiacSign? _userZodiac;
  String? _vkUserName;

  @override
  void initState() {
    super.initState();
    _pushZodiac10 =
        _storage.getBool('push_zodiac_10_enabled', defaultValue: true);
    _pushCard12 = _storage.getBool('push_card_12_enabled', defaultValue: true);
    _userZodiac =
        ZodiacCalculator.fromKey(_storage.getString('user_zodiac_key'));
    _vkUserName = _storage.getString('vk_user_name');
  }

  Future<void> _toggleZodiacPush(bool value) async {
    await _audio.playSfx('sfx/sfx_tap.mp3');
    if (value) {
      await NotificationService().requestPermissions();
      await PlatformService.instance.requestNotificationsPermission();
    }
    await _storage.setBool('push_zodiac_10_enabled', value);
    await NotificationService().rescheduleAll();
    if (mounted) {
      setState(() => _pushZodiac10 = value);
    }
  }

  Future<void> _toggleCardPush(bool value) async {
    await _audio.playSfx('sfx/sfx_tap.mp3');
    if (value) {
      await NotificationService().requestPermissions();
      await PlatformService.instance.requestNotificationsPermission();
    }
    await _storage.setBool('push_card_12_enabled', value);
    await NotificationService().rescheduleAll();
    if (mounted) {
      setState(() => _pushCard12 = value);
    }
  }

  Future<void> _changeBirthDate() async {
    await _audio.playSfx('sfx/sfx_tap.mp3');
    if (!mounted) return;
    final updated = await showModalBottomSheet<ZodiacSign>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BirthDateDialog(),
    );
    if (updated != null && mounted) {
      setState(() => _userZodiac = updated);
    }
  }

  Future<void> _connectVkAccount() async {
    await _audio.playSfx('sfx/sfx_tap.mp3');
    final profile = await PlatformService.instance.signIn();
    if (profile != null && mounted) {
      await _storage.setString('vk_user_id', profile.platformUserId);
      await _storage.setString('vk_user_name', profile.firstName);

      // Бонус +100 энергии за первую привязку аккаунта ВК
      if (!_storage.getBool('vk_bind_bonus_claimed')) {
        await _storage.setBool('vk_bind_bonus_claimed', true);
        await _storage.addEnergy(100);
      }
      setState(() => _vkUserName = profile.firstName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isNy = SeasonManager().isNewYearActive();
    final bool hasPremiumSet = _storage.hasPremiumBalanceSet;

    // Формируем список доступных треков с учетом сезона и премиум-набора
    final availableTracks = BgmTrack.values.where((track) {
      if (track == BgmTrack.nyWinter && !isNy) return false;
      return true;
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: EdgeInsets.only(
        top: 12,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: BoxDecoration(
        color: AppTheme.creamBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: AppTheme.matteGold.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
      ),
      child: Column(
        children: [
          // Полоска захвата шторки
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.champagne,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 12),

          Text(
            'Атмосфера и настройки',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 22.sp.clamp(20.0, 25.0),
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // Прокручиваемое содержимое настроек
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // БЛОК 1: Раздельная громкость музыки и ASMR-звуков
                  AppTheme.buildGlassCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      children: [
                        _VolumeSliderRow(
                          iconPath: 'assets/ui/settings/ic_music.svg',
                          title: 'Фоновая музыка',
                          value: _audio.musicVolume,
                          onChanged: (val) async {
                            await _audio.setMusicVolume(val);
                            setState(() {});
                          },
                        ),
                        const SizedBox(height: 6),
                        _VolumeSliderRow(
                          iconPath: 'assets/ui/settings/ic_sfx.svg',
                          title: 'Тактильные звуки (ASMR)',
                          value: _audio.sfxVolume,
                          onChanged: (val) async {
                            await _audio.setSfxVolume(val);
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // БЛОК 2: Выбор фонового настроения (Плейлист)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 6),
                    child: Text(
                      'Звуковое настроение',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 18.sp.clamp(16.0, 20.0),
                          ),
                    ),
                  ),
                  AppTheme.buildGlassCard(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: availableTracks.map((track) {
                        final bool isLocked =
                            track == BgmTrack.premHarp && !hasPremiumSet;
                        final bool isSelected = _audio.currentTrack == track;

                        return ListTile(
                          dense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          tileColor: isSelected
                              ? AppTheme.matteGold.withValues(alpha: 0.16)
                              : Colors.transparent,
                          leading: Icon(
                            isLocked
                                ? Icons.lock_outline_rounded
                                : (isSelected
                                    ? Icons.music_note_rounded
                                    : Icons.radio_button_unchecked_rounded),
                            color: isSelected
                                ? AppTheme.deepGold
                                : AppTheme.softTaupe,
                            size: 20,
                          ),
                          title: Text(
                            track.title,
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                          ),
                          trailing: isLocked
                              ? Text(
                                  'Эстетика 2027',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        fontSize: 11,
                                        color: AppTheme.deepGold,
                                        fontWeight: FontWeight.w600,
                                      ),
                                )
                              : null,
                          onTap: () async {
                            if (isLocked) {
                              await _audio.playSfx('sfx/sfx_tap.mp3');
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Мелодия доступна в наборе «Эстетика Баланса 2027» в разделе «Бонусы и декор» ✨',
                                  ),
                                ),
                              );
                              return;
                            }
                            await _audio.playSfx('sfx/sfx_tap.mp3');
                            await _audio.startBgm(track);
                            setState(() {});
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // БЛОК 3: Тактильность и ежедневные напоминания (10:00 и 12:00)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 6),
                    child: Text(
                      'Тактильность и ритуалы',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 18.sp.clamp(16.0, 20.0),
                          ),
                    ),
                  ),
                  AppTheme.buildGlassCard(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Column(
                      children: [
                        _SettingsSwitchRow(
                          iconPath: 'assets/ui/settings/ic_vibrate.svg',
                          title: 'Мягкая вибрация',
                          subtitle: 'Тактильный отклик при слиянии',
                          value: _audio.isVibrationEnabled,
                          onChanged: (val) async {
                            await _audio.setVibration(val);
                            setState(() {});
                          },
                        ),
                        Divider(
                            color: AppTheme.champagne.withValues(alpha: 0.5)),
                        _SettingsSwitchRow(
                          iconPath: 'assets/ui/settings/ic_music.svg',
                          title: 'Звук поверх моей музыки',
                          subtitle: 'Не прерывать плеер в наушниках',
                          value: _audio.playOverUserMusic,
                          onChanged: (val) async {
                            await _audio.setPlayOverUserMusic(val);
                            setState(() {});
                          },
                        ),
                        Divider(
                            color: AppTheme.champagne.withValues(alpha: 0.5)),
                        _SettingsSwitchRow(
                          iconPath: _userZodiac?.iconPath ??
                              'assets/ui/zodiac/ic_zodiac_medallion.svg',
                          title: 'Голос Звезд в 10:00',
                          subtitle: 'Утренний прогноз по знаку зодиака',
                          value: _pushZodiac10,
                          onChanged: _toggleZodiacPush,
                        ),
                        Divider(
                            color: AppTheme.champagne.withValues(alpha: 0.5)),
                        _SettingsSwitchRow(
                          iconPath: 'assets/ui/settings/ic_envelope.svg',
                          title: 'Карта дня в 12:00',
                          subtitle: 'Напоминание об аффирмации дня',
                          value: _pushCard12,
                          onChanged: _toggleCardPush,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // БЛОК 4: Профиль (Знак зодиака и привязка VK ID)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 6),
                    child: Text(
                      'Твой профиль',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 18.sp.clamp(16.0, 20.0),
                          ),
                    ),
                  ),
                  AppTheme.buildGlassCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        // Смена даты рождения / знака зодиака
                        InkWell(
                          onTap: _changeBirthDate,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  _userZodiac?.iconPath ??
                                      'assets/ui/zodiac/ic_zodiac_medallion.svg',
                                  width: 26,
                                  height: 34,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _userZodiac != null
                                            ? 'Знак: ${_userZodiac!.russianName} ${_userZodiac!.symbol}'
                                            : 'Указать дату рождения',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      Text(
                                        'Нажми, чтобы изменить дату рождения',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppTheme.deepGold,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Divider(
                            color: AppTheme.champagne.withValues(alpha: 0.5)),

                        // Привязка аккаунта ВКонтакте (VK ID)
                        InkWell(
                          onTap: _vkUserName == null ? _connectVkAccount : null,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/ui/settings/ic_vk.svg',
                                  width: 26,
                                  height: 34,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _vkUserName != null
                                            ? 'Привязан профиль: $_vkUserName'
                                            : 'Привязать аккаунт ВКонтакте',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      Text(
                                        _vkUserName != null
                                            ? 'Прогресс, фото и парные прогнозы защищены'
                                            : '+100 энергии в подарок за сохранение прогресса',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontSize: 12,
                                              color: _vkUserName != null
                                                  ? AppTheme.softTaupe
                                                  : AppTheme.deepGold,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_vkUserName == null)
                                  Icon(
                                    Icons.add_circle_outline_rounded,
                                    color: AppTheme.deepGold,
                                    size: 22,
                                  )
                                else
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: AppTheme.sageGreen,
                                    size: 22,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // НИЖНЯЯ ПАНЕЛЬ: Кнопка «Выключить всё» + «Сохранить»
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  await _audio.toggleMuteAll();
                  setState(() {});
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
                  ),
                  side: BorderSide(
                    color: _audio.isMutedAll
                        ? AppTheme.matteGold
                        : AppTheme.softTaupe.withValues(alpha: 0.4),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: SvgPicture.asset(
                  'assets/ui/settings/ic_mute.svg',
                  width: 18,
                  height: 24,
                ),
                label: Text(
                  _audio.isMutedAll ? 'Включить' : 'Без звука',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.darkEspresso,
                      ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      await _audio.playSfx('sfx/sfx_tap.mp3');
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                    },
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Сохранить и вернуться',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontSize: 14,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VolumeSliderRow extends StatelessWidget {
  final String iconPath;
  final String title;
  final double value;
  final ValueChanged<double> onChanged;

  const _VolumeSliderRow({
    required this.iconPath,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SvgPicture.asset(iconPath, width: 22, height: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(value * 100).round()}%',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppTheme.matteGold,
                  inactiveTrackColor: AppTheme.champagne,
                  thumbColor: AppTheme.deepGold,
                  trackHeight: 4,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 8),
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 14),
                ),
                child: Slider(
                  value: value,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  final String iconPath;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsSwitchRow({
    required this.iconPath,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SvgPicture.asset(iconPath, width: 22, height: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: AppTheme.matteGold,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
