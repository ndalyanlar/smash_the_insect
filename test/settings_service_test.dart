import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smash_the_insect/Components/settings_service.dart';
import 'package:smash_the_insect/storage.utility.dart';

void main() {
  group('SettingsService', () {
    test('kayıtlı ayarları yükler', () async {
      SharedPreferences.setMockInitialValues({
        'sound_enabled': false,
        'music_enabled': false,
        'language': 'tr',
      });

      final settings = SettingsService();
      await settings.loadSettings();

      expect(settings.soundEnabled, isFalse);
      expect(settings.musicEnabled, isFalse);
      expect(settings.language, 'tr');
      expect(settings.currentLanguageName, 'Türkçe');
    });

    test('dil değişikliğini kalıcı olarak kaydeder', () async {
      SharedPreferences.setMockInitialValues({});

      final settings = SettingsService();
      await settings.setLanguage('en');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('language'), 'en');
      expect(settings.language, 'en');
    });

    test('kayıtlı dil yoksa mevcut varsayılanı korur', () async {
      SharedPreferences.setMockInitialValues({'language': 'tr'});
      final settings = SettingsService();
      await settings.loadSettings();
      expect(settings.language, 'tr');

      // Kayıt silinmiş gibi davran: dil 'en'e zorlanmamalı.
      SharedPreferences.setMockInitialValues({});
      await settings.loadSettings();
      expect(settings.language, 'tr');
    });
  });

  group('Storage', () {
    test('yalnızca daha yüksek skoru kaydeder', () async {
      SharedPreferences.setMockInitialValues({'score': 50});

      Storage.saveScore(30);
      await pumpEventQueue();
      expect(await Storage.getScore(), 50);

      Storage.saveScore(80);
      await pumpEventQueue();
      expect(await Storage.getScore(), 80);
    });
  });
}
