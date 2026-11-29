import 'package:audio_session/audio_session.dart';
import 'package:audioplayers/audioplayers.dart' hide AVAudioSessionCategory;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'storage_service.dart';

enum BgmTrack {
  piano('audio/music/bgm_piano.m4a', 'Уютное пианино'),
  lofi('audio/music/bgm_lofi.m4a', 'Вечерний Lo-Fi'),
  nyWinter('audio/music/bgm_ny_winter.m4a', 'Зимняя сказка 2027'),
  fireplace('audio/music/bgm_fireplace.m4a', 'Треск камина'),
  premHarp('audio/music/bgm_prem_harp.m4a', 'Арфа и хрустальный дождь');

  final String assetPath;
  final String title;
  const BgmTrack(this.assetPath, this.title);
}

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _bgmPlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();

  bool _isInitialized = false;
  bool _isAdPlaying = false;
  bool _isInBackground = false;
  bool _isMutedAll = false;

  // Флаги для разблокировки звука по первому касанию в iOS Safari
  bool _hasWebUserGesture = !kIsWeb;
  bool _wantsBgmPlaying = false;

  double _musicVolume = 0.65;
  double _sfxVolume = 0.85;
  bool _isVibrationEnabled = true;
  bool _playOverUserMusic = false;
  BgmTrack _currentTrack = BgmTrack.piano;

  // Геттеры для UI подменю «Атмосфера и звук»
  double get musicVolume => _isMutedAll ? 0.0 : _musicVolume;
  double get sfxVolume => _isMutedAll ? 0.0 : _sfxVolume;
  bool get isVibrationEnabled => _isVibrationEnabled;
  bool get playOverUserMusic => _playOverUserMusic;
  bool get isMutedAll => _isMutedAll;
  BgmTrack get currentTrack => _currentTrack;

  /// Нормализует путь для AssetSource (убирает 'assets/' и добавляет 'audio/' при необходимости)
  String _normalizeAssetPath(String rawPath) {
    var path = rawPath.trim();
    if (path.startsWith('assets/')) {
      path = path.substring('assets/'.length);
    }
    if (!path.startsWith('audio/')) {
      path = 'audio/$path';
    }
    return path;
  }

  Future<void> init() async {
    if (_isInitialized) return;

    // Загружаем сохраненные настройки звука из StorageService
    final storage = StorageService();
    _musicVolume = storage.getDouble('audio_music_vol', defaultValue: 0.65);
    _sfxVolume = storage.getDouble('audio_sfx_vol', defaultValue: 0.85);
    _isVibrationEnabled = storage.getBool(
      'audio_vibration',
      defaultValue: true,
    );
    _playOverUserMusic = storage.getBool(
      'audio_over_user_music',
      defaultValue: false,
    );
    _isMutedAll = storage.getBool('audio_muted_all', defaultValue: false);

    final savedTrackName = storage.getString(
      'audio_track',
      defaultValue: BgmTrack.piano.name,
    );
    _currentTrack = BgmTrack.values.firstWhere(
      (t) => t.name == savedTrackName,
      orElse: () => BgmTrack.piano,
    );

    // Настраиваем аудио-сессию (уважение к фоновой музыке пользователя в наушниках)
    if (!kIsWeb) {
      final session = await AudioSession.instance;
      await session.configure(
        AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.ambient,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
          androidAudioAttributes: const AndroidAudioAttributes(
            contentType: AndroidAudioContentType.sonification,
            usage: AndroidAudioUsage.game,
          ),
          androidAudioFocusGainType:
              AndroidAudioFocusGainType.gainTransientMayDuck,
        ),
      );
    } else {
      // На Web / iOS Safari используем mediaPlayer для стабильного проигрывания .m4a и .mp3
      await _bgmPlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await _sfxPlayer.setPlayerMode(PlayerMode.mediaPlayer);
    }

    await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await _sfxPlayer.setReleaseMode(ReleaseMode.stop);

    _isInitialized = true;
  }

  /// Вызывается при первом касании экрана в Web / Safari для разблокировки звука
  Future<void> onUserInteraction() async {
    if (!kIsWeb) return;
    final wasLocked = !_hasWebUserGesture;
    _hasWebUserGesture = true;

    if (wasLocked &&
        _wantsBgmPlaying &&
        !_isMutedAll &&
        _musicVolume > 0.01 &&
        !_isAdPlaying &&
        !_isInBackground &&
        _bgmPlayer.state != PlayerState.playing) {
      await startBgm();
    }
  }

  /// Запуск фоновой музыки (в Web автоматически подхватывается после первого тапа)
  Future<void> startBgm([BgmTrack? track]) async {
    if (!_isInitialized) {
      await init();
    }

    if (track != null) {
      _currentTrack = track;
      await StorageService().setString('audio_track', track.name);
    }

    _wantsBgmPlaying = true;

    if (_isMutedAll ||
        _musicVolume <= 0.01 ||
        _isAdPlaying ||
        _isInBackground) {
      await _bgmPlayer.pause();
      return;
    }

    final primaryPath = _normalizeAssetPath(_currentTrack.assetPath);

    try {
      await _bgmPlayer.setVolume(_musicVolume);
      await _bgmPlayer.play(AssetSource(primaryPath));
    } catch (e) {
      // Если файл сохранен как .mp3 вместо .m4a — пробуем .mp3 автоматически
      if (primaryPath.endsWith('.m4a')) {
        final mp3Fallback =
            '${primaryPath.substring(0, primaryPath.length - 4)}.mp3';
        try {
          await _bgmPlayer.setVolume(_musicVolume);
          await _bgmPlayer.play(AssetSource(mp3Fallback));
          return;
        } catch (e2) {
          debugPrint('AudioService startBgm fallback error: $e2');
        }
      }
      debugPrint('AudioService startBgm error ($primaryPath): $e');
    }
  }

  /// Воспроизведение коротких тактильных ASMR-звуков
  Future<void> playSfx(String sfxAssetPath, {bool withHaptic = true}) async {
    if (!_isInitialized) {
      await init();
    }

    // Любой вызов SFX происходит по клику пользователя — разблокируем фоновую музыку в Safari
    if (kIsWeb && !_hasWebUserGesture) {
      onUserInteraction();
    }

    if (withHaptic && _isVibrationEnabled && !_isAdPlaying) {
      HapticFeedback.lightImpact();
    }

    if (_isMutedAll || _sfxVolume <= 0.01 || _isAdPlaying || _isInBackground) {
      return;
    }

    final normalizedPath = _normalizeAssetPath(sfxAssetPath);

    try {
      if (!kIsWeb) {
        await _sfxPlayer.stop();
      }
      await _sfxPlayer.setVolume(_sfxVolume);
      await _sfxPlayer.play(AssetSource(normalizedPath));
    } catch (e) {
      debugPrint('AudioService playSfx error ($normalizedPath): $e');
    }
  }

  /// Усиленная вибрация при слиянии высокого уровня или зарядке желания
  void triggerMediumHaptic() {
    if (_isVibrationEnabled && !_isAdPlaying) {
      HapticFeedback.mediumImpact();
    }
  }

  // =========================================================================
  // ОБЯЗАТЕЛЬНАЯ ОСТАНОВКА ЗВУКА ПРИ ПОКАЗЕ РЕКЛАМЫ И СВОРАЧИВАНИИ
  // =========================================================================

  /// Вызывать строго ПЕРЕД показом любой рекламы (Rewarded или Interstitial)
  Future<void> pauseForAd() async {
    _isAdPlaying = true;
    await _bgmPlayer.pause();
    await _sfxPlayer.stop();
  }

  /// Вызывать в коллбэках закрытия или ошибки загрузки рекламы
  Future<void> resumeAfterAd() async {
    _isAdPlaying = false;
    if (!_isInBackground && !_isMutedAll && _musicVolume > 0.01) {
      await _bgmPlayer.setVolume(_musicVolume);
      await _bgmPlayer.resume();
    }
  }

  /// Вызывается из AppLifecycleListener при сворачивании приложения
  Future<void> pauseOnBackground() async {
    _isInBackground = true;
    await _bgmPlayer.pause();
    await _sfxPlayer.stop();
  }

  /// Вызывается из AppLifecycleListener при возврате в игру
  Future<void> resumeFromBackground() async {
    _isInBackground = false;
    if (!_isAdPlaying && !_isMutedAll && _musicVolume > 0.01) {
      await _bgmPlayer.setVolume(_musicVolume);
      if (_bgmPlayer.state == PlayerState.paused) {
        await _bgmPlayer.resume();
      } else {
        await startBgm();
      }
    }
  }

  // =========================================================================
  // УПРАВЛЕНИЕ ИЗ ПОДМЕНЮ «АТМОСФЕРА И ЗВУК»
  // =========================================================================

  Future<void> setMusicVolume(double volume) async {
    _musicVolume = volume.clamp(0.0, 1.0);
    if (_musicVolume > 0.01) _isMutedAll = false;
    await StorageService().setDouble('audio_music_vol', _musicVolume);
    await StorageService().setBool('audio_muted_all', _isMutedAll);

    if (_musicVolume <= 0.01) {
      _wantsBgmPlaying = false;
      await _bgmPlayer.pause();
    } else if (!_isAdPlaying && !_isInBackground) {
      await _bgmPlayer.setVolume(_musicVolume);
      if (_bgmPlayer.state != PlayerState.playing) {
        await startBgm();
      }
    }
  }

  Future<void> setSfxVolume(double volume) async {
    _sfxVolume = volume.clamp(0.0, 1.0);
    if (_sfxVolume > 0.01) _isMutedAll = false;
    await StorageService().setDouble('audio_sfx_vol', _sfxVolume);
    await StorageService().setBool('audio_muted_all', _isMutedAll);
  }

  Future<void> setVibration(bool enabled) async {
    _isVibrationEnabled = enabled;
    await StorageService().setBool('audio_vibration', enabled);
    if (enabled) HapticFeedback.lightImpact();
  }

  Future<void> setPlayOverUserMusic(bool enabled) async {
    _playOverUserMusic = enabled;
    await StorageService().setBool('audio_over_user_music', enabled);
  }

  Future<void> toggleMuteAll() async {
    _isMutedAll = !_isMutedAll;
    await StorageService().setBool('audio_muted_all', _isMutedAll);
    if (_isMutedAll) {
      await _bgmPlayer.pause();
      await _sfxPlayer.stop();
    } else {
      await startBgm();
    }
  }
}
