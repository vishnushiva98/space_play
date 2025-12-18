/// Projectile entity - bullets fired by player and enemies
/// Handles movement, collision, and cleanup

library;

import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../utils/constants.dart';
import '../main_game.dart';
import '../systems/power_up_upgrade_system.dart';
import 'enemy.dart';
import 'player.dart';

/// Projectile component for bullets
class Projectile extends PositionComponent
    with HasGameReference<SpaceShooterGame>, CollisionCallbacks {
  final Vector2 velocity;
  final bool isPlayerBullet;
  final int damage;
  final PowerUpLevel? visualLevel;

  Projectile({
    required Vector2 position,
    required this.velocity,
    required this.isPlayerBullet,
    this.damage = 10,
    this.visualLevel,
  }) : super(
         position: position,
         size: Vector2.all(ProjectileConfig.bulletRadius * 2),
         anchor: Anchor.center,
       );

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Add circular hitbox
    add(
      CircleHitbox(
        radius: ProjectileConfig.bulletRadius,
        position: size / 2,
        anchor: Anchor.center,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Move projectile
    position.add(velocity * dt);

    // Remove if off screen
    if (_isOffScreen()) {
      removeFromParent();
    }
  }

  /// Check if projectile is off screen
  bool _isOffScreen() {
    return position.y < -size.y ||
        position.y > game.size.y + size.y ||
        position.x < -size.x ||
        position.x > game.size.x + size.x;
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);

    if (isPlayerBullet && other is Enemy) {
      // Player bullet hits enemy
      other.takeDamage(damage);
      removeFromParent();
    } else if (!isPlayerBullet && other is Player) {
      // Enemy bullet hits player
      other.takeDamage(damage);
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (isPlayerBullet) {
      // Use visual properties from upgrade system if available
      Color projectileColor = Colors.white;
      double sizeMultiplier = 1.0;
      double glowIntensity = 0.05;
      
      if (visualLevel != null && visualLevel!.visual.colorHex.isNotEmpty) {
        // Parse hex color
        final hex = visualLevel!.visual.colorHex.replaceAll('#', '');
        if (hex.length == 6) {
          projectileColor = Color(int.parse('FF$hex', radix: 16));
        }
        sizeMultiplier = visualLevel!.visual.size;
        glowIntensity = visualLevel!.visual.glowIntensity;
      } else {
        // Fallback to tier-based system
        final damageTier = game.gameController.getPowerUpTier(PowerUpType.damage);
        sizeMultiplier = 1.0 + (damageTier * 0.1);
        glowIntensity = 0.5 + (damageTier * 0.2);
      }
      
      canvas.save();
      canvas.translate(size.x / 2, size.y / 2);
      canvas.scale(sizeMultiplier, sizeMultiplier);
      canvas.translate(-size.x / 2, -size.y / 2);
      
      // Yellow Energy Blast (User Reference)
      final path = Path()
        ..moveTo(size.x / 2, 0) // Tip
        ..lineTo(size.x, size.y * 0.3)
        ..lineTo(size.x * 0.7, size.y * 0.6)
        ..lineTo(size.x * 0.9, size.y)
        ..lineTo(size.x / 2, size.y * 0.8) // Base indent
        ..lineTo(size.x * 0.1, size.y)
        ..lineTo(size.x * 0.3, size.y * 0.6)
        ..lineTo(0, size.y * 0.3)
        ..close();

      // Color gradient based on upgrade level
      final color1 = projectileColor;
      final color2 = Color.lerp(projectileColor, Colors.white, 0.3) ?? projectileColor;
      final color3 = Color.lerp(projectileColor, Colors.orange, 0.5) ?? projectileColor;
      
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color1, color2, color3],
          stops: const [0.0, 0.3, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.x, size.y))
        ..style = PaintingStyle.fill;

      // Glow based on upgrade level
      final glowAlpha = glowIntensity.clamp(0.0, 1.0);
      final glowBlur = 8.0 + (glowIntensity * 10.0);
      
      final glowPaint = Paint()
        ..color = projectileColor.withValues(alpha: glowAlpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur);

      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, paint);
      
      // Additional outer glow for high glow intensity
      if (glowIntensity > 0.5) {
        final outerGlowPaint = Paint()
          ..color = projectileColor.withValues(alpha: glowAlpha * 0.6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur * 1.5);
        canvas.drawPath(path, outerGlowPaint);
      }
      
      canvas.restore();
    } else {
      // Enemy Bullet (Red/Orange Orb)
      final paint = Paint()..color = GameColors.enemyBullet;
      canvas.drawCircle(
        Offset(size.x / 2, size.y / 2),
        ProjectileConfig.bulletRadius,
        paint,
      );
    }
  }
}
