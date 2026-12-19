import 'dart:io';

import 'package:dino_run/models/player_data.dart';
import 'package:dino_run/models/settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  group('PlayerData', () {
    test('starts with five lives and zero score', () {
      final player = PlayerData();
      expect(player.lives, 5);
      expect(player.currentScore, 0);
      expect(player.highScore, 0);
      player.dispose();
    });

    test('accepts valid lives and rejects out-of-range updates', () {
      final player = PlayerData();
      var notifications = 0;
      player.addListener(() => notifications++);
      player.lives = 4;
      player.lives = -1;
      player.lives = 6;
      expect(player.lives, 4);
      expect(notifications, 1);
      player.lives = 0;
      expect(player.lives, 0);
      player.dispose();
    });

    test('high score survives a lower score and reopening the Hive box',
        () async {
      final directory = await Directory.systemTemp.createTemp('dino-test-');
      Hive.init(directory.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(PlayerDataAdapter());
      }
      try {
        final box = await Hive.openBox<PlayerData>('player_test');
        final player = PlayerData();
        await box.put('player', player);
        player.currentScore = 25;
        player.currentScore = 5;
        expect(player.highScore, 25);
        expect(player.currentScore, 5);
        await box.flush();
        await box.close();

        final reopened = await Hive.openBox<PlayerData>('player_test');
        expect(reopened.get('player')!.highScore, 25);
      } finally {
        await Hive.close();
        await directory.delete(recursive: true);
      }
    });
  });

  test('audio settings retain their initial choices', () {
    final defaults = Settings();
    expect(defaults.bgm, isFalse);
    expect(defaults.sfx, isFalse);
    final custom = Settings(bgm: true, sfx: false);
    expect(custom.bgm, isTrue);
    expect(custom.sfx, isFalse);
    defaults.dispose();
    custom.dispose();
  });
}
