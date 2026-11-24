import 'dart:io';

void main() async {
  const String gold = '#D4AF37';
  const String deepGold = '#B89225';
  const String lightGold = '#F3E5AB';
  const String espresso = '#2D241E';
  const String cream = '#F7F3EE';
  const String burgundy = '#6E2633';

  String wrapSvg(String inner) => '''
<svg xmlns="http://w3.org" viewBox="0 0 75 100" width="75" height="100" fill="none">
  <defs>
    <linearGradient id="goldGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="$lightGold"/>
      <stop offset="45%" stop-color="$gold"/>
      <stop offset="100%" stop-color="$deepGold"/>
    </linearGradient>
  </defs>
  $inner
</svg>
''';

  final Map<String, String> icons = {
    // 1. HUD РЕСУРСЫ (assets/ui/hud/)
    'assets/ui/hud/ic_energy.svg': wrapSvg('''
      <path d="M43 10L18 54H37L31 90L57 44H38L43 10Z" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.5" stroke-linejoin="round"/>
      <circle cx="54" cy="22" r="2.5" fill="$gold"/>
    '''),
    'assets/ui/hud/ic_star.svg': wrapSvg('''
      <path d="M37.5 12C37.5 34 45 43 65 50C45 57 37.5 66 37.5 88C37.5 66 30 57 10 50C30 43 37.5 34 37.5 12Z" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.2" stroke-linejoin="round"/>
      <circle cx="56" cy="24" r="2" fill="$deepGold"/>
      <circle cx="19" cy="76" r="2" fill="$deepGold"/>
    '''),
    'assets/ui/hud/ic_crystal.svg': wrapSvg('''
      <polygon points="37.5,12 58,34 52,78 37.5,88 23,78 17,34" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.3" stroke-linejoin="round"/>
      <polyline points="17,34 37.5,42 58,34" stroke="$espresso" stroke-width="1.8"/>
      <line x1="37.5" y1="12" x2="37.5" y2="88" stroke="$espresso" stroke-width="1.8"/>
    '''),

    // 2. НИЖНЯЯ НАВИГАЦИЯ (assets/ui/nav/)
    'assets/ui/nav/ic_nav_board.svg': wrapSvg('''
      <rect x="14" y="18" width="47" height="64" rx="8" fill="$cream" stroke="url(#goldGrad)" stroke-width="3.2"/>
      <rect x="21" y="26" width="15" height="20" rx="3" fill="url(#goldGrad)" opacity="0.85"/>
      <rect x="40" y="26" width="14" height="12" rx="3" stroke="$deepGold" stroke-width="2"/>
      <rect x="40" y="42" width="14" height="16" rx="3" fill="$gold" opacity="0.45"/>
      <rect x="21" y="50" width="15" height="22" rx="3" stroke="$deepGold" stroke-width="2"/>
      <circle cx="47" cy="66" r="3.5" fill="$deepGold"/>
    '''),
    'assets/ui/nav/ic_nav_merge.svg': wrapSvg('''
      <circle cx="29" cy="56" r="16" fill="url(#goldGrad)" opacity="0.85" stroke="$espresso" stroke-width="2.2"/>
      <circle cx="47" cy="44" r="16" fill="$cream" stroke="url(#goldGrad)" stroke-width="3"/>
      <path d="M47 33C47 40 49 42 55 44C49 46 47 48 47 55C47 48 45 46 39 44C45 42 47 40 47 33Z" fill="$deepGold"/>
      <circle cx="22" cy="26" r="2.5" fill="$gold"/>
    '''),
    'assets/ui/nav/ic_nav_shop.svg': wrapSvg('''
      <path d="M26 36V28C26 21.5 31 16 37.5 16C44 16 49 21.5 49 28V36" stroke="$deepGold" stroke-width="3" stroke-linecap="round"/>
      <path d="M16 36H59L55 82H20L16 36Z" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.3" stroke-linejoin="round"/>
      <path d="M37.5 48C37.5 54 39.5 56 45 58C39.5 60 37.5 62 37.5 68C37.5 62 35.5 60 30 58C35.5 56 37.5 54 37.5 48Z" fill="$cream"/>
    '''),

    // 3. НАСТРОЙКИ, РИТУАЛЫ И ШЕРИНГ (assets/ui/settings/)
    'assets/ui/settings/ic_envelope.svg': wrapSvg('''
      <rect x="11" y="24" width="53" height="52" rx="7" fill="$cream" stroke="url(#goldGrad)" stroke-width="3"/>
      <path d="M13 27L37.5 50L62 27" stroke="$deepGold" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>
      <circle cx="37.5" cy="50" r="8.5" fill="$burgundy" stroke="$gold" stroke-width="2"/>
      <circle cx="37.5" cy="50" r="3" fill="$lightGold"/>
    '''),
    'assets/ui/settings/ic_pair_forecast.svg': wrapSvg('''
      <circle cx="30" cy="50" r="17" stroke="url(#goldGrad)" stroke-width="3.2"/>
      <circle cx="45" cy="50" r="17" stroke="$deepGold" stroke-width="3.2"/>
      <path d="M37.5 22L39.5 27L44.5 29L39.5 31L37.5 36L35.5 31L30.5 29L35.5 27L37.5 22Z" fill="$gold"/>
    '''),
    'assets/ui/settings/ic_camera.svg': wrapSvg('''
      <rect x="12" y="30" width="51" height="42" rx="8" fill="$cream" stroke="url(#goldGrad)" stroke-width="3"/>
      <path d="M27 30L31 22H44L48 30" stroke="$deepGold" stroke-width="2.8" stroke-linejoin="round"/>
      <circle cx="37.5" cy="51" r="11" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2"/>
      <circle cx="53" cy="39" r="2.5" fill="$deepGold"/>
    '''),
    'assets/ui/settings/ic_gear.svg': wrapSvg('''
      <circle cx="37.5" cy="50" r="12" stroke="url(#goldGrad)" stroke-width="3.5"/>
      <path d="M37.5 22V29M37.5 71V78M14 50H21M54 50H61M21 33L26 38M49 62L54 67M54 33L49 38M26 62L21 67" stroke="$deepGold" stroke-width="3.5" stroke-linecap="round"/>
    '''),
    'assets/ui/settings/ic_lock.svg': wrapSvg('''
      <path d="M26 44V33C26 26.5 31 21 37.5 21C44 21 49 26.5 49 33V44" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round"/>
      <rect x="20" y="44" width="35" height="34" rx="7" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.2"/>
      <circle cx="37.5" cy="58" r="3.5" fill="$espresso"/>
      <line x1="37.5" y1="61" x2="37.5" y2="68" stroke="$espresso" stroke-width="2.6" stroke-linecap="round"/>
    '''),
    'assets/ui/settings/ic_music.svg': wrapSvg('''
      <path d="M30 68V30L56 23V61" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
      <circle cx="24" cy="68" r="7" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2"/>
      <circle cx="50" cy="61" r="7" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2"/>
    '''),
    'assets/ui/settings/ic_sfx.svg': wrapSvg('''
      <path d="M18 42H28L42 29V71L28 58H18V42Z" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.2" stroke-linejoin="round"/>
      <path d="M50 40C54 44 54 56 50 60" stroke="$deepGold" stroke-width="3" stroke-linecap="round"/>
      <path d="M56 33C63 40 63 60 56 67" stroke="$gold" stroke-width="2.6" stroke-linecap="round"/>
    '''),
    'assets/ui/settings/ic_mute.svg': wrapSvg('''
      <path d="M16 42H26L40 29V71L26 58H16V42Z" fill="$cream" stroke="$deepGold" stroke-width="2.5" stroke-linejoin="round"/>
      <line x1="48" y1="42" x2="62" y2="58" stroke="$burgundy" stroke-width="3.2" stroke-linecap="round"/>
      <line x1="62" y1="42" x2="48" y2="58" stroke="$burgundy" stroke-width="3.2" stroke-linecap="round"/>
    '''),
    'assets/ui/settings/ic_vibrate.svg': wrapSvg('''
      <rect x="24" y="22" width="27" height="56" rx="5" fill="$cream" stroke="url(#goldGrad)" stroke-width="3"/>
      <path d="M15 36L11 43L15 50L11 57L15 64" stroke="$deepGold" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
      <path d="M60 36L64 43L60 50L64 57L60 64" stroke="$deepGold" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
    '''),
    'assets/ui/settings/ic_vk.svg': wrapSvg('''
      <rect x="13" y="25" width="49" height="50" rx="12" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.2"/>
      <path d="M23 41H28C29.5 49 33 54 36 54V41H40.5V48.5C43.5 48 46.5 44.5 47.5 41H52C50.8 45.5 47.5 49 45.2 50.5C47.5 51.8 51.2 54.8 52.5 59H47.5C46.4 55.8 43.8 53.3 40.5 53V59H39.5C29.5 59 24.2 52.2 23 41Z" fill="$espresso"/>
    '''),
    'assets/ui/settings/ic_share_story.svg': wrapSvg('''
      <circle cx="37.5" cy="50" r="23" stroke="url(#goldGrad)" stroke-width="3.2" stroke-dasharray="6 4"/>
      <path d="M37.5 60V36M37.5 36L28 45M37.5 36L47 45" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
    '''),
    'assets/ui/settings/ic_share_wall.svg': wrapSvg('''
      <path d="M20 54V72H55V54" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
      <path d="M37.5 60V28M37.5 28L27 38M37.5 28L48 38" stroke="url(#goldGrad)" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
    '''),

    // 4. МАГАЗИН (assets/ui/shop/)
    'assets/ui/shop/ic_shop_gift_box.svg': wrapSvg('''
      <rect x="16" y="42" width="43" height="38" rx="5" fill="$cream" stroke="url(#goldGrad)" stroke-width="3"/>
      <rect x="13" y="32" width="49" height="11" rx="4" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2"/>
      <line x1="37.5" y1="32" x2="37.5" y2="80" stroke="$burgundy" stroke-width="3.5"/>
      <path d="M37.5 32C30 22 22 24 25 32H37.5ZM37.5 32C45 22 53 24 50 32H37.5Z" fill="$burgundy"/>
    '''),
    'assets/ui/shop/ic_shop_energy_pack.svg': wrapSvg('''
      <circle cx="37.5" cy="50" r="24" fill="$cream" stroke="url(#goldGrad)" stroke-width="3"/>
      <path d="M41 25L24 52H37L33 75L51 47H38L41 25Z" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.2" stroke-linejoin="round"/>
    '''),
    'assets/ui/shop/ic_shop_crystal_chest.svg': wrapSvg('''
      <path d="M16 44C16 32 25 25 37.5 25C50 25 59 32 59 44V74H16V44Z" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.4"/>
      <line x1="16" y1="48" x2="59" y2="48" stroke="$espresso" stroke-width="2.4"/>
      <rect x="32" y="42" width="11" height="13" rx="3" fill="$cream" stroke="$espresso" stroke-width="2"/>
    '''),
    'assets/ui/shop/ic_shop_vip_crown.svg': wrapSvg('''
      <path d="M14 68L18 34L30 48L37.5 26L45 48L57 34L61 68H14Z" fill="url(#goldGrad)" stroke="$espresso" stroke-width="2.4" stroke-linejoin="round"/>
      <rect x="14" y="68" width="47" height="8" rx="3" fill="$deepGold" stroke="$espresso" stroke-width="2"/>
      <circle cx="37.5" cy="21" r="3" fill="$gold"/>
    '''),

    // 5. МЕДАЛЬОН И ВСЕ 12 ЗНАКОВ ЗОДИАКА (assets/ui/zodiac/)
    'assets/ui/zodiac/ic_zodiac_medallion.svg': wrapSvg('''
      <circle cx="37.5" cy="50" r="26" fill="$cream" stroke="url(#goldGrad)" stroke-width="3.2"/>
      <circle cx="37.5" cy="50" r="21" stroke="$deepGold" stroke-width="1.2" stroke-dasharray="3 3"/>
    '''),
    'assets/ui/zodiac/z_aries.svg': wrapSvg('''
      <path d="M22 36C22 25 35 25 37.5 42V74M53 36C53 25 40 25 37.5 42" stroke="$deepGold" stroke-width="3.6" stroke-linecap="round"/>
    '''),
    'assets/ui/zodiac/z_taurus.svg': wrapSvg('''
      <circle cx="37.5" cy="58" r="15" stroke="$deepGold" stroke-width="3.5"/>
      <path d="M22 26C22 38 30 43 37.5 43C45 43 53 38 53 26" stroke="$deepGold" stroke-width="3.5" stroke-linecap="round"/>
    '''),
    'assets/ui/zodiac/z_gemini.svg': wrapSvg('''
      <path d="M22 26C31 30 44 30 53 26M22 74C31 70 44 70 53 74M31 29V71M44 29V71" stroke="$deepGold" stroke-width="3.4" stroke-linecap="round"/>
    '''),
    'assets/ui/zodiac/z_cancer.svg': wrapSvg('''
      <circle cx="27" cy="40" r="8" stroke="$deepGold" stroke-width="3.2"/>
      <path d="M27 32C42 30 52 36 55 44" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round"/>
      <circle cx="48" cy="60" r="8" stroke="$deepGold" stroke-width="3.2"/>
      <path d="M48 68C33 70 23 64 20 56" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round"/>
    '''),
    'assets/ui/zodiac/z_leo.svg': wrapSvg('''
      <circle cx="26" cy="60" r="8" stroke="$deepGold" stroke-width="3.2"/>
      <path d="M33 56C30 42 36 28 45 28C53 28 53 40 47 52C42 62 45 72 54 70" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round"/>
    '''),
    'assets/ui/zodiac/z_virgo.svg': wrapSvg('''
      <path d="M20 32V64M20 40C24 32 30 32 31 40V64M31 40C35 32 41 32 42 40V66C42 74 49 76 55 68M42 54C49 46 56 48 53 58C50 66 40 72 34 76" stroke="$deepGold" stroke-width="3.1" stroke-linecap="round" stroke-linejoin="round"/>
    '''),
    'assets/ui/zodiac/z_libra.svg': wrapSvg('''
      <line x1="18" y1="68" x2="57" y2="68" stroke="$deepGold" stroke-width="3.4" stroke-linecap="round"/>
      <path d="M18 56H28C26 46 31 38 37.5 38C44 38 49 46 47 56H57" stroke="$deepGold" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/>
    '''),
    'assets/ui/zodiac/z_scorpio.svg': wrapSvg('''
      <path d="M18 32V64M18 40C22 32 28 32 29 40V64M29 40C33 32 39 32 40 40V64C40 71 46 73 53 67L58 62M52 61H59V68" stroke="$deepGold" stroke-width="3.1" stroke-linecap="round" stroke-linejoin="round"/>
    '''),
    'assets/ui/zodiac/z_sagittarius.svg': wrapSvg('''
      <line x1="22" y1="70" x2="54" y2="28" stroke="$deepGold" stroke-width="3.5" stroke-linecap="round"/>
      <polyline points="38,28 54,28 54,44" stroke="$deepGold" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>
      <line x1="23" y1="47" x2="42" y2="62" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round"/>
    '''),
    'assets/ui/zodiac/z_capricorn.svg': wrapSvg('''
      <path d="M20 34L31 64L41 38C45 32 52 35 51 44C50 53 43 56 44 65C45 72 53 74 56 67" stroke="$deepGold" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
    '''),
    'assets/ui/zodiac/z_aquarius.svg': wrapSvg('''
      <polyline points="18,42 26,35 34,42 42,35 50,42 57,35" stroke="$deepGold" stroke-width="3.3" stroke-linecap="round" stroke-linejoin="round"/>
      <polyline points="18,60 26,53 34,60 42,53 50,60 57,53" stroke="$deepGold" stroke-width="3.3" stroke-linecap="round" stroke-linejoin="round"/>
    '''),
    'assets/ui/zodiac/z_pisces.svg': wrapSvg('''
      <path d="M23 26C32 38 32 62 23 74M52 26C43 38 43 62 52 74M18 50H57" stroke="$deepGold" stroke-width="3.4" stroke-linecap="round"/>
    '''),
  };

  for (final entry in icons.entries) {
    final file = File(entry.key);
    await file.parent.create(recursive: true);
    await file.writeAsString(entry.value);
  }

  stdout
      .writeln('Готово! Сгенерировано ${icons.length} SVG-иконок в assets/ui/');
}
