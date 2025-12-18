/// Unit tests for game logic
/// Tests damage, scoring, wave spawning, and power-ups

import 'package:flutter_test/flutter_test.dart';
import 'package:space_shooter/game/game_controller.dart';
import 'package:space_shooter/utils/constants.dart';

void main() {
  group('GameController', () {
    late GameController controller;

    setUp(() {
      controller = GameController();
    });

    group('Score System', () {
      test('initial score is 0', () {
        expect(controller.score, 0);
      });

      test('addScore increases score correctly', () {
        controller.addScore(10);
        expect(controller.score, 10);

        controller.addScore(30);
        expect(controller.score, 40);
      });

      test('high score updates when score exceeds it', () {
        expect(controller.highScore, 0);

        controller.addScore(100);
        expect(controller.highScore, 100);

        controller.addScore(50);
        expect(controller.highScore, 150);
      });

      test('reset clears score but keeps high score', () {
        controller.addScore(100);
        controller.reset();

        expect(controller.score, 0);
        expect(controller.highScore, 100);
      });
    });

    group('Health System', () {
      test('initial health is max health', () {
        expect(controller.health, PlayerConfig.maxHealth);
      });

      test('takeDamage reduces health', () {
        controller.takeDamage(20);
        expect(controller.health, PlayerConfig.maxHealth - 20);
      });

      test('takeDamage returns false when player survives', () {
        final died = controller.takeDamage(20);
        expect(died, false);
      });

      test('takeDamage returns true when health reaches 0', () {
        final died = controller.takeDamage(PlayerConfig.maxHealth);
        expect(died, true);
        expect(controller.health, PlayerConfig.maxHealth); // Respawned
        expect(controller.lives, PlayerConfig.startingLives - 1);
      });

      test('heal increases health up to max', () {
        controller.takeDamage(50);
        controller.heal(30);
        expect(controller.health, PlayerConfig.maxHealth - 20);

        controller.heal(100); // Should cap at max
        expect(controller.health, PlayerConfig.maxHealth);
      });
    });

    group('Lives System', () {
      test('initial lives is starting lives', () {
        expect(controller.lives, PlayerConfig.startingLives);
      });

      test('dying decreases lives', () {
        controller.takeDamage(PlayerConfig.maxHealth);
        expect(controller.lives, PlayerConfig.startingLives - 1);
      });

      test('multiple deaths reduce lives correctly', () {
        controller.takeDamage(PlayerConfig.maxHealth);
        controller.takeDamage(PlayerConfig.maxHealth);
        expect(controller.lives, PlayerConfig.startingLives - 2);
      });
    });

    group('Power-up System', () {
      test('no power-ups initially active', () {
        expect(controller.hasSpreadShot, false);
        expect(controller.hasRapidFire, false);
        expect(controller.hasShield, false);
      });

      test('activatePowerUp enables power-up', () {
        controller.activatePowerUp(PowerUpType.spreadShot);
        expect(controller.hasSpreadShot, true);
        expect(controller.getStack(PowerUpType.spreadShot), 1);
      });

      test('power-ups stack', () {
        controller.activatePowerUp(PowerUpType.spreadShot);
        controller.activatePowerUp(PowerUpType.spreadShot);
        expect(controller.getStack(PowerUpType.spreadShot), 2);
      });

      test('shield absorbs one hit without damage', () {
        controller.activatePowerUp(PowerUpType.shield);
        expect(controller.hasShield, true);

        final initialHealth = controller.health;
        controller.takeDamage(50);

        expect(controller.health, initialHealth); // No damage taken
        expect(controller.hasShield, false); // Shield consumed (1 stack)
      });

      test('shield stack absorbs multiple hits', () {
        controller.activatePowerUp(PowerUpType.shield);
        controller.activatePowerUp(PowerUpType.shield); // Stack = 2

        final initialHealth = controller.health;
        controller.takeDamage(50); // Hit 1
        expect(controller.health, initialHealth);
        expect(controller.getStack(PowerUpType.shield), 1); // 1 left

        controller.takeDamage(50); // Hit 2
        expect(controller.health, initialHealth);
        expect(controller.hasShield, false); // Gone
      });

      test('spreadShot gives 3 bullets at stack 1', () {
        // Base = 1. Stack 1 adds 2 bullets = 3?
        // Logic: 1 + stack * 2.
        // Stack 0 (none) = 1. Stack 1 = 3.
        expect(controller.bulletCount, 1);

        controller.activatePowerUp(PowerUpType.spreadShot);
        expect(controller.bulletCount, 3);
      });

      test('rapidFire increases fire rate', () {
        expect(controller.fireRateMultiplier, 1.0);

        controller.activatePowerUp(PowerUpType.rapidFire);
        // Formula: 1.0 / (1.0 + stack * 0.2)
        // Stack 1: 1.0 / 1.2 = 0.833...
        expect(controller.fireRateMultiplier, closeTo(0.833, 0.001));
      });
    });

    group('Wave System', () {
      test('initial wave is 1', () {
        expect(controller.wave, 1);
      });

      test('score threshold triggers level up', () {
        // Threshold is 1000 per level
        controller.addScore(500);
        expect(controller.wave, 1); // Not yet

        controller.addScore(500); // Total 1000
        expect(controller.wave, 2); // Level up!

        controller.addScore(1000); // Total 2000
        expect(controller.wave, 3);
      });

      test('reset returns to wave 1', () {
        controller.addScore(2000);
        expect(controller.wave, 3);

        controller.reset();
        expect(controller.wave, 1);
      });
    });
  });

  group('DamageConfig', () {
    test('collision damage is defined', () {
      expect(DamageConfig.collisionDamage, 20);
    });

    test('explosion radius is defined', () {
      expect(DamageConfig.explosionRadius, greaterThan(0));
    });
  });
}
