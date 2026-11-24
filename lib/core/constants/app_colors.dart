import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // =========================================================================
  // 1. ОСНОВНАЯ ПАЛИТРА «ТИХАЯ РОСКОШЬ» (QUIET LUXURY)
  // =========================================================================
  static const Color creamBackground = Color(
    0xFFF7F3EE,
  ); // Кремовый лён (основной фон)
  static const Color warmIvory = Color(
    0xFFFDFBF7,
  ); // Тёплая слоновая кость (карточки)
  static const Color blushPink = Color(
    0xFFE8C5C5,
  ); // Пудрово-розовый (нежные акценты)
  static const Color dustyRose = Color(
    0xFFD6A8A8,
  ); // Пыльная роза (активные теги)
  static const Color sageGreen = Color(
    0xFFB5C4B1,
  ); // Шалфейный (природная гармония)
  static const Color champagne = Color(
    0xFFE5D1B8,
  ); // Шампань (подложки и разделители)
  static const Color sandBeige = Color(
    0xFFDCC7AE,
  ); // Песочный беж (рамки и границы)

  // =========================================================================
  // 2. ЗОЛОТЫЕ АКЦЕНТЫ И МЕТАЛЛ
  // =========================================================================
  static const Color matteGold = Color(
    0xFFD4AF37,
  ); // Матовое золото (главный акцент)
  static const Color deepGold = Color(
    0xFFB89225,
  ); // Глубокое золото (текст и иконки)
  static const Color softGoldShimmer = Color(0xFFF3E5AB); // Мягкий золотой блик

  // =========================================================================
  // 3. НОВОГОДНИЙ СЕЗОН 2027 И ПРЕМИУМ-КОЛЛЕКЦИЯ
  // =========================================================================
  static const Color nyEmerald = Color(
    0xFF1B3B2B,
  ); // Глубокий изумрудный (НГ-тема)
  static const Color nyPineLight = Color(
    0xFF28523D,
  ); // Светлая хвоя (градиент НГ-карточек)
  static const Color nyBurgundy = Color(
    0xFF6E2633,
  ); // Сургучный бордовый (печать Санты)
  static const Color premSapphire = Color(
    0xFF1A2639,
  ); // Ночной сапфир (премиум-фон 2027)

  // =========================================================================
  // 4. ТИПОГРАФИКА, ТЕНИ И МАТОВОЕ СТЕКЛО (GLASSMORPHISM)
  // =========================================================================
  static const Color darkEspresso = Color(
    0xFF2D241E,
  ); // Тёмный эспрессо (основной текст)
  static const Color softTaupe = Color(
    0xFF7A6D64,
  ); // Мягкий тауп (второстепенный текст)
  static const Color glassFillLight = Color(
    0xB8F7F3EE,
  ); // Полупрозрачный крем (72%)
  static const Color glassBorderGold = Color(
    0x73D4AF37,
  ); // Золотая обводка стекла (45%)
  static const Color shadowWarm = Color(0x142D241E); // Мягкая тёплая тень (8%)

  // =========================================================================
  // 5. ФИРМЕННЫЕ ГРАДИЕНТЫ
  // =========================================================================
  static const LinearGradient goldButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFDFBE4B), Color(0xFFC59E28)],
  );

  static const LinearGradient nyEmeraldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [nyEmerald, nyPineLight],
  );

  static const LinearGradient classicCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [warmIvory, Color(0xFFF2E6D8)],
  );
}
