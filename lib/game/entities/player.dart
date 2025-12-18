/// Player entity - the jetpack fighter controlled by the user
/// Handles movement, firing, animations, and collision

library;

import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/constants.dart';
import '../main_game.dart';
import 'loot.dart';
import '../systems/audio_system.dart';

/// Player component with movement and firing
class Player extends PositionComponent
    with
        HasGameReference<SpaceShooterGame>,
        CollisionCallbacks,
        KeyboardHandler {
  // Movement state
  final Vector2 velocity = Vector2.zero();
  final Vector2 inputDirection = Vector2.zero();

  // Track which keys are currently pressed
  final Set<LogicalKeyboardKey> _keysPressed = {};

  // Firing state
  double _fireCooldown = 0;
  bool _isFiring = false;

  // Invincibility after respawn
  double _invincibilityTimer = 0;
  bool get isInvincible => _invincibilityTimer > 0;

  // Visual effect for thrust
  bool _showThrust = false;

  Player({required Vector2 position})
    : super(
        position: position,
        size: Vector2.all(PlayerConfig.playerSize),
        anchor: Anchor.center,
      );

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Add circular hitbox
    add(
      CircleHitbox(
        radius: PlayerConfig.hitboxRadius,
        position: size / 2,
        anchor: Anchor.center,
      ),
    );
  }

  // Animation state
  double _hoverTime = 0;
  double _tiltAngle = 0;
  double _blinkTimer = 0;
  bool _isBlinking = false;
  double _legSway = 0;
  double _recoil = 0;

  @override
  void update(double dt) {
    super.update(dt);

    // Update hover animation
    _hoverTime += dt * 2.0;

    // Update Tilt (Banking into turns)
    final targetTilt = (velocity.x / PlayerConfig.maxSpeed) * 0.15;
    _tiltAngle = lerpDouble(_tiltAngle, targetTilt, dt * 5) ?? 0;

    // Leg Sway (Animated when moving)
    if (velocity.x.abs() > 10) {
      // Swing legs opposite to movement direction roughly
      _legSway = sin(_hoverTime * 8) * 0.2;
    } else {
      _legSway = lerpDouble(_legSway, 0, dt * 10) ?? 0;
    }

    // Recoil Decay
    _recoil = lerpDouble(_recoil, 0, dt * 20) ?? 0;

    // Update Blinking
    _blinkTimer -= dt;
    if (_blinkTimer <= 0) {
      if (_isBlinking) {
        _isBlinking = false;
        _blinkTimer = 2.0 + Random().nextDouble() * 3.0; // Random open time
      } else {
        _isBlinking = true;
        _blinkTimer = 0.15; // Quick blink
      }
    }

    // Update fire cooldown
    if (_fireCooldown > 0) {
      _fireCooldown -= dt;
    }

    // Update invincibility timer
    if (_invincibilityTimer > 0) {
      _invincibilityTimer -= dt;
    }

    // Update power-up timers
    game.gameController.update(dt);

    // Apply acceleration from input (keyboard or touch)
    if (inputDirection.length > 0) {
      velocity.add(
        inputDirection.normalized() * PlayerConfig.acceleration * dt,
      );
      _showThrust = true;
    } else {
      _showThrust = false;
      // Friction applies when not moving
      velocity.scale(1 - (1 - PlayerConfig.drag) * dt * 10);
    }
    
    // For touch controls: if dragging, also allow firing by holding
    // Touch firing is handled separately via tap events

    // Clamp velocity to max speed
    if (velocity.length > PlayerConfig.maxSpeed) {
      velocity.normalize();
      velocity.scale(PlayerConfig.maxSpeed);
    }

    // Update position
    position.add(velocity * dt);

    // Keep player on screen
    _clampToScreen();

    // Handle continuous firing
    if (_isFiring && _fireCooldown <= 0) {
      _fire();
    }
  }

  /// Keep player within screen bounds
  void _clampToScreen() {
    final halfWidth = size.x / 2;
    final halfHeight = size.y / 2;

    position.x = position.x.clamp(halfWidth, game.size.x - halfWidth);
    position.y = position.y.clamp(halfHeight, game.size.y - halfHeight);
  }

  /// Fire projectiles
  void _fire() {
    final bulletCount = game.gameController.bulletCount;
    final fireRateMultiplier = game.gameController.fireRateMultiplier;
    final bulletSpeedMultiplier = game.gameController.bulletSpeedMultiplier;
    final damageMultiplier = game.gameController.damageMultiplier;

    _fireCooldown = PlayerConfig.fireRate * fireRateMultiplier;

    // Get upgrade level for visual/audio properties
    final spreadShotLevel = game.gameController.getPowerUpLevel(PowerUpType.spreadShot);
    final damageLevel = game.gameController.getPowerUpLevel(PowerUpType.damage);

    // Calculate spread angles
    const spreadAngle = 0.2; // ~11 degrees
    for (int i = 0; i < bulletCount; i++) {
      double angle = -1.5708; // -90 degrees (straight up)

      if (bulletCount > 1) {
        // Spread shot
        final offset = (i - (bulletCount - 1) / 2) * spreadAngle;
        angle += offset;
      }

      final velocity = Vector2(
        PlayerConfig.bulletSpeed * bulletSpeedMultiplier * cos(angle),
        PlayerConfig.bulletSpeed * bulletSpeedMultiplier * sin(angle),
      );

      final baseDamage = (PlayerConfig.bulletDamage * damageMultiplier).round();
      
      game.spawnProjectile(
        position:
            position +
            Vector2(size.x * 0.2, -size.y * 0.4), // Aligned to gun muzzle
        velocity: velocity,
        isPlayerBullet: true,
        damage: baseDamage,
        visualLevel: damageLevel,
      );
    }

    // Play laser sound
    AudioSystem().playSfx(SoundEffect.laser);
  }

  /// Keyboard input handler from KeyboardHandler mixin
  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    // Update our tracked keys
    _keysPressed.clear();
    _keysPressed.addAll(keysPressed);

    // Update input direction based on currently pressed keys
    _updateInputFromKeys();

    // Handle escape for pause (let game handle this)
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      if (game.state == GameState.playing) {
        game.pauseGame();
      }
    }

    return true; // Mark as handled
  }

  /// Update input direction from currently pressed keys
  void _updateInputFromKeys() {
    inputDirection.setZero();

    if (_keysPressed.contains(LogicalKeyboardKey.keyW) ||
        _keysPressed.contains(LogicalKeyboardKey.arrowUp)) {
      inputDirection.y -= 1;
    }
    if (_keysPressed.contains(LogicalKeyboardKey.keyS) ||
        _keysPressed.contains(LogicalKeyboardKey.arrowDown)) {
      inputDirection.y += 1;
    }
    if (_keysPressed.contains(LogicalKeyboardKey.keyA) ||
        _keysPressed.contains(LogicalKeyboardKey.arrowLeft)) {
      inputDirection.x -= 1;
    }
    if (_keysPressed.contains(LogicalKeyboardKey.keyD) ||
        _keysPressed.contains(LogicalKeyboardKey.arrowRight)) {
      inputDirection.x += 1;
    }

    // Firing
    _isFiring = _keysPressed.contains(LogicalKeyboardKey.space);
  }

  /// Handle touch/mouse input for movement direction
  void setMoveDirection(Vector2 direction) {
    inputDirection.setFrom(direction);
  }

  /// Start firing (touch/click)
  void startFiring() {
    _isFiring = true;
  }

  /// Stop firing
  void stopFiring() {
    _isFiring = false;
  }

  /// Respawn after death
  void respawn() {
    position.setValues(game.size.x / 2, game.size.y * 0.8);
    velocity.setZero();
    _invincibilityTimer = 2.0; // 2 seconds invincibility
  }

  /// Take damage
  void takeDamage(int damage) {
    if (!isInvincible) {
      game.playerHit(damage);
      AudioSystem().playSfx(SoundEffect.hit);
    }
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);

    if (other is Loot) {
      if (other.lootType == LootType.gold) {
        game.gameController.addGold(other.value);
        AudioSystem().playSfx(SoundEffect.powerUp);
      } else if (other.lootType == LootType.powerUp) {
        if (other.powerUpType != null) {
          final upgraded = game.gameController.activatePowerUp(other.powerUpType!);
          AudioSystem().playSfx(upgraded ? SoundEffect.explosion : SoundEffect.powerUp);
        }
      }
      other.removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Flicker when invincible (skip render on alternate frames)
    if (isInvincible && (_invincibilityTimer * 10).floor() % 2 == 0) {
      return;
    }

    // Scaling factor to fit drawing into component size
    final double sx = size.x;
    final double sy = size.y;

    // Slight hover bobbing effect
    final hoverY = sin(_hoverTime) * 3.0;

    canvas.save();
    canvas.translate(0, hoverY);

    // Draw Aura if powerups active
    _drawAura(canvas, sx, sy);

    // Apply tilt rotation around center
    canvas.translate(sx / 2, sy / 2);
    canvas.rotate(_tiltAngle);
    canvas.translate(-sx / 2, -sy / 2);

    // Draw Character Parts (Layered/Painters Order)
    _drawJetBoots(canvas, sx, sy);
    _drawLegs(canvas, sx, sy);
    _drawTorso(canvas, sx, sy);
    _drawHead(canvas, sx, sy);
    _drawArmAndGun(canvas, sx, sy);

    canvas.restore();

    // Draw shield if active
    if (game.gameController.hasShield) {
      _drawShield(canvas, sx, sy);
    }
  }

  void _drawAura(Canvas canvas, double sx, double sy) {
    if (game.gameController.powerUpStacks.isEmpty) return;

    // Find highest tier power-up for dominant aura
    int maxTier = 0;
    Color auraColor = Colors.transparent;
    PowerUpType? dominantType;

    for (final entry in game.gameController.powerUpStacks.entries) {
      final tier = game.gameController.getPowerUpTier(entry.key);
      if (tier > maxTier) {
        maxTier = tier;
        dominantType = entry.key;
      }
    }

    // If no tier upgrades, use standard logic
    if (maxTier == 0) {
      if (game.gameController.hasSpreadShot)
        auraColor = GameColors.spreadPowerUp;
      else if (game.gameController.hasRapidFire)
        auraColor = GameColors.rapidPowerUp;
      else if (game.gameController.hasDamageBoost)
        auraColor = GameColors.damagePowerUp;
      else if (game.gameController.hasSpeedBoost)
        auraColor = GameColors.speedPowerUp;
    } else {
      // Use tier-based color
      switch (dominantType!) {
        case PowerUpType.spreadShot:
          auraColor = GameColors.spreadPowerUp;
          break;
        case PowerUpType.rapidFire:
          auraColor = GameColors.rapidPowerUp;
          break;
        case PowerUpType.damage:
          auraColor = GameColors.damagePowerUp;
          break;
        case PowerUpType.speed:
          auraColor = GameColors.speedPowerUp;
          break;
        case PowerUpType.shield:
          auraColor = GameColors.shieldPowerUp;
          break;
        case PowerUpType.magnet:
          auraColor = GameColors.magnetPowerUp;
          break;
        default:
          auraColor = Colors.cyan;
      }
    }

    if (auraColor != Colors.transparent) {
      // Tier-based visual upgrades
      final baseBlur = 15.0;
      final tierBlur = baseBlur + (maxTier * 5.0); // More blur at higher tiers
      final baseAlpha = 0.3;
      final tierAlpha = baseAlpha + (maxTier * 0.1).clamp(0.0, 0.4);
      final baseSize = sx * 0.8;
      final tierSize = baseSize * (1.0 + maxTier * 0.1); // Larger at higher tiers
      
      // Pulsating effect based on tier
      final pulseSpeed = 5.0 + (maxTier * 2.0);
      final pulseAlpha = tierAlpha + sin(_hoverTime * pulseSpeed).abs() * 0.2;
      
      final paint = Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, tierBlur);
      
      paint.color = auraColor.withValues(alpha: pulseAlpha.clamp(0.0, 0.9));
      canvas.drawCircle(Offset(sx / 2, sy / 2), tierSize, paint);
      
      // Additional outer glow for tier 2+
      if (maxTier >= 2) {
        final outerPaint = Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, tierBlur * 1.5)
          ..color = auraColor.withValues(alpha: pulseAlpha * 0.5);
        canvas.drawCircle(Offset(sx / 2, sy / 2), tierSize * 1.3, outerPaint);
      }
    }
  }

  // Math helpers
  double cos(double radians) => radians == -1.5708
      ? 0
      : (radians - (-1.5708)).abs() < 0.01
      ? 0
      : _cos(radians);
  double sin(double radians) => radians == -1.5708 ? -1 : _sin(radians);

  double _cos(double x) {
    // Taylor series approximation
    x = x % (2 * 3.14159265359);
    double result = 1;
    double term = 1;
    for (int i = 1; i <= 10; i++) {
      term *= -x * x / ((2 * i - 1) * (2 * i));
      result += term;
    }
    return result;
  }

  double _sin(double x) {
    // Taylor series approximation
    x = x % (2 * 3.14159265359);
    double result = x;
    double term = x;
    for (int i = 1; i <= 10; i++) {
      term *= -x * x / ((2 * i) * (2 * i + 1));
      result += term;
    }
    return result;
  }

  // --- Character Part Drawers ---

  void _drawJetBoots(Canvas canvas, double sx, double sy) {
    // Mechanical Jet Boots - High Fidelity

    // Paints
    final metalPaint = Paint()
      ..shader = LinearGradient(
        colors: [Color(0xFFEEEEEE), Color(0xFFBDBDBD), Color(0xFFEEEEEE)],
        stops: [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(0, sy * 0.7, sx, sy * 0.3));

    final darkMetalPaint = Paint()..color = Color(0xFF424242);
    final ventPaint = Paint()..color = Colors.cyanAccent;

    // --- Left Boot ---
    final leftX = sx * 0.25;
    final leftY = sy * 0.8;
    final bootW = sx * 0.18;
    final bootH = sy * 0.2;

    // Ankle Guard
    canvas.drawRect(
      Rect.fromLTWH(
        leftX + bootW * 0.1,
        leftY - bootH * 0.1,
        bootW * 0.8,
        bootH * 0.3,
      ),
      darkMetalPaint,
    );

    // Main Boot Shell (Segmented)
    final leftBootPath = Path()
      ..moveTo(leftX, leftY) // Top Left
      ..lineTo(leftX + bootW, leftY) // Top Right
      ..lineTo(
        leftX + bootW + 5,
        leftY + bootH * 0.6,
      ) // Flare out right (thruster bulge)
      ..lineTo(leftX + bootW, leftY + bootH) // Bottom right
      ..lineTo(leftX, leftY + bootH) // Bottom left
      ..lineTo(leftX - 5, leftY + bootH * 0.6) // Flare out left
      ..close();
    canvas.drawPath(leftBootPath, metalPaint);

    // Vents (Cyan strips)
    canvas.drawRect(
      Rect.fromLTWH(leftX + 2, leftY + bootH * 0.4, bootW - 4, 3),
      ventPaint,
    );

    // Nozzle
    canvas.drawRect(
      Rect.fromLTWH(leftX + 5, leftY + bootH, bootW - 10, 5),
      darkMetalPaint,
    );

    // --- Right Boot ---
    final rightX = sx * 0.57; // Slightly offset

    // Ankle Guard
    canvas.drawRect(
      Rect.fromLTWH(
        rightX + bootW * 0.1,
        leftY - bootH * 0.1,
        bootW * 0.8,
        bootH * 0.3,
      ),
      darkMetalPaint,
    );

    // Main Boot Shell
    final rightBootPath = Path()
      ..moveTo(rightX, leftY)
      ..lineTo(rightX + bootW, leftY)
      ..lineTo(rightX + bootW + 5, leftY + bootH * 0.6)
      ..lineTo(rightX + bootW, leftY + bootH)
      ..lineTo(rightX, leftY + bootH)
      ..lineTo(rightX - 5, leftY + bootH * 0.6)
      ..close();
    canvas.drawPath(rightBootPath, metalPaint);

    // Vents
    canvas.drawRect(
      Rect.fromLTWH(rightX + 2, leftY + bootH * 0.4, bootW - 4, 3),
      ventPaint,
    );

    // Nozzle
    canvas.drawRect(
      Rect.fromLTWH(rightX + 5, leftY + bootH, bootW - 10, 5),
      darkMetalPaint,
    );

    // --- Thrust Flames (Dynamic) ---
    if (_showThrust || inputDirection.y < 0) {
      final flamePaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.cyanAccent, Colors.transparent],
          stops: [0.1, 0.4, 1.0],
        ).createShader(Rect.fromLTWH(0, sy, sx, sy * 0.5));

      final flicker = sin(_hoverTime * 20) * 3;

      // Left Flame
      final lFlame = Path()
        ..moveTo(leftX + 5, leftY + bootH + 5)
        ..lineTo(leftX + bootW / 2, leftY + bootH + 20 + flicker)
        ..lineTo(leftX + bootW - 5, leftY + bootH + 5)
        ..close();
      canvas.drawPath(lFlame, flamePaint);

      // Right Flame
      final rFlame = Path()
        ..moveTo(rightX + 5, leftY + bootH + 5)
        ..lineTo(
          rightX + bootW / 2,
          leftY + bootH + 20 - flicker,
        ) // Anti-phase flicker
        ..lineTo(rightX + bootW - 5, leftY + bootH + 5)
        ..close();
      canvas.drawPath(rFlame, flamePaint);
    }
  }

  void _drawLegs(Canvas canvas, double sx, double sy) {
    canvas.save();
    // Rotate around waist center
    canvas.translate(sx * 0.5, sy * 0.65);
    canvas.rotate(_legSway);
    canvas.translate(-sx * 0.5, -sy * 0.65);

    // Natural/Anatomical Legs
    final pantsPaint = Paint()
      ..shader = LinearGradient(
        colors: [Color(0xFF1A237E), Color(0xFF283593)], // Indigo Gradient
      ).createShader(Rect.fromLTWH(0, sy * 0.5, sx, sy * 0.5));

    final kneePadPaint = Paint()..color = Color(0xFF37474F);

    final waistY = sy * 0.65;
    final kneeY = sy * 0.8;

    // Drawing as a single compound path for smooth hip connection
    final path = Path();

    // Left Leg
    path.moveTo(sx * 0.35, waistY); // Left Hip
    path.lineTo(sx * 0.25, kneeY); // Outer Knee (Wide stance)
    path.lineTo(sx * 0.35, kneeY); // Inner Knee
    path.lineTo(sx * 0.5, waistY + 5); // Crotch Center

    // Right Leg
    path.lineTo(sx * 0.65, kneeY); // Inner Knee
    path.lineTo(sx * 0.75, kneeY); // Outer Knee
    path.lineTo(sx * 0.65, waistY); // Right Hip
    path.close();

    canvas.drawPath(path, pantsPaint);

    // Knee Pads (Armor)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(sx * 0.26, kneeY - 3, sx * 0.12, 6),
        Radius.circular(2),
      ),
      kneePadPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(sx * 0.62, kneeY - 3, sx * 0.12, 6),
        Radius.circular(2),
      ),
      kneePadPaint,
    );
    canvas.restore();
  }

  void _drawTorso(Canvas canvas, double sx, double sy) {
    // Sci-fi Vest/Jacket - High Fidelity

    // Paints
    final shirtPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.grey[200]!, Colors.grey[400]!],
      ).createShader(Rect.fromLTWH(0, 0, sx, sy));

    final vestPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.cyan[400]!, Colors.blue[700]!],
      ).createShader(Rect.fromLTWH(0, 0, sx, sy));

    final vestInnerPaint = Paint()..color = Colors.blue[900]!;

    // Base Shirt (Undershirt)
    final shirtPath = Path()
      ..moveTo(sx * 0.35, sy * 0.38)
      ..lineTo(sx * 0.65, sy * 0.38)
      ..lineTo(sx * 0.65, sy * 0.65)
      ..lineTo(sx * 0.35, sy * 0.65)
      ..close();
    canvas.drawPath(shirtPath, shirtPaint);

    // Anatomical Vest
    final vestPath = Path()
      ..moveTo(sx * 0.25, sy * 0.35) // Shoulder Left
      ..lineTo(sx * 0.35, sy * 0.65) // Waist Left (Tapered)
      ..lineTo(sx * 0.65, sy * 0.65) // Waist Right
      ..lineTo(sx * 0.75, sy * 0.35) // Shoulder Right
      ..lineTo(sx * 0.65, sy * 0.32) // Collar Right
      ..lineTo(sx * 0.5, sy * 0.45) // B-Neck Bottom (Zipper end)
      ..lineTo(sx * 0.35, sy * 0.32) // Collar Left
      ..close();
    canvas.drawPath(vestPath, vestPaint);

    // Collar Detail (Popped)
    final collarPath = Path()
      ..moveTo(sx * 0.25, sy * 0.35)
      ..lineTo(sx * 0.28, sy * 0.28) // Pop up
      ..lineTo(sx * 0.35, sy * 0.32)
      ..close();
    canvas.drawPath(collarPath, vestInnerPaint);

    final collarRightPath = Path()
      ..moveTo(sx * 0.75, sy * 0.35)
      ..lineTo(sx * 0.72, sy * 0.28) // Pop up
      ..lineTo(sx * 0.65, sy * 0.32)
      ..close();
    canvas.drawPath(collarRightPath, vestInnerPaint);

    // Zipper Line
    final zipperPaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(sx * 0.5, sy * 0.45),
      Offset(sx * 0.5, sy * 0.65),
      zipperPaint,
    );

    // Chest Emblem (Glowing)
    canvas.drawCircle(
      Offset(sx * 0.55, sy * 0.45),
      5,
      Paint()..color = Colors.cyanAccent.withOpacity(0.8),
    );
    canvas.drawCircle(
      Offset(sx * 0.55, sy * 0.45),
      3,
      Paint()..color = Colors.white,
    );

    // Rim Light (Left/Top Edge Highlight)
    final rimPaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final rimPath = Path()
      ..moveTo(sx * 0.25, sy * 0.35)
      ..lineTo(sx * 0.35, sy * 0.65)
      ..moveTo(sx * 0.25, sy * 0.35)
      ..lineTo(sx * 0.35, sy * 0.32);

    canvas.drawPath(rimPath, rimPaint);
  }

  void _drawArmAndGun(Canvas canvas, double sx, double sy) {
    // Right Arm (Holding Gun) - Anatomical

    // Paints
    final skinPaint = Paint()..color = Color(0xFFFFCCBC);
    final sleevePaint = Paint()..color = Colors.blue[700]!;

    // Sleeve (Shoulder to Elbow)
    final sleevePath = Path()
      ..moveTo(sx * 0.7, sy * 0.38)
      ..lineTo(sx * 0.78, sy * 0.45)
      ..lineTo(sx * 0.72, sy * 0.5)
      ..lineTo(sx * 0.65, sy * 0.42)
      ..close();
    canvas.drawPath(sleevePath, sleevePaint);

    // Forearm (Skin)
    final armPath = Path()
      ..moveTo(sx * 0.72, sy * 0.5) // Elbow
      ..lineTo(sx * 0.75, sy * 0.45) // Inner Elbow
      ..lineTo(sx * 0.68, sy * 0.35) // Hand position (Raised)
      ..lineTo(sx * 0.65, sy * 0.38)
      ..close();
    canvas.drawPath(armPath, skinPaint);

    // --- Sci-Fi Blaster (Futuristic Redesign) ---
    canvas.save();
    // Gun Pivot (Hand)
    final gx = sx * 0.7;
    final gy = sy * 0.38;

    // Recoil
    canvas.translate(0, _recoil * 6.0);

    // Gun Paints
    final gunDark = Paint()..color = Color(0xFF263238); // Dark Metal
    final gunLight = Paint()..color = Color(0xFF546E7A); // Light Metal
    final energyCore = Paint()
      ..shader = RadialGradient(
        colors: [Colors.cyanAccent, Colors.blueAccent],
      ).createShader(Rect.fromLTWH(gx - 5, gy - 25, 10, 10));

    // Main Grip/Body
    final gripPath = Path()
      ..moveTo(gx - 4, gy) // Bottom Left of Grip
      ..lineTo(gx + 4, gy) // Bottom Right
      ..lineTo(gx + 6, gy - 15) // Trigger Guard
      ..lineTo(gx + 8, gy - 25) // Body Rear
      ..lineTo(gx - 8, gy - 25) // Body Rear
      ..lineTo(gx - 6, gy - 15)
      ..close();
    canvas.drawPath(gripPath, gunDark);

    // Floating Barrel Segments (Magnetic)
    // Rear Segment
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(gx - 6, gy - 35, 12, 10),
        Radius.circular(2),
      ),
      gunLight,
    );

    // Energy Core (Glowing Center)
    canvas.drawCircle(Offset(gx, gy - 38), 4, energyCore);

    // Front Segment (Floating)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(gx - 5, gy - 50, 10, 12),
        Radius.circular(2),
      ),
      gunLight,
    );

    // Side Fins
    canvas.drawRect(Rect.fromLTWH(gx - 9, gy - 32, 2, 8), gunDark);
    canvas.drawRect(Rect.fromLTWH(gx + 7, gy - 32, 2, 8), gunDark);

    // Muzzle Flash
    if (_fireCooldown > PlayerConfig.fireRate * 0.8) {
      final flashPaint = Paint()
        ..color = Colors.yellowAccent.withOpacity(0.9)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(Offset(gx, gy - 55), 10, flashPaint);
      canvas.drawCircle(Offset(gx, gy - 55), 5, Paint()..color = Colors.white);
    }

    canvas.restore();
  }

  void _drawHead(Canvas canvas, double sx, double sy) {
    // Head Group - High Fidelity

    // Paints
    final skinPaint = Paint()
      ..shader = RadialGradient(
        colors: [Color(0xFFFFCCBC), Color(0xFFE6A08D)], // Highlght -> Shadow
        center: Alignment(-0.2, -0.2), // Light from top-left
        radius: 0.6,
      ).createShader(Rect.fromLTWH(sx * 0.35, sy * 0.15, sx * 0.3, sy * 0.25));

    final skinShadowPaint = Paint()
      ..color = Color(0xFFBCAAA4).withOpacity(0.5); // Subtle occlusion

    // Face Shape (Jawline defined)
    final facePath = Path()
      ..moveTo(sx * 0.35, sy * 0.18) // Temple Left
      ..quadraticBezierTo(
        sx * 0.32,
        sy * 0.25,
        sx * 0.35,
        sy * 0.32,
      ) // Cheek Left
      ..quadraticBezierTo(sx * 0.4, sy * 0.4, sx * 0.5, sy * 0.42) // Chin
      ..quadraticBezierTo(
        sx * 0.6,
        sy * 0.4,
        sx * 0.65,
        sy * 0.32,
      ) // Cheek Right
      ..quadraticBezierTo(
        sx * 0.68,
        sy * 0.25,
        sx * 0.65,
        sy * 0.18,
      ) // Temple Right
      ..quadraticBezierTo(
        sx * 0.5,
        sy * 0.12,
        sx * 0.35,
        sy * 0.18,
      ); // Forehead

    canvas.drawPath(facePath, skinPaint);

    // Nose Shadow (Subtle)
    final nosePath = Path()
      ..moveTo(sx * 0.5, sy * 0.28)
      ..lineTo(sx * 0.48, sy * 0.32)
      ..lineTo(sx * 0.52, sy * 0.32)
      ..close();
    canvas.drawPath(nosePath, skinShadowPaint);

    // Eyes
    if (_isBlinking) {
      final blinkPaint = Paint()
        ..color = Color(0xFF3E2723)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(sx * 0.38, sy * 0.26),
        Offset(sx * 0.46, sy * 0.26),
        blinkPaint,
      );
      canvas.drawLine(
        Offset(sx * 0.54, sy * 0.26),
        Offset(sx * 0.62, sy * 0.26),
        blinkPaint,
      );
    } else {
      final eyeWhite = Paint()..color = Colors.white;
      final eyeIris = Paint()..color = Colors.blueAccent;
      final eyePupil = Paint()..color = Colors.black;

      // Left
      canvas.drawOval(Rect.fromLTWH(sx * 0.38, sy * 0.24, 8, 5), eyeWhite);
      canvas.drawCircle(Offset(sx * 0.42, sy * 0.265), 2.5, eyeIris);
      canvas.drawCircle(Offset(sx * 0.42, sy * 0.265), 1.2, eyePupil);

      // Right
      canvas.drawOval(Rect.fromLTWH(sx * 0.54, sy * 0.24, 8, 5), eyeWhite);
      canvas.drawCircle(Offset(sx * 0.58, sy * 0.265), 2.5, eyeIris);
      canvas.drawCircle(Offset(sx * 0.58, sy * 0.265), 1.2, eyePupil);
    }

    // Mouth
    final mouthPaint = Paint()
      ..color = Color(0xFF3E2723)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawArc(
      Rect.fromLTWH(sx * 0.45, sy * 0.33, 10, 5),
      0.2,
      2.8,
      false,
      mouthPaint,
    );

    // Hair - Dark Brown (Detailed)
    final hairPaint = Paint()..color = Color(0xFF3E2723);
    final hairHighlight = Paint()..color = Color(0xFF5D4037); // Lighter brown

    final hairPath = Path()
      ..moveTo(sx * 0.35, sy * 0.2) // Sideburn Left
      ..quadraticBezierTo(sx * 0.3, sy * 0.15, sx * 0.35, sy * 0.1) // Bulk Left
      ..quadraticBezierTo(sx * 0.5, sy * 0.05, sx * 0.65, sy * 0.1) // Top
      ..quadraticBezierTo(
        sx * 0.7,
        sy * 0.15,
        sx * 0.65,
        sy * 0.2,
      ) // Bulk Right
      ..quadraticBezierTo(sx * 0.6, sy * 0.22, sx * 0.6, sy * 0.18) // Cut in
      ..lineTo(sx * 0.4, sy * 0.18) // Bangs line
      ..quadraticBezierTo(
        sx * 0.4,
        sy * 0.22,
        sx * 0.35,
        sy * 0.2,
      ); // Sideburn Left close

    canvas.drawPath(hairPath, hairPaint);

    // Hair Highlights (Spikes)
    final spikePath = Path()
      ..moveTo(sx * 0.4, sy * 0.1)
      ..lineTo(sx * 0.45, sy * 0.06)
      ..lineTo(sx * 0.5, sy * 0.1)
      ..close();
    canvas.drawPath(spikePath, hairHighlight);
  }

  void _drawShield(Canvas canvas, double sx, double sy) {
    final shieldTier = game.gameController.getPowerUpTier(PowerUpType.shield);
    
    // Tier-based size and intensity
    final baseSize = sx * 0.7;
    final tierSize = baseSize * (1.0 + shieldTier * 0.1);
    final baseAlpha = 0.4;
    final tierAlpha = (baseAlpha + shieldTier * 0.15).clamp(0.0, 0.8);
    final baseBorderWidth = 2.0;
    final tierBorderWidth = baseBorderWidth + shieldTier * 1.0;
    
    // Pulsating effect for higher tiers
    final pulsePhase = shieldTier >= 2 ? sin(_hoverTime * 8) * 0.1 : 0.0;
    
    final shieldPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          GameColors.shieldPowerUp.withValues(alpha: 0.1 + pulsePhase),
          GameColors.shieldPowerUp.withValues(alpha: tierAlpha + pulsePhase),
        ],
      ).createShader(Rect.fromLTWH(0, 0, sx, sy));

    canvas.drawCircle(Offset(sx / 2, sy / 2), tierSize, shieldPaint);

    final shieldBorder = Paint()
      ..color = GameColors.shieldPowerUp
      ..style = PaintingStyle.stroke
      ..strokeWidth = tierBorderWidth
      ..maskFilter = MaskFilter.blur(BlurStyle.outer, 5 + shieldTier * 2);

    canvas.drawCircle(Offset(sx / 2, sy / 2), tierSize, shieldBorder);
    
    // Additional outer rings for tier 2+
    if (shieldTier >= 2) {
      final outerPaint = Paint()
        ..color = GameColors.shieldPowerUp.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..maskFilter = MaskFilter.blur(BlurStyle.outer, 8);
      canvas.drawCircle(Offset(sx / 2, sy / 2), tierSize * 1.15, outerPaint);
    }
    
    // Rotating particles for tier 3+
    if (shieldTier >= 3) {
      final particleCount = 8;
      final particlePaint = Paint()
        ..color = GameColors.shieldPowerUp
        ..style = PaintingStyle.fill;
      
      for (int i = 0; i < particleCount; i++) {
        final angle = (_hoverTime * 2 + (i * 2 * 3.14159 / particleCount));
        final radius = tierSize * 0.9;
        final x = sx / 2 + cos(angle) * radius;
        final y = sy / 2 + sin(angle) * radius;
        canvas.drawCircle(Offset(x, y), 3, particlePaint);
      }
    }
  }
}
