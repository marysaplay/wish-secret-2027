class AppAssets {
  AppAssets._();

  // =========================================================================
  // 1. БРЕНДИНГ И РУБАШКА КАРТЫ ДНЯ (assets/images/branding/)
  // =========================================================================
  static const String appIconBase = 'assets/images/branding/app_icon_base.png';
  static const String appIconNy = 'assets/images/branding/app_icon_ny.png';
  static const String logoGold = 'assets/images/branding/logo_gold.webp';
  static const String splashBg = 'assets/images/branding/splash_bg.webp';
  static const String watermarkExport =
      'assets/images/branding/watermark_export.webp';
  static const String scratchCardCover =
      'assets/images/branding/scratch_card_cover.webp';

  // =========================================================================
  // 2. ФОНЫ ДОСОК И ПОЛЯ СЛИЯНИЯ (assets/images/boards/)
  // =========================================================================
  static const String boardBaseLinen =
      'assets/images/boards/board_base_linen.webp';
  static const String boardBaseVelvet =
      'assets/images/boards/board_base_velvet.webp';
  static const String boardBaseMarble =
      'assets/images/boards/board_base_marble.webp';
  static const String boardBaseCork =
      'assets/images/boards/board_base_cork.webp';

  static const String boardNyEmerald =
      'assets/images/boards/board_ny_emerald.webp';
  static const String boardNyChalet =
      'assets/images/boards/board_ny_chalet.webp';
  static const String boardNyChampagne =
      'assets/images/boards/board_ny_champagne.webp';

  static const String boardPremCashmere =
      'assets/images/boards/board_prem_cashmere.webp';
  static const String boardPremStarry =
      'assets/images/boards/board_prem_starry.webp';

  static const String mergeGridBg = 'assets/images/boards/merge_grid_bg.webp';

  static const List<String> baseBoards = [
    boardBaseLinen,
    boardBaseVelvet,
    boardBaseMarble,
    boardBaseCork,
  ];

  static const List<String> newYearBoards = [
    boardNyEmerald,
    boardNyChalet,
    boardNyChampagne,
  ];

  static const List<String> premiumBoards = [
    boardPremCashmere,
    boardPremStarry,
  ];

  // =========================================================================
  // 3. РАМКИ ДЛЯ ЛИЧНЫХ ФОТО — 12 ШТ. (assets/images/frames/)
  // =========================================================================
  static const String frameBasePolaroid =
      'assets/images/frames/frame_base_polaroid.webp';
  static const String frameBaseTape =
      'assets/images/frames/frame_base_tape.webp';
  static const String frameBaseGold =
      'assets/images/frames/frame_base_gold.webp';
  static const String frameBaseFloral =
      'assets/images/frames/frame_base_floral.webp';
  static const String frameBasePaper =
      'assets/images/frames/frame_base_paper.webp';

  static const String frameNyFrost = 'assets/images/frames/frame_ny_frost.webp';
  static const String frameNyPine = 'assets/images/frames/frame_ny_pine.webp';
  static const String frameNyWax = 'assets/images/frames/frame_ny_wax.webp';
  static const String frameNyLights =
      'assets/images/frames/frame_ny_lights.webp';

  static const String framePremSilk =
      'assets/images/frames/frame_prem_silk.webp';
  static const String framePremSuede =
      'assets/images/frames/frame_prem_suede.webp';
  static const String framePremCashmere =
      'assets/images/frames/frame_prem_cashmere.webp';

  static const List<String> baseFrames = [
    frameBasePolaroid,
    frameBaseTape,
    frameBaseGold,
    frameBaseFloral,
    frameBasePaper,
  ];

  static const List<String> newYearFrames = [
    frameNyFrost,
    frameNyPine,
    frameNyWax,
    frameNyLights,
  ];

  static const List<String> premiumFrames = [
    framePremSilk,
    framePremSuede,
    framePremCashmere,
  ];

  // =========================================================================
  // 4. СТИКЕРЫ НА КАРТУ ЖЕЛАНИЙ — 31 ШТ. (assets/images/stickers/)
  // =========================================================================
  // Финансы и карьера
  static const String stFinLaptop = 'assets/images/stickers/fin_laptop.webp';
  static const String stFinCard = 'assets/images/stickers/fin_card.webp';
  static const String stFinBag = 'assets/images/stickers/fin_bag.webp';
  static const String stFinCashRibbon =
      'assets/images/stickers/fin_cash_ribbon.webp';

  // Путешествия
  static const String stTrvPassport =
      'assets/images/stickers/trv_passport.webp';
  static const String stTrvSuitcase =
      'assets/images/stickers/trv_suitcase.webp';
  static const String stTrvSeaGlass =
      'assets/images/stickers/trv_sea_glass.webp';
  static const String stTrvBungalow =
      'assets/images/stickers/trv_bungalow.webp';

  // Дом и уют
  static const String stHomKeys = 'assets/images/stickers/hom_keys.webp';
  static const String stHomArmchair =
      'assets/images/stickers/hom_armchair.webp';
  static const String stHomCandle = 'assets/images/stickers/hom_candle.webp';
  static const String stHomPeonies = 'assets/images/stickers/hom_peonies.webp';

  // Любовь, красота и тело
  static const String stLovRings = 'assets/images/stickers/lov_rings.webp';
  static const String stLovPerfume = 'assets/images/stickers/lov_perfume.webp';
  static const String stLovYoga = 'assets/images/stickers/lov_yoga.webp';
  static const String stLovDinner = 'assets/images/stickers/lov_dinner.webp';

  // Новогодние и Тайный Санта
  static const String stNyChampagne =
      'assets/images/stickers/ny_champagne.webp';
  static const String stNyGiftBox = 'assets/images/stickers/ny_gift_box.webp';
  static const String stNySparkler = 'assets/images/stickers/ny_sparkler.webp';
  static const String stNyWinterTicket =
      'assets/images/stickers/ny_winter_ticket.webp';
  static const String stNyStar = 'assets/images/stickers/ny_star.webp';
  static const String stNyTangerines =
      'assets/images/stickers/ny_tangerines.webp';
  static const String stSantaEnvelope =
      'assets/images/stickers/santa_envelope.webp';

  // Реферальный стикер-пак «Магия круга»
  static const String stRefDiamond =
      'assets/images/stickers/ref_01_diamond.webp';
  static const String stRefVipTicket =
      'assets/images/stickers/ref_02_vip_ticket.webp';
  static const String stRefVillaKeys =
      'assets/images/stickers/ref_03_villa_keys.webp';

  // Премиум-сет «Эстетика Баланса 2027»
  static const String stPremCozyHome =
      'assets/images/stickers/prem_cozy_home.webp';
  static const String stPremShoppingBags =
      'assets/images/stickers/prem_shopping_bags.webp';
  static const String stPremSpaWeekend =
      'assets/images/stickers/prem_spa_weekend.webp';
  static const String stPremSavingsJar =
      'assets/images/stickers/prem_savings_jar.webp';
  static const String stPremPilatesMatcha =
      'assets/images/stickers/prem_pilates_matcha.webp';

  // =========================================================================
  // 5. ПРЕДМЕТЫ ПОЛЯ СЛИЯНИЯ — 21 ШТ. (assets/images/merge_items/)
  // =========================================================================
  static const List<String> chainIdea = [
    'assets/images/merge_items/idea_01_yarn.webp',
    'assets/images/merge_items/idea_02_notebook.webp',
    'assets/images/merge_items/idea_03_pen.webp',
    'assets/images/merge_items/idea_04_sketch.webp',
    'assets/images/merge_items/idea_05_plan.webp',
    'assets/images/merge_items/idea_06_gold_key.webp',
  ];

  static const List<String> chainResource = [
    'assets/images/merge_items/res_01_bean.webp',
    'assets/images/merge_items/res_02_turka.webp',
    'assets/images/merge_items/res_03_cup.webp',
    'assets/images/merge_items/res_04_croissant.webp',
    'assets/images/merge_items/res_05_breakfast.webp',
    'assets/images/merge_items/res_06_spa_pass.webp',
  ];

  static const List<String> chainHoliday = [
    'assets/images/merge_items/ny_01_cone.webp',
    'assets/images/merge_items/ny_02_twig.webp',
    'assets/images/merge_items/ny_03_bauble.webp',
    'assets/images/merge_items/ny_04_garland.webp',
    'assets/images/merge_items/ny_05_tree.webp',
    'assets/images/merge_items/ny_06_gift_2027.webp',
  ];

  static const String genDreamcatcher =
      'assets/images/merge_items/gen_dreamcatcher.webp';
  static const String genTypewriter =
      'assets/images/merge_items/gen_typewriter.webp';
  static const String uiBubbleOverlay =
      'assets/images/merge_items/ui_bubble_overlay.webp';

  // =========================================================================
  // 6. ВЕКТОРНЫЕ ИКОНКИ ИНТЕРФЕЙСА И ЗОДИАКА (assets/ui/ — 3:4 SVG)
  // =========================================================================
  // HUD
  static const String icEnergy = 'assets/ui/hud/ic_energy.svg';
  static const String icStar = 'assets/ui/hud/ic_star.svg';
  static const String icCrystal = 'assets/ui/hud/ic_crystal.svg';

  // Нижнее меню
  static const String icNavBoard = 'assets/ui/nav/ic_nav_board.svg';
  static const String icNavMerge = 'assets/ui/nav/ic_nav_merge.svg';
  static const String icNavShop = 'assets/ui/nav/ic_nav_shop.svg';

  // Настройки, ритуалы и шеринг
  static const String icEnvelope = 'assets/ui/settings/ic_envelope.svg';
  static const String icPairForecast =
      'assets/ui/settings/ic_pair_forecast.svg';
  static const String icCamera = 'assets/ui/settings/ic_camera.svg';
  static const String icGear = 'assets/ui/settings/ic_gear.svg';
  static const String icLock = 'assets/ui/settings/ic_lock.svg';
  static const String icMusic = 'assets/ui/settings/ic_music.svg';
  static const String icSfx = 'assets/ui/settings/ic_sfx.svg';
  static const String icMute = 'assets/ui/settings/ic_mute.svg';
  static const String icVibrate = 'assets/ui/settings/ic_vibrate.svg';
  static const String icVk = 'assets/ui/settings/ic_vk.svg';
  static const String icShareStory = 'assets/ui/settings/ic_share_story.svg';
  static const String icShareWall = 'assets/ui/settings/ic_share_wall.svg';
  // Магазин
  static const String icShopGiftBox = 'assets/ui/shop/ic_shop_gift_box.svg';
  static const String icShopEnergyPack =
      'assets/ui/shop/ic_shop_energy_pack.svg';
  static const String icShopCrystalChest =
      'assets/ui/shop/ic_shop_crystal_chest.svg';
  static const String icShopVipCrown = 'assets/ui/shop/ic_shop_vip_crown.svg';
  // Знаки зодиака
  static const String icZodiacMedallion =
      'assets/ui/zodiac/ic_zodiac_medallion.svg';
  static const String zAries = 'assets/ui/zodiac/z_aries.svg';
  static const String zTaurus = 'assets/ui/zodiac/z_taurus.svg';
  static const String zGemini = 'assets/ui/zodiac/z_gemini.svg';
  static const String zCancer = 'assets/ui/zodiac/z_cancer.svg';
  static const String zLeo = 'assets/ui/zodiac/z_leo.svg';
  static const String zVirgo = 'assets/ui/zodiac/z_virgo.svg';
  static const String zLibra = 'assets/ui/zodiac/z_libra.svg';
  static const String zScorpio = 'assets/ui/zodiac/z_scorpio.svg';
  static const String zSagittarius = 'assets/ui/zodiac/z_sagittarius.svg';
  static const String zCapricorn = 'assets/ui/zodiac/z_capricorn.svg';
  static const String zAquarius = 'assets/ui/zodiac/z_aquarius.svg';
  static const String zPisces = 'assets/ui/zodiac/z_pisces.svg';
  // =========================================================================
  // 7. ЛОКАЛЬНЫЕ БАЗЫ ДАННЫХ JSON (assets/data/)
  // =========================================================================
  static const String dataAffirmationsBase =
      'assets/data/affirmations_base.json';
  static const String dataAffirmationsNy = 'assets/data/affirmations_ny.json';
  static const String dataZodiacForecasts = 'assets/data/zodiac_forecasts.json';
  static const String dataZodiacPushes = 'assets/data/zodiac_pushes.json';
  static const String dataPairForecasts = 'assets/data/pair_forecasts.json';
  // =========================================================================
  // 8. АУДИО-АССЕТЫ (относительно папки assets/ для AudioPlayers)
  // =========================================================================
  static const String bgmPiano = 'audio/music/bgm_piano.m4a';
  static const String bgmLofi = 'audio/music/bgm_lofi.m4a';
  static const String bgmNyWinter = 'audio/music/bgm_ny_winter.m4a';
  static const String bgmFireplace = 'audio/music/bgm_fireplace.m4a';
  static const String bgmPremHarp = 'audio/music/bgm_prem_harp.m4a';
  static const String sfxMerge = 'audio/sfx/sfx_merge.mp3';
  static const String sfxPaperStick = 'audio/sfx/sfx_paper_stick.mp3';
  static const String sfxPolaroid = 'audio/sfx/sfx_polaroid.mp3';
  static const String sfxScratch = 'audio/sfx/sfx_scratch.mp3';
  static const String sfxTap = 'audio/sfx/sfx_tap.mp3';
  static const String sfxBubble = 'audio/sfx/sfx_bubble.mp3';
}
