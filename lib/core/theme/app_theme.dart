import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // =========================================================================
  // ПАЛИТРА «ТИХАЯ РОСКОШЬ» И НОВОГОДНИЙ СЕЗОН 2027
  // =========================================================================
  static const Color creamBackground = Color(0xFFF7F3EE);
  static const Color blushPink = Color(0xFFE8C5C5);
  static const Color sageGreen = Color(0xFFB5C4B1);
  static const Color champagne = Color(0xFFE5D1B8);
  static const Color matteGold = Color(0xFFD4AF37);
  static const Color deepGold = Color(0xFFB89225);
  static const Color nyEmerald = Color(0xFF1B3B2B);
  static const Color darkEspresso = Color(0xFF2D241E);
  static const Color softTaupe = Color(0xFF7A6D64);

  static ThemeData buildTheme({required bool isNewYear}) {
    final Color primaryAccent = isNewYear ? nyEmerald : matteGold;

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: creamBackground,
      primaryColor: primaryAccent,
      colorScheme: ColorScheme.light(
        primary: primaryAccent,
        secondary: matteGold,
        surface: creamBackground,
        onSurface: darkEspresso,
      ),

      // Настройка шрифтов: Cormorant Garamond (заголовки/аффирмации) + Inter (UI)
      textTheme: TextTheme(
        displayLarge: GoogleFonts.cormorantGaramond(
          fontSize: 30.sp,
          fontWeight: FontWeight.w600,
          color: darkEspresso,
          height: 1.15,
        ),
        headlineMedium: GoogleFonts.cormorantGaramond(
          fontSize: 24.sp,
          fontWeight: FontWeight.w600,
          color: darkEspresso,
          height: 1.2,
        ),
        titleLarge: GoogleFonts.cormorantGaramond(
          fontSize: 20.sp,
          fontWeight: FontWeight.w600,
          color: darkEspresso,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 15.sp,
          fontWeight: FontWeight.w400,
          color: darkEspresso,
          height: 1.4,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 13.sp,
          fontWeight: FontWeight.w400,
          color: softTaupe,
          height: 1.35,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 15.sp,
          fontWeight: FontWeight.w600,
          color: Colors.white,
          letterSpacing: 0.3,
        ),
      ),

      // Стиль основных золотых/изумрудных кнопок
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: isNewYear ? nyEmerald : matteGold,
          foregroundColor: Colors.white,
          elevation: 4,
          shadowColor: matteGold.withValues(alpha: 0.35),
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 14.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.r),
            side: BorderSide(
              color: matteGold.withValues(alpha: 0.6),
              width: 1.2,
            ),
          ),
        ),
      ),

      // Стиль модальных окон (BottomSheet для настроек, Санты и ритуалов)
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: creamBackground.withValues(alpha: 0.94),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        ),
      ),

      // Компактные плавающие уведомления (SnackBar) без растягивания во всю ширину
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: darkEspresso.withValues(alpha: 0.94),
        elevation: 6,
        width: 340.w,
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: BorderSide(
            color: matteGold.withValues(alpha: 0.45),
            width: 1.0,
          ),
        ),
        contentTextStyle: GoogleFonts.inter(
          fontSize: 13.sp,
          fontWeight: FontWeight.w500,
          color: Colors.white,
          height: 1.3,
        ),
      ),
    );
  }

  /// Фирменная плашка с эффектом матового стекла (для HUD, кнопок меню и карточек)
  static Widget buildGlassCard({
    required Widget child,
    EdgeInsetsGeometry? padding,
    double borderRadius = 20,
    Color? tintColor,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius.r),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding ?? EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: (tintColor ?? creamBackground).withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(borderRadius.r),
            border: Border.all(
              color: matteGold.withValues(alpha: 0.45),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: darkEspresso.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
