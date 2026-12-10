import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'settings_service.dart';

/// Oyun sesleri ve arka plan müziği.
///
/// Arka plan müziği için tek bir kalıcı [AudioPlayer] kullanılır ve tüm
/// müzik işlemleri sıraya alınır. Önceki sürümde `start` çağrısı beklenmeyen
/// bir `stop` ile yarışıyor, yeni oyuncu referansı `null`'a çekiliyor ve
/// durdurulamayan, üst üste çalan müzikler oluşabiliyordu.
class SoundManager {
  static final SettingsService _settings = SettingsService();

  static const String _musicAsset = 'audio/background_sound.wav';
  static const String _smashSound = 'smash.wav';

  static AudioPlayer? _backgroundMusicPlayer;
  static bool _musicActive = false;

  // Müzik işlemlerini sırayla çalıştırmak için zincir.
  static Future<void> _musicQueue = Future<void>.value();

  // Efekt sesleri için havuz: her dokunuşta yeni oyuncu yaratmak yerine
  // sınırlı sayıda oyuncu yeniden kullanılır.
  static Future<AudioPool>? _smashPool;

  static Future<void> _enqueue(String label, Future<void> Function() op) {
    final next = _musicQueue.then((_) => op()).catchError((Object e) {
      if (kDebugMode) {
        print('Background music $label error: $e');
      }
    });
    _musicQueue = next;
    return next;
  }

  static Future<AudioPool> _getSmashPool() {
    final existing = _smashPool;
    if (existing != null) return existing;

    final created = FlameAudio.createPool(_smashSound, maxPlayers: 4);
    _smashPool = created;
    // Havuz oluşturulamadıysa bir sonraki denemede yeniden oluştur.
    created.then((_) {}, onError: (Object _) {
      if (identical(_smashPool, created)) _smashPool = null;
    });
    return created;
  }

  static Future<void> _playEffect(double volume) async {
    if (!_settings.soundEnabled) return;
    try {
      final pool = await _getSmashPool();
      await pool.start(volume: volume);
    } catch (e) {
      if (kDebugMode) {
        print('Sound effect error: $e');
      }
    }
  }

  /// Efekt seslerini önceden yükler (ilk dokunuştaki gecikmeyi önler).
  static Future<void> preload() async {
    try {
      await _getSmashPool();
    } catch (e) {
      if (kDebugMode) {
        print('Sound preload error: $e');
      }
    }
  }

  // Düşman öldürme sesi (smash.wav)
  static Future<void> playSmashSound() => _playEffect(0.5);

  // Hasar alma sesi (smash'in daha hafif versiyonu)
  static Future<void> playDamageSound() => _playEffect(0.3);

  // Arka plan müziğini baştan başlat
  static Future<void> startBackgroundMusic() {
    return _enqueue('start', () async {
      if (!_settings.musicEnabled) return;

      final player = _backgroundMusicPlayer ??= AudioPlayer();
      await player.stop();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(0.4);
      await player.play(AssetSource(_musicAsset));
      _musicActive = true;
    });
  }

  // Arka plan müziğini durdur
  static Future<void> stopBackgroundMusic() {
    return _enqueue('stop', () async {
      _musicActive = false;
      await _backgroundMusicPlayer?.stop();
    });
  }

  // Arka plan müziğini duraklat
  static Future<void> pauseBackgroundMusic() {
    return _enqueue('pause', () async {
      final player = _backgroundMusicPlayer;
      if (player != null && player.state == PlayerState.playing) {
        await player.pause();
      }
    });
  }

  // Arka plan müziğini devam ettir (çalmıyorsa başlat)
  static Future<void> resumeBackgroundMusic() {
    return _enqueue('resume', () async {
      if (!_settings.musicEnabled) return;

      final player = _backgroundMusicPlayer;
      if (player != null && player.state == PlayerState.paused) {
        await player.resume();
        _musicActive = true;
      } else if (player == null || player.state != PlayerState.playing) {
        final p = _backgroundMusicPlayer ??= AudioPlayer();
        await p.setReleaseMode(ReleaseMode.loop);
        await p.setVolume(0.4);
        await p.play(AssetSource(_musicAsset));
        _musicActive = true;
      }
    });
  }

  // Ayarlar değiştiğinde müziği güncelle
  static Future<void> updateMusicSettings() {
    if (!_settings.musicEnabled) {
      return stopBackgroundMusic();
    }
    return resumeBackgroundMusic();
  }

  // Müzik durumunu kontrol et
  static bool get isMusicPlaying => _musicActive;

  // Ayarları yükle (başlangıç için)
  static Future<void> loadSettings() async {
    await _settings.loadSettings();
  }
}
