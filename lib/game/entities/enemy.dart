/// Enemy entities with multiple types and AI behaviors
/// Includes Scout, Interceptor, and Mothership with distinct patterns

library;

import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../utils/constants.dart';
import '../main_game.dart';
import 'player.dart';
import 'loot.dart';
import '../systems/audio_system.dart';

/// Enemy state machine states
enum EnemyState { spawning, active, dying, dead, bossIntro }

/// Movement pattern types
enum MovementPattern { patrol, sineWave, homing, diveBomber }

/// Enemy type enumeration
enum EnemyType { scout, interceptor, mothership }

/// Base enemy class with state machine and movement patterns
class Enemy extends PositionComponent
    with HasGameReference<SpaceShooterGame>, CollisionCallbacks {
  final EnemyType type;
  final MovementPattern pattern;
  final int level;
  final int tier;
  final EnemyModifier modifier;
  final Color tint;

  int _health;
  final int _maxHealth;
  final double _speed;
  final int _points;
  EnemyState _state = EnemyState.spawning;
  
  // Getters for HUD and external access
  int get health => _health;
  int get maxHealth => _maxHealth;
  EnemyState get state => _state;

  // Movement pattern state
  double _patternTime = 0;
  double _sinePhase = 0;
  double _homingDelay = PatternConfig.homingDelay;
  bool _isDiving = false;
  double _diveTimer = 0;
  Vector2 _startPosition = Vector2.zero();

  // Firing (for interceptor)
  double _fireCooldown = 0;
  final double _fireRate;
  final bool _canFire;

  // Spawning state
  double _spawnTimer = 0.5;
  
  // Boss introduction state
  double _bossIntroTimer = 0;
  bool _bossIntroComplete = false;

  Enemy({
    required Vector2 position,
    required this.type,
    this.level = 0,
    this.tier = 0,
    this.modifier = EnemyModifier.none,
    this.pattern = MovementPattern.sineWave,
  }) : tint = modifier != EnemyModifier.none
           ? ModifierConfig.colors[modifier]!
           : EnemyProgressionConfig.tierColors[tier.clamp(
               0,
               EnemyProgressionConfig.tierColors.length - 1,
             )],
       _health =
           (_getBaseHealthForType(type) *
                   (1 + level * EnemyProgressionConfig.hpPerLevel) *
                   // Use fixed value since we removed generic tierHpMultipliers from constants
                   // Or re-calculate based on simple formula if needed.
                   // Actually, let's just use (1 + tier * 0.5) as a simple generic or
                   // we should have kept the constant.
                   // FIX: I accidentally removed `tierHpMultipliers` in previous edit.
                   // Let's hardcode a safeguard for now or restore it.
                   // Using simple multipliers: 1.0, 1.3, 1.8, 3.0
                   ([1.0, 1.3, 1.8, 3.0][tier.clamp(0, 3)]) *
                   (ModifierConfig.hpMultipliers[modifier] ?? 1.0))
               .round(),
       _maxHealth =
           (_getBaseHealthForType(type) *
                   (1 + level * EnemyProgressionConfig.hpPerLevel) *
                   ([1.0, 1.3, 1.8, 3.0][tier.clamp(0, 3)]) *
                   (ModifierConfig.hpMultipliers[modifier] ?? 1.0))
               .round(),
       _speed =
           _getBaseSpeedForType(type) *
           (1 + level * EnemyProgressionConfig.speedPerLevel) *
           EnemyProgressionConfig.tierSpeedMultipliers[tier.clamp(0, 3)] *
           (ModifierConfig.speedMultipliers[modifier] ?? 1.0),
       _points = _getPointsForType(type) * (tier + 1),
       _fireRate = type == EnemyType.interceptor
           ? EnemyConfig.interceptorFireRate
           : modifier == EnemyModifier.boss
           ? 2.0 // Bosses fire every 2 seconds
           : 999,
       _canFire = type == EnemyType.interceptor || modifier == EnemyModifier.boss,
       super(
         position: position,
         size: Vector2.all(_getSizeForType(type)),
         anchor: Anchor.center,
       ) {
    _startPosition = position.clone();
    _sinePhase = Random().nextDouble() * 3.14159 * 2;
  }

  static int _getBaseHealthForType(EnemyType type) {
    switch (type) {
      case EnemyType.scout:
        return EnemyConfig.scoutHp;
      case EnemyType.interceptor:
        return EnemyConfig.interceptorHp;
      case EnemyType.mothership:
        return EnemyConfig.mothershipHp;
    }
  }

  static double _getBaseSpeedForType(EnemyType type) {
    switch (type) {
      case EnemyType.scout:
        return EnemyConfig.scoutSpeed;
      case EnemyType.interceptor:
        return EnemyConfig.interceptorSpeed;
      case EnemyType.mothership:
        return EnemyConfig.mothershipSpeed;
    }
  }

  static int _getPointsForType(EnemyType type) {
    switch (type) {
      case EnemyType.scout:
        return EnemyConfig.scoutPoints;
      case EnemyType.interceptor:
        return EnemyConfig.interceptorPoints;
      case EnemyType.mothership:
        return EnemyConfig.mothershipPoints;
    }
  }

  static double _getSizeForType(EnemyType type) {
    switch (type) {
      case EnemyType.scout:
        return EnemyConfig.scoutSize;
      case EnemyType.interceptor:
        return EnemyConfig.interceptorSize;
      case EnemyType.mothership:
        return EnemyConfig.mothershipSize;
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Add hitbox based on size
    add(
      CircleHitbox(
        radius: size.x / 2 * 0.8,
        position: size / 2,
        anchor: Anchor.center,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);

    switch (_state) {
      case EnemyState.spawning:
        _updateSpawning(dt);
        break;
      case EnemyState.bossIntro:
        _updateBossIntro(dt);
        break;
      case EnemyState.active:
        _updateActive(dt);
        break;
      case EnemyState.dying:
        _updateDying(dt);
        break;
      case EnemyState.dead:
        removeFromParent();
        break;
    }
  }

  void _updateSpawning(double dt) {
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      // If this is a boss, go to boss intro instead of active
      if (modifier == EnemyModifier.boss) {
        _state = EnemyState.bossIntro;
        _bossIntroTimer = 3.0; // 3 second introduction
      } else {
        _state = EnemyState.active;
      }
    }
  }
  
  /// Boss introduction phase - boss stays at top and doesn't attack
  void _updateBossIntro(double dt) {
    _bossIntroTimer -= dt;
    
    // Move boss to introduction position (top center, but visible)
    final targetY = game.size.y * 0.15; // 15% from top
    final currentY = position.y;
    
    if (currentY < targetY) {
      // Move down slowly to introduction position
      position.y += 50 * dt; // Slow movement
      if (position.y > targetY) {
        position.y = targetY;
      }
    }
    
    // Keep boss centered horizontally
    position.x = game.size.x / 2;
    
    // After intro timer, become active
    if (_bossIntroTimer <= 0 && !_bossIntroComplete) {
      _bossIntroComplete = true;
      _state = EnemyState.active;
      game.gameController.showAlert("BOSS ENGAGED!");
    }
  }

  void _updateActive(double dt) {
    _patternTime += dt;

    // Update movement based on pattern
    switch (pattern) {
      case MovementPattern.patrol:
        _updatePatrol(dt);
        break;
      case MovementPattern.sineWave:
        _updateSineWave(dt);
        break;
      case MovementPattern.homing:
        _updateHoming(dt);
        break;
      case MovementPattern.diveBomber:
        _updateDiveBomber(dt);
        break;
    }

    // Firing logic for interceptor (bosses don't fire during intro)
    if (_canFire && modifier != EnemyModifier.boss) {
      _fireCooldown -= dt;
      if (_fireCooldown <= 0) {
        _fire();
        _fireCooldown = _fireRate;
      }
    }
    
    // Boss firing logic (only after intro)
    if (modifier == EnemyModifier.boss && _bossIntroComplete) {
      _fireCooldown -= dt;
      if (_fireCooldown <= 0) {
        _fire();
        _fireCooldown = _fireRate * 1.5; // Bosses fire slower
      }
    }

    // Remove if off screen (bottom)
    if (position.y > game.size.y + size.y) {
      removeFromParent();
    }
  }

  /// Patrol pattern - straight down with bouncing X
  /// For bosses, this is modified to be less aggressive
  void _updatePatrol(double dt) {
    // Bosses move slower and stay at a safe distance
    if (modifier == EnemyModifier.boss) {
      // Bosses stay in upper portion of screen, don't rush player
      final maxBossY = game.size.y * 0.4; // Stay in top 40% of screen
      
      if (position.y < maxBossY) {
        // Move down slowly
        position.y += _speed * 0.3 * dt; // 30% of normal speed
      } else {
        // Stop at max position
        position.y = maxBossY;
      }
      
      // Horizontal movement for bosses (patrol left/right)
      position.x += sin(_patternTime * 0.3) * 40 * dt;
      
      // Keep boss on screen
      if (position.x < size.x / 2) {
        position.x = size.x / 2;
      } else if (position.x > game.size.x - size.x / 2) {
        position.x = game.size.x - size.x / 2;
      }
    } else {
      // Normal enemies move down normally
      position.y += _speed * dt;

      // Slowly drift X
      position.x += sin(_patternTime * 0.5) * 30 * dt;

      // Bounce off screen edges
      if (position.x < size.x / 2) {
        position.x = size.x / 2;
      } else if (position.x > game.size.x - size.x / 2) {
        position.x = game.size.x - size.x / 2;
      }
    }
  }

  /// Sine wave pattern
  void _updateSineWave(double dt) {
    position.y += _speed * dt;
    position.x =
        _startPosition.x +
        PatternConfig.sineAmplitude *
            sin(
              _patternTime * PatternConfig.sineFrequency * _speed + _sinePhase,
            );

    // Clamp to screen
    position.x = position.x.clamp(size.x / 2, game.size.x - size.x / 2);
  }

  /// Homing pattern - follows player after delay
  void _updateHoming(double dt) {
    if (_homingDelay > 0) {
      _homingDelay -= dt;
      position.y += _speed * 0.5 * dt;
      return;
    }

    // Calculate direction to player
    final playerPos = game.player.position;
    final direction = (playerPos - position).normalized();

    // Move towards player with turn rate limit
    position.add(direction * _speed * dt);
  }

  /// Dive bomber pattern
  void _updateDiveBomber(double dt) {
    if (!_isDiving) {
      // Cruise at top
      position.y += _speed * 0.3 * dt;
      position.x += sin(_patternTime) * 50 * dt;

      // Check if player is below and within X range
      final playerX = game.player.position.x;
      if ((position.x - playerX).abs() < PatternConfig.diveTriggerDistance) {
        _isDiving = true;
        _diveTimer = PatternConfig.diveDuration;
      }
    } else {
      // Diving
      position.y += PatternConfig.diveSpeed * dt;
      _diveTimer -= dt;

      if (_diveTimer <= 0) {
        // Retreat
        _isDiving = false;
      }
    }
  }

  void _updateDying(double dt) {
    // Death animation timer
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _state = EnemyState.dead;
    }
  }

  /// Fire a projectile at the player
  void _fire() {
    final playerPos = game.player.position;
    final direction = (playerPos - position).normalized();
    final velocity = direction * ProjectileConfig.enemyBulletSpeed;

    game.spawnProjectile(
      position: position.clone()..y += size.y / 2,
      velocity: velocity,
      isPlayerBullet: false,
      damage: DamageConfig.collisionDamage ~/ 2,
    );
  }

  /// Take damage from projectile
  void takeDamage(int damage) {
    // Ignore damage if already dying or dead
    if (_state == EnemyState.dying || _state == EnemyState.dead) return;

    _health -= damage;
    if (_health <= 0) {
      _die();
    }
  }

  /// Enemy dies
  void _die() {
    _state = EnemyState.dying;
    _spawnTimer = 0.5; // Death animation duration

    // Add score
    game.addScore(_points);

    // Notify spawn system
    game.spawnSystem.onEnemyKilled();
    
    // If this is a boss, notify spawn system
    if (modifier == EnemyModifier.boss) {
      game.spawnSystem.onBossDefeated();
    }

    AudioSystem().playSfx(SoundEffect.explosion);

    // Drop Loot
    if (type == EnemyType.mothership || modifier == EnemyModifier.boss) {
      _dropBossLoot();
    } else {
      _dropLoot();
    }
  }

  /// Guaranteed Loot Drop: Power-Up or Gold
  void _dropLoot() {
    final random = Random();
    final wave = game.gameController.wave;

    // 1. Calculate Power-Up Chance (Scaling)
    // Formula: Base + (Wave * Multiplier) -> Capped at Max
    double powerUpChance =
        LootConfig.basePowerUpChance +
        (wave * LootConfig.powerUpChanceMultiplier);
    powerUpChance = min(powerUpChance, LootConfig.maxPowerUpChance);

    // 2. Select Drop Type
    if (random.nextDouble() < powerUpChance) {
      // Drop Random PowerUp
      _spawnPowerUp();
    } else {
      // Drop Gold (Fallback)
      _spawnGold();
    }
  }

  /// Boss Loot: Loot Explosion (Multiple Items)
  void _dropBossLoot() {
    final random = Random();

    // 1. Drop Large Gold Amount
    _spawnGold(amount: LootConfig.bossGoldReward);

    // 2. Drop Multiple Power-Ups
    final count =
        LootConfig.bossMinPowerUps +
        random.nextInt(
          LootConfig.bossMaxPowerUps - LootConfig.bossMinPowerUps + 1,
        );

    for (int i = 0; i < count; i++) {
      _spawnPowerUp(velocityScale: 2.0); // Explosive velocity
    }
  }

  void _spawnGold({int? amount}) {
    final random = Random();
    final value =
        amount ??
        (LootConfig.goldMin +
            random.nextInt(LootConfig.goldMax - LootConfig.goldMin));

    game.world.add(
      Loot(position: position.clone(), lootType: LootType.gold, value: value),
    );
  }

  void _spawnPowerUp({double velocityScale = 1.0}) {
    final random = Random();
    final types = PowerUpType.values.toList();
    final type = types[random.nextInt(types.length)];

    game.world.add(
      Loot(
        position: position.clone(),
        lootType: LootType.powerUp,
        powerUpType: type,
      ),
    );
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);

    // Bosses don't cause collision damage during intro
    if (other is Player && _state == EnemyState.active && 
        !(modifier == EnemyModifier.boss && !_bossIntroComplete)) {
      // Collision damage to player
      other.takeDamage(DamageConfig.collisionDamage);

      // Take some damage too
      takeDamage(_maxHealth ~/ 3);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Calculate alpha for spawning/dying fade effects
    final alpha = _state == EnemyState.spawning
        ? (1 - _spawnTimer / 0.5)
        : _state == EnemyState.bossIntro
        ? (0.7 + sin(_patternTime * 8) * 0.3) // Pulsing effect during intro
        : _state == EnemyState.dying
        ? 1.0 // Full alpha for explosion (we handle fade internally)
        : 1.0;

    // Skip if invisible
    if (alpha <= 0) return;

    // Apply scaling for death effect
    final scale = _state == EnemyState.dying ? 1.0 + (1 - alpha) * 0.5 : 1.0;

    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.scale(scale);
    canvas.translate(-size.x / 2, -size.y / 2);

    // Draw based on enemy type
    if (_state == EnemyState.dying) {
      _drawExplosion(canvas, 1.0 - (_spawnTimer / 0.5)); // Progress 0.0 -> 1.0
    } else if (_state == EnemyState.bossIntro) {
      // Draw boss with intro effect (pulsing/glowing)
      switch (type) {
        case EnemyType.mothership:
          _drawMothership(canvas, alpha);
          break;
        default:
          _drawScout(canvas, alpha);
          break;
      }
    } else {
      switch (type) {
        case EnemyType.scout:
          _drawScout(canvas, alpha);
          break;
        case EnemyType.interceptor:
          _drawInterceptor(canvas, alpha);
          break;
        case EnemyType.mothership:
          _drawMothership(canvas, alpha);
          break;
      }
    }

    // Health bar for damaged enemies or bosses
    if ((_health < _maxHealth || modifier == EnemyModifier.boss) && _state == EnemyState.active) {
      _drawHealthBar(canvas);
    }
    
    // Boss visual enhancements
    if (modifier == EnemyModifier.boss && _state == EnemyState.active) {
      _drawBossAura(canvas);
    }

    canvas.restore();
  }
  
  /// Draw boss aura and visual enhancements
  void _drawBossAura(Canvas canvas) {
    final bossTier = (level ~/ 10).clamp(1, 5);
    final healthPercent = _health / _maxHealth;
    
    // Tier-based aura intensity
    final baseGlow = 20.0;
    final tierGlow = baseGlow + (bossTier * 5.0);
    final baseAlpha = 0.4;
    final tierAlpha = (baseAlpha + bossTier * 0.1).clamp(0.0, 0.8);
    
    // Multi-frequency pulsing for organic motion
    final pulse1 = 1.0 + sin(_patternTime * 6) * 0.1;
    final pulse2 = 1.0 + sin(_patternTime * 3) * 0.05;
    final pulse = (pulse1 + pulse2) / 2;
    
    // Health-based color cycling
    Color phaseColor;
    if (healthPercent > 0.75) {
      phaseColor = Colors.cyan;
    } else if (healthPercent > 0.5) {
      phaseColor = Color.lerp(Colors.cyan, Colors.yellow, (0.75 - healthPercent) * 4)!;
    } else if (healthPercent > 0.25) {
      phaseColor = Color.lerp(Colors.yellow, Colors.orange, (0.5 - healthPercent) * 4)!;
    } else {
      phaseColor = Color.lerp(Colors.orange, Colors.purple, (0.25 - healthPercent) * 4)!;
    }
    
    // Layered rotating aura rings
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    
    // Inner ring (rotates faster)
    final innerRotation = _patternTime * 2;
    canvas.rotate(innerRotation);
    final innerGlow = Paint()
      ..color = phaseColor.withValues(alpha: tierAlpha * pulse)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, tierGlow)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (3 + bossTier).toDouble();
    canvas.drawCircle(
      Offset.zero,
      size.x * 0.5 * pulse,
      innerGlow,
    );
    canvas.rotate(-innerRotation);
    
    // Middle ring (rotates slower)
    if (bossTier >= 2) {
      final middleRotation = _patternTime * -1.5;
      canvas.rotate(middleRotation);
      final middleGlow = Paint()
        ..color = phaseColor.withValues(alpha: tierAlpha * 0.7 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, tierGlow * 1.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawCircle(
        Offset.zero,
        size.x * 0.65 * pulse,
        middleGlow,
      );
      canvas.rotate(-middleRotation);
    }
    
    // Outer ring (rotates slowest)
    if (bossTier >= 3) {
      final outerRotation = _patternTime * 1.0;
      canvas.rotate(outerRotation);
      final outerGlow = Paint()
        ..color = phaseColor.withValues(alpha: tierAlpha * 0.5 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, tierGlow * 1.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(
        Offset.zero,
        size.x * 0.8 * pulse,
        outerGlow,
      );
      canvas.rotate(-outerRotation);
    }
    
    // Particle sparks around aura (for tier 3+)
    if (bossTier >= 3) {
      final sparkCount = 12;
      final sparkPaint = Paint()
        ..color = phaseColor.withValues(alpha: 0.6)
        ..style = PaintingStyle.fill;
      
      for (int i = 0; i < sparkCount; i++) {
        final angle = (i * 3.14159 * 2 / sparkCount) + _patternTime * 3;
        final radius = size.x * 0.7 + sin(_patternTime * 5 + i) * 5;
        final sparkX = cos(angle) * radius;
        final sparkY = sin(angle) * radius;
        final sparkSize = 2.0 + sin(_patternTime * 8 + i) * 1.0;
        canvas.drawCircle(Offset(sparkX, sparkY), sparkSize, sparkPaint);
      }
    }
    
    canvas.restore();
    
    // Phase-based background glow
    final phasePaint = Paint()
      ..color = phaseColor.withValues(alpha: (1.0 - healthPercent) * 0.3)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 20 + (1.0 - healthPercent) * 10);
    canvas.drawCircle(
      Offset(size.x / 2, size.y / 2),
      size.x * 0.5,
      phasePaint,
    );
  }

  void _drawExplosion(Canvas canvas, double progress) {
    // Progress: 0.0 (Start) -> 1.0 (End)

    final maxRadius = size.x * 1.5;
    final center = Offset(size.x / 2, size.y / 2);

    // Enhanced color fade sequence: Yellow -> Orange -> Red -> Dark
    Color explosionColor;
    if (progress < 0.33) {
      explosionColor = Color.lerp(Colors.yellowAccent, Colors.orange, progress * 3)!;
    } else if (progress < 0.66) {
      explosionColor = Color.lerp(Colors.orange, Colors.redAccent, (progress - 0.33) * 3)!;
    } else {
      explosionColor = Color.lerp(Colors.redAccent, Colors.black, (progress - 0.66) * 3)!;
    }

    // Shockwave (White -> Yellow -> Orange -> Transparent)
    if (progress < 0.6) {
      final shockwaveAlpha = (1.0 - progress / 0.6).clamp(0.0, 1.0);
      final shockwavePaint = Paint()
        ..color = Colors.white.withValues(alpha: shockwaveAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * shockwaveAlpha;
      canvas.drawCircle(
        center,
        maxRadius * progress * 1.2,
        shockwavePaint,
      );
    }

    // Core with gradient fade
    final corePaint = Paint()
      ..color = explosionColor.withValues(alpha: (1.0 - progress).clamp(0.0, 1.0));
    canvas.drawCircle(
      center,
      size.x * 0.5 * (1.0 - progress),
      corePaint,
    );

    // Rotating debris particles with varying sizes and speeds
    final debrisCount = 12;
    for (int i = 0; i < debrisCount; i++) {
      // Rotating angle with individual rotation speed
      final baseAngle = i * 3.14159 * 2 / debrisCount;
      final rotationSpeed = 3.0 + (i % 3) * 2.0; // Varying speeds
      final angle = baseAngle + _patternTime * rotationSpeed;
      
      // Varying distance with randomization
      final distVariation = 0.7 + 0.3 * sin(i * 7);
      final dist = maxRadius * progress * distVariation;
      
      final dx = center.dx + cos(angle) * dist;
      final dy = center.dy + sin(angle) * dist;
      
      // Varying particle size
      final particleSize = (3.0 + sin(i * 5) * 2.0) * (1.0 - progress);
      final particleAlpha = (1.0 - progress).clamp(0.0, 1.0);
      
      final debrisPaint = Paint()
        ..color = explosionColor.withValues(alpha: particleAlpha);
      canvas.drawCircle(Offset(dx, dy), particleSize, debrisPaint);
    }
    
    // Small sparks flying outward (additional detail)
    final sparkCount = 20;
    for (int i = 0; i < sparkCount; i++) {
      final sparkAngle = (i * 3.14159 * 2 / sparkCount) + _patternTime * 8;
      final sparkDist = maxRadius * progress * (0.5 + (i % 3) * 0.2);
      final sparkX = center.dx + cos(sparkAngle) * sparkDist;
      final sparkY = center.dy + sin(sparkAngle) * sparkDist;
      
      final sparkSize = 1.0 + sin(i * 3) * 0.5;
      final sparkAlpha = (1.0 - progress * 1.5).clamp(0.0, 1.0);
      
      final sparkPaint = Paint()
        ..color = Colors.yellow.withValues(alpha: sparkAlpha);
      canvas.drawCircle(Offset(sparkX, sparkY), sparkSize, sparkPaint);
    }
  }

  // --- Custom Drawing Methods ---

  void _drawScout(Canvas canvas, double alpha) {
    final sx = size.x;
    final sy = size.y;

    // Bio-Scout: Insectoid Beetle

    // Legs (twitching)
    final legPaint = Paint()
      ..color = Color(0xFF4E342E).withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final legTwitch = sin(_patternTime * 20) * 2;

    for (int i = 0; i < 3; i++) {
      double yOff = sy * 0.4 + i * sy * 0.15;
      canvas.drawLine(
        Offset(sx * 0.5, yOff),
        Offset(sx * 0, yOff - 5 + (i % 2 == 0 ? legTwitch : -legTwitch)),
        legPaint,
      );
      canvas.drawLine(
        Offset(sx * 0.5, yOff),
        Offset(sx * 1.0, yOff - 5 + (i % 2 == 0 ? -legTwitch : legTwitch)),
        legPaint,
      );
    }

    // Mandibles
    final mandiblePath = Path()
      ..moveTo(sx * 0.35, sy * 0.2)
      ..quadraticBezierTo(sx * 0.3, sy * 0.05, sx * 0.45, sy * 0.15)
      ..moveTo(sx * 0.65, sy * 0.2)
      ..quadraticBezierTo(sx * 0.7, sy * 0.05, sx * 0.55, sy * 0.15);
    canvas.drawPath(
      mandiblePath,
      Paint()
        ..color = Color(0xFF3E2723).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Carapace (Tinted)
    final carapacePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          tint.withValues(alpha: alpha),
          Color(0xFF263238).withValues(alpha: alpha),
        ],
        center: Alignment(0, -0.5),
        radius: 0.8,
      ).createShader(Rect.fromLTWH(0, 0, sx, sy));

    final carapacePath = Path()
      ..moveTo(sx * 0.5, sy * 0.15) // Head
      ..cubicTo(
        sx * 0.9,
        sy * 0.2,
        sx * 0.95,
        sy * 0.6,
        sx * 0.5,
        sy * 0.95,
      ) // R Side
      ..cubicTo(
        sx * 0.05,
        sy * 0.6,
        sx * 0.1,
        sy * 0.2,
        sx * 0.5,
        sy * 0.15,
      ); // L Side
    canvas.drawPath(carapacePath, carapacePaint);

    // Stripe Pattern
    final stripePaint = Paint()
      ..color = Colors.black.withValues(alpha: alpha * 0.3);
    canvas.drawOval(
      Rect.fromLTWH(sx * 0.3, sy * 0.4, sx * 0.4, sy * 0.1),
      stripePaint,
    );
    canvas.drawOval(
      Rect.fromLTWH(sx * 0.35, sy * 0.6, sx * 0.3, sy * 0.1),
      stripePaint,
    );

    // Enhanced Eyes with player tracking and flickering glow
    final eyeBaseColor = Colors.yellowAccent;
    final eyeGlowPaint = Paint()
      ..color = eyeBaseColor.withValues(alpha: alpha * (0.6 + sin(_patternTime * 6) * 0.2))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2);
    final eyePaint = Paint()
      ..color = eyeBaseColor.withValues(alpha: alpha);
    final pupilPaint = Paint()..color = Colors.black.withValues(alpha: alpha);
    
    void drawScoutEye(double x, double y, double r) {
      // Eye glow
      canvas.drawCircle(Offset(x, y), r + 1, eyeGlowPaint);
      // Eye base
      canvas.drawCircle(Offset(x, y), r, eyePaint);
      // Pupil tracks player
      final playerPos = game.player.position;
      final eyePos = Vector2(x, y);
      final direction = (playerPos - eyePos).normalized();
      final trackDistance = (r / 2).clamp(0.0, r * 0.3);
      final pupilOffset = Offset(direction.x * trackDistance, direction.y * trackDistance);
      canvas.drawCircle(Offset(x, y) + pupilOffset, r / 2.5, pupilPaint);
    }
    
    drawScoutEye(sx * 0.35, sy * 0.25, 3);
    drawScoutEye(sx * 0.65, sy * 0.25, 3);
  }

  void _drawInterceptor(Canvas canvas, double alpha) {
    final sx = size.x;
    final sy = size.y;

    // Void-Stalker: Asymmetrical Hunter (Obsidian Shard)

    // Enhanced multi-frequency breathing effect
    final breath = 1.0 + sin(_patternTime * 4) * 0.02 + sin(_patternTime * 7) * 0.01;
    canvas.save();
    canvas.translate(sx / 2, sy / 2);
    canvas.scale(breath, breath);
    canvas.translate(-sx / 2, -sy / 2);

    // 1. Enhanced Trail / Energy Bleed with flickering particles
    final exhaustPath = Path();
    exhaustPath.moveTo(sx * 0.4, sy * 0.8);
    exhaustPath.lineTo(
      sx * 0.5,
      sy * 1.3 + sin(_patternTime * 20) * 10 + sin(_patternTime * 35) * 5,
    ); // Multi-frequency flicker
    exhaustPath.lineTo(sx * 0.6, sy * 0.8);

    final exhaustPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          tint.withValues(alpha: alpha),
          tint.withValues(alpha: alpha * 0.5),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, sy * 0.8, sx, sy * 0.5));

    canvas.drawPath(exhaustPath, exhaustPaint);
    
    // Fading spark particles behind wings
    final sparkCount = 6;
    for (int i = 0; i < sparkCount; i++) {
      final sparkY = sy * 0.9 + i * 8.0;
      final sparkX = sx * 0.5 + sin(_patternTime * (15 + i * 3)) * (sx * 0.15);
      final sparkAlpha = (1.0 - i / sparkCount) * alpha * 0.6;
      final sparkSize = 2.0 + sin(_patternTime * 10 + i) * 1.0;
      
      final sparkPaint = Paint()
        ..color = tint.withValues(alpha: sparkAlpha);
      canvas.drawCircle(Offset(sparkX, sparkY), sparkSize, sparkPaint);
    }

    // 2. Main Body: Asymmetrical Shard
    // Large "Wing" on Right, Stabilizer on Left
    final bodyPath = Path();
    bodyPath.moveTo(sx * 0.5, sy * 1.0); // Tail
    bodyPath.lineTo(sx * 0.9, sy * 0.4); // Right Wing Tip (Long)
    bodyPath.lineTo(sx * 0.6, sy * 0.2); // Right Shoulder
    bodyPath.lineTo(sx * 0.5, sy * 0.0); // Nose
    bodyPath.lineTo(sx * 0.35, sy * 0.3); // Left Shoulder
    bodyPath.lineTo(sx * 0.2, sy * 0.6); // Left Stabilizer (Short)
    bodyPath.close();

    // Glossy Chitin Texture
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF303030).withValues(alpha: alpha), // Dark Grey
          Color(0xFF101010).withValues(alpha: alpha), // Black
        ],
      ).createShader(Rect.fromLTWH(0, 0, sx, sy));

    canvas.drawPath(bodyPath, bodyPaint);

    // 3. Energy Veins (Glowing cracks)
    final veinPaint = Paint()
      ..color = tint.withValues(alpha: alpha * 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // Vein pattern
    final veinPath = Path();
    veinPath.moveTo(sx * 0.5, sy * 0.1);
    veinPath.lineTo(sx * 0.6, sy * 0.3);
    veinPath.lineTo(sx * 0.8, sy * 0.4); // To Wing
    veinPath.moveTo(sx * 0.6, sy * 0.3);
    veinPath.lineTo(sx * 0.5, sy * 0.6); // Down spine

    canvas.drawPath(veinPath, veinPaint);

    // 4. Rim Light (Edge Highlight)
    // Simulates light catching the sharp edges
    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: alpha * 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawPath(bodyPath, rimPaint);

    // Tier Evolution: Asymmetrical Extra Spikes, Horns, and Appendages
    if (tier >= 1) {
      // Forward spike
      final spikePath = Path();
      spikePath.moveTo(sx * 0.9, sy * 0.4);
      spikePath.lineTo(sx * 1.0, sy * 0.2); // Extra forward spike
      spikePath.lineTo(sx * 0.85, sy * 0.35);
      spikePath.close();
      
      final spikePaint = Paint()
        ..color = const Color(0xFF202020).withValues(alpha: alpha)
        ..style = PaintingStyle.fill;
      canvas.drawPath(spikePath, spikePaint);
      canvas.drawPath(spikePath, rimPaint);
    }
    
    if (tier >= 2) {
      // Additional side spikes with motion
      final sideSpikeMotion = sin(_patternTime * 2 + 1) * 2;
      final leftSpike = Path()
        ..moveTo(sx * 0.2, sy * 0.6)
        ..lineTo(sx * 0.05, sy * 0.5 + sideSpikeMotion)
        ..lineTo(sx * 0.15, sy * 0.55)
        ..close();
      canvas.drawPath(leftSpike, Paint()..color = const Color(0xFF252525).withValues(alpha: alpha));
      
      final rightSpike = Path()
        ..moveTo(sx * 0.9, sy * 0.4)
        ..lineTo(sx * 1.05, sy * 0.3 - sideSpikeMotion)
        ..lineTo(sx * 0.95, sy * 0.35)
        ..close();
      canvas.drawPath(rightSpike, Paint()..color = const Color(0xFF252525).withValues(alpha: alpha));
    }
    
    if (tier >= 3) {
      // Horns on top with organic motion
      final hornMotion = sin(_patternTime * 3) * 1.5;
      final leftHorn = Path()
        ..moveTo(sx * 0.5, sy * 0.0)
        ..lineTo(sx * 0.4, sy * -0.1 + hornMotion)
        ..lineTo(sx * 0.45, sy * -0.05)
        ..close();
      canvas.drawPath(leftHorn, Paint()..color = const Color(0xFF303030).withValues(alpha: alpha));
      
      final rightHorn = Path()
        ..moveTo(sx * 0.5, sy * 0.0)
        ..lineTo(sx * 0.6, sy * -0.1 - hornMotion)
        ..lineTo(sx * 0.55, sy * -0.05)
        ..close();
      canvas.drawPath(rightHorn, Paint()..color = const Color(0xFF303030).withValues(alpha: alpha));
    }

    canvas.restore();
  }

  void _drawMothership(Canvas canvas, double alpha) {
    final sx = size.x;
    final sy = size.y;

    // Hive-Carrier: Floating Organic Nest

    // Enhanced multi-frequency pulsing for organic motion
    final pulseX = 1.0 + sin(_patternTime * 2) * 0.03 + sin(_patternTime * 5) * 0.01;
    final pulseY = 1.0 + cos(_patternTime * 2.5) * 0.03 + cos(_patternTime * 4) * 0.015;

    canvas.save();
    canvas.translate(sx / 2, sy / 2);
    canvas.scale(pulseX, pulseY);
    canvas.translate(-sx / 2, -sy / 2);

    // 1. Enhanced Main Flesh Mass with multiple gradient layers
    // Base flesh gradient
    final fleshGradient = RadialGradient(
      center: const Alignment(0.2, -0.3), // Highlight offset
      radius: 0.8,
      colors: [
        const Color(0xFF5E35B1).withValues(alpha: alpha), // Light Purple
        const Color(0xFF311B92).withValues(alpha: alpha), // Dark Purple
        const Color(0xFF0D0221).withValues(alpha: alpha), // Almost Black
      ],
      stops: const [0.0, 0.6, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, sx, sy));
    
    // Overlay gradient for depth (oily/translucent skin effect)
    final overlayGradient = RadialGradient(
      center: const Alignment(-0.1, 0.2),
      radius: 0.6,
      colors: [
        const Color(0xFF7E57C2).withValues(alpha: alpha * 0.3),
        Colors.transparent,
      ],
    ).createShader(Rect.fromLTWH(0, 0, sx, sy));

    // Lumpy shape
    final bodyPath = Path();
    bodyPath.moveTo(sx * 0.5, sy * 0.1); // Top
    bodyPath.quadraticBezierTo(
      sx * 0.9,
      sy * 0.1,
      sx * 0.95,
      sy * 0.5,
    ); // Right bulge
    bodyPath.quadraticBezierTo(
      sx * 1.0,
      sy * 0.8,
      sx * 0.6,
      sy * 0.95,
    ); // Bottom Right
    bodyPath.quadraticBezierTo(
      sx * 0.4,
      sy * 1.0,
      sx * 0.1,
      sy * 0.8,
    ); // Bottom Left sag
    bodyPath.quadraticBezierTo(
      sx * -0.1,
      sy * 0.4,
      sx * 0.2,
      sy * 0.2,
    ); // Left bulge
    bodyPath.close();

    canvas.drawPath(bodyPath, Paint()..shader = fleshGradient);
    canvas.drawPath(bodyPath, Paint()..shader = overlayGradient);

    // 2. Subsurface Veins (Darker web)
    final veinPaint = Paint()
      ..color = Colors.black.withValues(alpha: alpha * 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Random-looking vein web
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(sx * 0.4, sy * 0.4),
        width: sx * 0.5,
        height: sy * 0.5,
      ),
      veinPaint,
    );

    // 3. Enhanced Pustules / Spawners with health-based glowing cores
    final healthPercentForCores = _health / _maxHealth;
    final coreColor = Color.lerp(
      Colors.cyan,
      Colors.redAccent,
      1.0 - healthPercentForCores,
    )!;
    
    final offsets = [
      Offset(sx * 0.3, sy * 0.4),
      Offset(sx * 0.7, sy * 0.6),
      Offset(sx * 0.5, sy * 0.8),
    ];

    for (var i = 0; i < offsets.length; i++) {
      // Individual throbbing sac with randomized motion
      final sacPulse = sin(_patternTime * (5 + i * 0.5) + i) * 2.0;
      final sacSize = 6.0 + sacPulse;
      
      // Outer glow
      final sacGlowPaint = Paint()
        ..color = coreColor.withValues(alpha: alpha * 0.6)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(offsets[i], sacSize + 2, sacGlowPaint);
      
      // Main sac
      final sacPaint = Paint()..color = tint.withValues(alpha: alpha);
      canvas.drawCircle(offsets[i], sacSize, sacPaint);
      
      // Glowing core
      final corePaint = Paint()
        ..color = coreColor.withValues(alpha: alpha * 0.9)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(offsets[i], sacSize * 0.6, corePaint);

      // Highlight dot
      canvas.drawCircle(
        offsets[i] - const Offset(2, 2),
        1.5,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
      
      // Particle sparks around cores (for tier 2+)
      if (tier >= 2) {
        final sparkCount = 4;
        for (int j = 0; j < sparkCount; j++) {
          final sparkAngle = (j * 3.14159 * 2 / sparkCount) + _patternTime * 5 + i;
          final sparkDist = sacSize * 0.8 + sin(_patternTime * 8 + j) * 2;
          final sparkX = offsets[i].dx + cos(sparkAngle) * sparkDist;
          final sparkY = offsets[i].dy + sin(sparkAngle) * sparkDist;
          final sparkAlpha = (0.5 + sin(_patternTime * 6 + j) * 0.3) * alpha;
          
          final sparkPaint = Paint()
            ..color = coreColor.withValues(alpha: sparkAlpha);
          canvas.drawCircle(Offset(sparkX, sparkY), 1.5, sparkPaint);
        }
      }
    }

    // 4. Enhanced Multiple Eyes with player tracking and flickering glow
    final eyeBaseColor = const Color(0xFFFFCC00);
    final eyeGlowPaint = Paint()
      ..color = eyeBaseColor.withValues(alpha: alpha * (0.7 + sin(_patternTime * 8) * 0.3))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3);
    final eyePaint = Paint()
      ..color = eyeBaseColor.withValues(alpha: alpha);
    final pupilPaint = Paint()..color = Colors.black.withValues(alpha: alpha);

    void drawEye(double x, double y, double r) {
      // Eye glow (flickering)
      canvas.drawCircle(Offset(x, y), r + 2, eyeGlowPaint);
      
      // Eye base
      canvas.drawCircle(Offset(x, y), r, eyePaint);
      
      // Pupil tracks player movement
      final playerPos = game.player.position;
      final eyePos = Vector2(x, y);
      final direction = (playerPos - eyePos).normalized();
      final trackDistance = (r / 3).clamp(0.0, r * 0.4);
      final pupilOffset = Offset(direction.x * trackDistance, direction.y * trackDistance);
      
      canvas.drawCircle(Offset(x, y) + pupilOffset, r / 3, pupilPaint);
    }

    drawEye(sx * 0.5, sy * 0.3, 5); // Main eye
    drawEye(sx * 0.2, sy * 0.5, 3);
    drawEye(sx * 0.8, sy * 0.3, 3);
    drawEye(sx * 0.6, sy * 0.15, 2);

    // Boss enhancements: Armor plates and glowing cores
    if (modifier == EnemyModifier.boss) {
      final bossTier = (level ~/ 10).clamp(1, 5);
      
      // Armor plates for tier 2+
      if (bossTier >= 2) {
        final armorPaint = Paint()
          ..color = const Color(0xFFB0BEC5).withValues(alpha: alpha * 0.8)
          ..style = PaintingStyle.fill;
        
        // Draw armor plates
        final platePath = Path();
        platePath.addRect(Rect.fromLTWH(sx * 0.2, sy * 0.1, sx * 0.15, sy * 0.2));
        platePath.addRect(Rect.fromLTWH(sx * 0.65, sy * 0.1, sx * 0.15, sy * 0.2));
        platePath.addRect(Rect.fromLTWH(sx * 0.4, sy * 0.7, sx * 0.2, sy * 0.15));
        canvas.drawPath(platePath, armorPaint);
        
        // Rim light on armor
        final rimPaint = Paint()
          ..color = Colors.white.withValues(alpha: alpha * 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawPath(platePath, rimPaint);
      }
      
      // Enhanced glowing cores for tier 3+ with health-based color
      if (bossTier >= 3) {
        final bossHealthPercent = _health / _maxHealth;
        final bossCoreColor = Color.lerp(
          Colors.cyan,
          Colors.redAccent,
          1.0 - bossHealthPercent,
        )!;
        
        final corePositions = [
          Offset(sx * 0.3, sy * 0.3),
          Offset(sx * 0.7, sy * 0.4),
          Offset(sx * 0.5, sy * 0.6),
        ];
        
        for (int i = 0; i < corePositions.length; i++) {
          final corePos = corePositions[i];
          final coreSize = (8.0 + i * 2.0) + sin(_patternTime * (5 + i) + i) * 2;
          
          // Outer glow
          final outerGlow = Paint()
            ..color = bossCoreColor.withValues(alpha: alpha * 0.6)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10);
          canvas.drawCircle(corePos, coreSize + 3, outerGlow);
          
          // Main core
          final corePaint = Paint()
            ..color = bossCoreColor.withValues(alpha: alpha * 0.9)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8);
          canvas.drawCircle(corePos, coreSize, corePaint);
          
          // Inner bright spot
          final innerCore = Paint()
            ..color = Colors.white.withValues(alpha: alpha * 0.8);
          canvas.drawCircle(corePos, coreSize * 0.4, innerCore);
          
          // Particle sparks around core
          final sparkCount = 6;
          for (int j = 0; j < sparkCount; j++) {
            final sparkAngle = (j * 3.14159 * 2 / sparkCount) + _patternTime * 4 + i;
            final sparkDist = coreSize * 0.9 + sin(_patternTime * 6 + j) * 3;
            final sparkX = corePos.dx + cos(sparkAngle) * sparkDist;
            final sparkY = corePos.dy + sin(sparkAngle) * sparkDist;
            final sparkAlpha = (0.4 + sin(_patternTime * 5 + j) * 0.3) * alpha;
            
            final sparkPaint = Paint()
              ..color = bossCoreColor.withValues(alpha: sparkAlpha);
            canvas.drawCircle(Offset(sparkX, sparkY), 2, sparkPaint);
          }
        }
      }
    }
    
    // Tier 2+: Enhanced Tentacles with asynchronous pulsing
    if (tier >= 2) {
      final tentacleCount = tier >= 3 ? 4 : 2;
      final tentaclePaint = Paint()
        ..color = const Color(0xFF311B92).withValues(alpha: alpha)
        ..strokeWidth = 4 + (tier - 2) * 1.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < tentacleCount; i++) {
        // Asynchronous pulsing (each tentacle has different phase)
        final phase = i * 1.5;
        final sway = sin(_patternTime * 3 + phase) * (5 + i * 2);
        final lengthVariation = sin(_patternTime * 2 + phase) * 3;
        
        final startX = sx * (0.3 + i * 0.2 / tentacleCount);
        final startY = sy * (0.8 + i * 0.05);
        final midX = startX + sway;
        final midY = sy * (1.0 + i * 0.1);
        final endX = startX - 5 + sway * 0.5;
        final endY = sy * (1.2 + lengthVariation);
        
        final path = Path()
          ..moveTo(startX, startY)
          ..quadraticBezierTo(midX, midY, endX, endY);
        canvas.drawPath(path, tentaclePaint);
        
        // Tentacle tip glow
        final tipGlow = Paint()
          ..color = tint.withValues(alpha: alpha * 0.6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3);
        canvas.drawCircle(Offset(endX, endY), 3, tipGlow);
      }
    }

    canvas.restore();
  }

  void _drawHealthBar(Canvas canvas) {
    final barWidth = size.x * 0.8;
    final barHeight = 4.0;
    final x = (size.x - barWidth) / 2;
    final y = -8.0;

    // Background
    canvas.drawRect(
      Rect.fromLTWH(x, y, barWidth, barHeight),
      Paint()..color = const Color(0xFF333333),
    );

    // Health
    final healthPercent = _health / _maxHealth;
    canvas.drawRect(
      Rect.fromLTWH(x, y, barWidth * healthPercent, barHeight),
      Paint()..color = const Color(0xFF00FF00),
    );
  }
}
