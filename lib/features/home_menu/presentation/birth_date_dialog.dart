import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/game_balance.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/zodiac_calculator.dart';
import '../../../platform_adapters/platform_service.dart';
import '../../../services/audio_service.dart';
import '../../../services/storage_service.dart';

class BirthDateDialog extends StatefulWidget {
  const BirthDateDialog({super.key});

  @override
  State<BirthDateDialog> createState() => _BirthDateDialogState();
}

class _BirthDateDialogState extends State<BirthDateDialog> {
  DateTime _selectedDate = DateTime(1995, 5, 15);
  bool _isSaving = false;

  ZodiacSign get _currentSign => ZodiacCalculator.fromBirthDate(_selectedDate);

  Future<void> _confirmAndSave() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    await AudioService().playSfx('sfx/sfx_merge.mp3');
    AudioService().triggerMediumHaptic();

    final storage = StorageService();
    final bool isFirstTime = storage.getString('user_birth_date') == null;

    await storage.setString('user_birth_date', _selectedDate.toIso8601String());
    await storage.setString('user_zodiac_key', _currentSign.name);

    if (isFirstTime) {
      await storage.addEnergy(GameBalance.birthDateBonusEnergy);
    }

    await PlatformService.instance.requestNotificationsPermission();

    if (!mounted) return;
    Navigator.of(context).pop(_currentSign);
  }

  @override
  Widget build(BuildContext context) {
    final sign = _currentSign;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 16),
      decoration: BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: AppColors.matteGold.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.champagne,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),

            Text(
              'Настройка твоей звезды',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 24.sp.clamp(20.0, 26.0),
                    height: 1.2,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),

            Text(
              'Укажи дату рождения, чтобы каждый день в 10:00 получать личный прогноз по знаку зодиака',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 13.sp.clamp(12.0, 14.0),
                    height: 1.35,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),

            // Карточка предпросмотра определенного знака зодиака
            AppTheme.buildGlassCard(
              tintColor: AppColors.champagne,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              borderRadius: 20,
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.warmIvory,
                      border: Border.all(
                        color: AppColors.matteGold.withValues(alpha: 0.7),
                      ),
                    ),
                    child: SvgPicture.asset(
                      sign.iconPath,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${sign.russianName} ${sign.symbol}',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontSize: 20,
                                    color: AppColors.deepGold,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sign.element.title,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        Text(
                          sign.dateRange,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 12,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Барабан выбора даты рождения
            SizedBox(
              height: 155,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                ),
                child: CupertinoTheme(
                  data: const CupertinoThemeData(
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(
                        fontSize: 18,
                        color: AppColors.darkEspresso,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    itemExtent: 38,
                    initialDateTime: _selectedDate,
                    minimumDate: DateTime(1950, 1, 1),
                    maximumDate: DateTime(2015, 12, 31),
                    onDateTimeChanged: (DateTime newDate) {
                      setState(() => _selectedDate = newDate);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Кнопка сохранения и получения +50 энергии
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _confirmAndSave,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Сохранить и получить +${GameBalance.birthDateBonusEnergy} ⚡',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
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
}
