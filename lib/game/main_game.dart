/// Main Flame Game class for Space Shooter
/// Handles game initialization, state management, and collision detection

library;

import 'dart:ui';
import 'dart:io' show Platform;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../utils/constants.dart';
import 'entities/player.dart';
import 'entities/enemy.dart';
import 'entities/projectile.dart';
import 'components/parallax_background.dart';
import 'game_controller.dart';
import 'systems/spawn_system.dart';
import 'systems/power_up_upgrade_system.dart';

/// Game states
enum GameState { menu, playing, paused, gameOver }

/// Main game class with collision detection
class SpaceShooterGame extends FlameGame
    with
        HasCollisionDetection,
        KeyboardEvents,
        HasKeyboardHandlerComponents,
        HasGameReference,
        TapCallbacks,
        DragCallbacks {
  late Player player;
  late GameController gameController;
  late SpawnSystem spawnSystem;
  late StarfieldBackground background;

  GameState _state = GameState.menu;
  GameState get state => _state;

  /// Scale factor based on actual screen size vs base resolution
  double get scaleFactor => size.x / GameSize.baseWidth;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Set up camera with fixed resolution viewport
    camera.viewfinder.anchor = Anchor.topLeft;

    // Load power-up upgrade definitions
    await PowerUpUpgradeSystem.instance.loadDefinitions();

    // Initialize game controller
    gameController = GameController();

    // Add parallax starfield background
    background = StarfieldBackground();
    await world.add(background);

    // Initialize spawn system
    spawnSystem = SpawnSystem(game: this);

    // Register overlays - these will be replaced with actual widgets at runtime
    // The overlays are managed through the GameWidget's overlayBuilderMap

    // Show main menu on start
    showMainMenu();
  }

  /// Start a new game
  void startGame() {
    _state = GameState.playing;

    // Reset game controller (resets wave to 1, score, lives, etc.)
    gameController.reset();

    // Reset spawn system (resets wave to 1)
    spawnSystem.reset();

    // Clear existing entities except background
    world.children.whereType<Enemy>().forEach((e) => e.removeFromParent());
    world.children.whereType<Projectile>().forEach((p) => p.removeFromParent());
    world.children.whereType<Player>().forEach((p) => p.removeFromParent());

    // Create player at center bottom
    player = Player(position: Vector2(size.x / 2, size.y * 0.8));
    world.add(player);

    // Start spawning (Level 1)
    spawnSystem.setLevel(1);

    // Update overlays
    overlays.remove('MainMenu');
    overlays.remove('GameOver');
    overlays.add('HUD');
    
    // Show mobile controls on mobile devices
    if (isMobileDevice) {
      overlays.add('MobileControls');
    }
  }
  
  /// Check if running on mobile device
  bool get isMobileDevice {
    if (kIsWeb) return false; // Web is not considered mobile for controls
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (e) {
      return false;
    }
  }

  /// Show main menu
  void showMainMenu() {
    _state = GameState.menu;
    
    // Ensure engine is running (not paused)
    if (paused) {
      resumeEngine();
    }
    
    // Stop spawning
    spawnSystem.stop();
    
    // Clear all game entities except background
    world.children.whereType<Enemy>().forEach((e) => e.removeFromParent());
    world.children.whereType<Projectile>().forEach((p) => p.removeFromParent());
    world.children.whereType<Player>().forEach((p) => p.removeFromParent());
    
    // Update overlays
    overlays.remove('HUD');
    overlays.remove('PauseMenu');
    overlays.remove('GameOver');
    overlays.remove('MobileControls');
    overlays.add('MainMenu');
  }

  /// Pause the game
  void pauseGame() {
    if (_state == GameState.playing) {
      _state = GameState.paused;
      pauseEngine();
      overlays.add('PauseMenu');
    }
  }

  /// Resume the game
  void resumeGame() {
    if (_state == GameState.paused) {
      _state = GameState.playing;
      resumeEngine();
      overlays.remove('PauseMenu');
    }
  }

  /// Game over
  void gameOver() {
    _state = GameState.gameOver;
    spawnSystem.stop();
    overlays.remove('HUD');
    overlays.remove('MobileControls');
    overlays.add('GameOver');
  }

  /// Handle keyboard input (escape for pause only - movement handled by Player's KeyboardHandler)
  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    // First propagate to child components (Player's KeyboardHandler)
    final result = super.onKeyEvent(event, keysPressed);
    if (result == KeyEventResult.handled) {
      return result;
    }

    // Escape to pause/unpause (backup handler)
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      if (_state == GameState.playing) {
        pauseGame();
        return KeyEventResult.handled;
      } else if (_state == GameState.paused) {
        resumeGame();
        return KeyEventResult.handled;
      }
    }

    // Let other handlers process the event
    return KeyEventResult.ignored;
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Only update spawn system when playing
    if (_state == GameState.playing) {
      spawnSystem.update(dt);
    }
  }

  // Desktop touch/mouse controls (disabled on mobile - using dedicated mobile controls overlay)
  Vector2? _touchStartPosition;
  bool _isTouchMoving = false;
  bool _isTouchFiring = false;

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    // Only handle on desktop - mobile uses dedicated controls overlay
    if (_state == GameState.playing && !isMobileDevice) {
      _isTouchFiring = true;
      player.startFiring();
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    super.onTapUp(event);
    if (_state == GameState.playing && !isMobileDevice) {
      if (_isTouchFiring && !_isTouchMoving) {
        player.stopFiring();
        _isTouchFiring = false;
      }
    }
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    super.onTapCancel(event);
    if (_state == GameState.playing && !isMobileDevice) {
      player.stopFiring();
      _isTouchFiring = false;
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    // Only handle on desktop - mobile uses dedicated controls overlay
    if (_state == GameState.playing && !isMobileDevice) {
      _touchStartPosition = event.localPosition;
      _isTouchMoving = true;
      _isTouchFiring = false;
      player.stopFiring();
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (_state == GameState.playing && !isMobileDevice && _touchStartPosition != null) {
      final playerPos = player.position;
      final targetPos = _touchStartPosition!;
      final delta = targetPos - playerPos;
      final distance = delta.length;
      
      if (distance > 20) {
        final direction = delta.normalized();
        player.setMoveDirection(direction);
      } else {
        player.setMoveDirection(Vector2.zero());
      }
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (_state == GameState.playing && !isMobileDevice) {
      _isTouchMoving = false;
      _touchStartPosition = null;
      player.setMoveDirection(Vector2.zero());
    }
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    if (_state == GameState.playing && !isMobileDevice) {
      _isTouchMoving = false;
      _touchStartPosition = null;
      player.setMoveDirection(Vector2.zero());
    }
  }
  

  @override
  Color backgroundColor() => const Color(0xFF0A0A1A);

  /// Spawn a projectile from an entity
  void spawnProjectile({
    PowerUpLevel? visualLevel,
    required Vector2 position,
    required Vector2 velocity,
    required bool isPlayerBullet,
    int damage = 10,
  }) {
    final projectile = Projectile(
      position: position.clone(),
      velocity: velocity,
      isPlayerBullet: isPlayerBullet,
      damage: damage,
      visualLevel: visualLevel,
    );
    world.add(projectile);
  }

  /// Add score and check for level up
  void addScore(int points) {
    final reward = gameController.addScore(points);
    if (reward != null) {
      // Level Up occurred with reward!
      spawnSystem.setLevel(gameController.wave);

      // TODO: Show visual notification for reward
      // For now, the HUD will update automatically
    } else if (gameController.wave > spawnSystem.currentWave) {
      // Just a level up without specific reward (or if logic differs)
      // Note: addScore currently only returns non-null if level up happened AND reward granted.
      // If we want to detect level up without reward, we might need to change logic.
      // But for now, let's assume all level ups have rewards or we just check wave count.
    }

    // Fallback check if addScore logic changes to return null on empty reward level ups
    if (gameController.wave > spawnSystem.currentWave) {
      spawnSystem.setLevel(gameController.wave);
    }
  }

  /// Player takes damage
  void playerHit(int damage) {
    if (gameController.takeDamage(damage)) {
      // Player died
      if (gameController.lives <= 0) {
        gameOver();
      } else {
        // Respawn player
        player.respawn();
      }
    }
  }

  /// Called when wave is complete (Deprecated in Infinite Mode, but kept for logic safety if needed)
  void onWaveComplete() {
    // No-op in infinite mode. Levels change via score.
  }
}
