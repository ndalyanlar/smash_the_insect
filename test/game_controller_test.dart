import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smash_the_insect/Components/Util/state.dart';
import 'package:smash_the_insect/Components/enemy.dart';
import 'package:smash_the_insect/Components/power_up.dart';
import 'package:smash_the_insect/Components/settings_service.dart';
import 'package:smash_the_insect/Components/shop_service.dart';
import 'package:smash_the_insect/game_controller.dart';

/// Reklam ve ses eklentilerinin platform kanallarını boş yanıtla taklit eder.
void _stubPlatformChannels() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const codec = StandardMethodCodec();
  for (final name in const [
    'plugins.flutter.io/google_mobile_ads',
    'xyz.luan/audioplayers',
    'xyz.luan/audioplayers.global',
  ]) {
    messenger.setMockMessageHandler(
      name,
      (_) async => codec.encodeSuccessEnvelope(null),
    );
  }
}

/// Pastanın tam üstüne (temas mesafesinde) bir düşman yerleştirir.
Future<Enemy> _spawnEnemyOnCake(GameController game) async {
  final enemy = Enemy(
    gameController: game,
    position: game.player.position.clone(),
    size: Vector2.all(50),
    sprite: Sprite(await generateImage()),
  );
  game.enemyManager.enemies.add(enemy);
  await game.enemyManager.add(enemy);
  return enemy;
}

Future<void> _flushAsync() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // Ses/müzik kapalı: testlerde gerçek ses oyuncusu oluşturulmasın.
    SharedPreferences.setMockInitialValues({
      'sound_enabled': false,
      'music_enabled': false,
    });
    await SettingsService().loadSettings();
    _stubPlatformChannels();
  });

  testWithGame<GameController>(
    'düşman-pasta teması update içinde hasar verir, render içinde vermez',
    GameController.new,
    (game) async {
      expect(game.gameState, GameState.playing);
      final enemy = await _spawnEnemyOnCake(game);

      // render() artık oyun mantığı çalıştırmamalı
      final recorder = ui.PictureRecorder();
      game.render(ui.Canvas(recorder));
      recorder.endRecording().dispose();
      expect(game.player.currentHealth, 100);

      game.update(0.016);
      expect(game.player.currentHealth, 95);
      expect(game.enemyManager.enemies, isNot(contains(enemy)));
    },
  );

  testWithGame<GameController>(
    'ödüllü reklamla devam edildiğinde skor ikinci kez coin\'e çevrilmez',
    GameController.new,
    (game) async {
      // İlk oyun sonu: 25 skor -> 2 coin
      game.score = 25;
      game.player.currentHealth = 5;
      await _spawnEnemyOnCake(game);
      game.update(0.016);
      await _flushAsync();

      expect(game.gameState, GameState.end);
      expect(await ShopService().getCoins(), 2);

      // Ödül sonrası devam: düşmanlar temizlenir, can dolar
      await _spawnEnemyOnCake(game);
      game.continueGameAfterReward();
      expect(game.gameState, GameState.playing);
      expect(game.player.currentHealth, 100);
      expect(game.enemyManager.enemies, isEmpty);

      // İkinci oyun sonu: toplam 47 skor -> toplam 4 coin (2 + 4 = 6 değil)
      game.score = 47;
      game.player.currentHealth = 5;
      await _spawnEnemyOnCake(game);
      game.update(0.016);
      await _flushAsync();

      expect(game.gameState, GameState.end);
      expect(await ShopService().getCoins(), 4);
    },
  );

  testWithGame<GameController>(
    'yeniden başlatma aktif power-up etkilerini ve nesneleri temizler',
    GameController.new,
    (game) async {
      game.activateShield();
      game.activateMultiHit();
      game.activateFreeze();
      game.activateSpeedBoost();
      final powerUp = PowerUp(
        type: PowerUpType.bomb,
        gameController: game,
        position: Vector2(100, 100),
      );
      game.powerUpManager.powerUps.add(powerUp);
      await game.powerUpManager.add(powerUp);
      await _spawnEnemyOnCake(game);
      game.score = 120;
      game.update(0.016);
      expect(game.currentLevel, greaterThan(1));

      game.restartGame();

      expect(game.shieldActive, isFalse);
      expect(game.freezeActive, isFalse);
      expect(game.scoreMultiplier, 1.0);
      expect(game.tapRadiusMultiplier, 1.0);
      expect(game.powerUpManager.powerUps, isEmpty);
      expect(game.enemyManager.enemies, isEmpty);
      expect(game.score, 0);
      expect(game.currentLevel, 1);
      expect(game.player.currentHealth, 100);
      expect(game.gameState, GameState.playing);
    },
  );
}
