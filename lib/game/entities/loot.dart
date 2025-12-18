import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../main_game.dart';
import '../../utils/constants.dart';

/// Type of loot dropped
enum LootType { gold, powerUp }

/// Loot entity that drops from enemies
class Loot extends PositionComponent
    with HasGameReference<SpaceShooterGame>, CollisionCallbacks {
  final LootType lootType;
  final PowerUpType? powerUpType; // Null if gold
  final int value; // Gold amount if gold

  final double velocityScale;

  late Vector2 _velocity;
  double _lifeTime = 15.0; // Despawn after 15s
  double _hoverTime = 0;

  Loot({
    required Vector2 position,
    required this.lootType,
    this.powerUpType,
    this.value = 0,
    this.velocityScale = 1.0,
  }) : super(position: position, size: Vector2.all(24), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    super.onLoad();

    // Initial burst velocity
    final random = Random();
    final angle = random.nextDouble() * 2 * pi;
    // Base speed 100-200, multiplied by scale
    final speed = (100 + random.nextDouble() * 100) * velocityScale;
    _velocity = Vector2(cos(angle), sin(angle)) * speed;

    add(CircleHitbox(collisionType: CollisionType.passive));
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Apply friction to velocity
    _velocity *= 0.95;

    // Floating hover effect
    _hoverTime += dt * 4;
    final hoverOffset = Vector2(0, sin(_hoverTime) * 10 * dt);

    // Move towards player if close (magnet effect)
    final player = game.player;
    final distToPlayer = player.position.distanceTo(position);
    
    // Base magnet range: 150, increased by 50 per magnet stack, with tier multiplier
    final magnetStacks = game.gameController.getStack(PowerUpType.magnet);
    final magnetTier = game.gameController.getPowerUpTier(PowerUpType.magnet);
    final baseRange = 150.0 + (magnetStacks * 50.0);
    final magnetRange = baseRange * (1.0 + magnetTier * 0.25);
    final baseSpeed = 300.0 + (magnetStacks * 100.0);
    final magnetSpeed = baseSpeed * (1.0 + magnetTier * 0.15);
    
    if (distToPlayer < magnetRange) {
      _velocity += (player.position - position).normalized() * magnetSpeed * dt;
    }

    position += _velocity * dt + hoverOffset;

    // Despawn
    _lifeTime -= dt;
    if (_lifeTime <= 0) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    // Enhanced multi-frequency pulsing and rotation for visual appeal
    final pulse1 = 1.0 + sin(_hoverTime * 5) * 0.1;
    final pulse2 = 1.0 + sin(_hoverTime * 8) * 0.05;
    final scale = (pulse1 + pulse2) / 2;
    final rotation = _hoverTime * 2; // Slow rotation

    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.rotate(rotation);
    canvas.scale(scale, scale);

    // Enhanced glow with pulsing intensity
    final glowIntensity = 0.6 + sin(_hoverTime * 6) * 0.2;
    final glowPaint = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 * glowIntensity);

    if (lootType == LootType.gold) {
      _drawGold(canvas, glowPaint);
    } else if (powerUpType != null) {
      _drawPowerUp(canvas, glowPaint);
    }

    canvas.restore();
  }

  void _drawGold(Canvas canvas, Paint glowPaint) {
    glowPaint.color = GameColors.goldCoin.withValues(alpha: 0.6);
    canvas.drawCircle(Offset.zero, 12, glowPaint);

    final paint = Paint()
      ..color = GameColors.goldCoin
      ..style = PaintingStyle.fill;

    // Rotating effect (3D-ish flip)
    final width = 12 * cos(_hoverTime * 2);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: width.abs() + 4,
      height: 18,
    );

    canvas.drawOval(rect, paint);

    // Shine
    final shinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    if (width.abs() > 4) {
      canvas.drawOval(rect.deflate(2), shinePaint);
    }
  }

  void _drawPowerUp(Canvas canvas, Paint glowPaint) {
    final color = _getPowerUpColor(powerUpType!);
    glowPaint.color = color.withValues(alpha: 0.6);

    // Background glow/circle
    canvas.drawCircle(Offset.zero, 16, glowPaint);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Draw specific icon
    switch (powerUpType!) {
      case PowerUpType.speed:
        _drawWingIcon(canvas, paint);
        break;
      case PowerUpType.damage:
        _drawSwordIcon(canvas, paint);
        break;
      case PowerUpType.shield:
        _drawShieldIcon(canvas, paint);
        break;
      case PowerUpType.rapidFire:
        _drawLightningIcon(canvas, paint);
        break;
      case PowerUpType.spreadShot:
        _drawSpreadIcon(canvas, paint);
        break;
      case PowerUpType.health:
        _drawHealthIcon(canvas, paint);
        break;
      case PowerUpType.magnet:
        _drawMagnetIcon(canvas, paint);
        break;
    }
  }

  void _drawHealthIcon(Canvas canvas, Paint paint) {
    // Heart shape
    final path = Path();
    path.moveTo(0, 2);
    path.cubicTo(0, 2, -1, -4, -5, -4);
    path.cubicTo(-9, -4, -9, 1, -9, 1);
    path.cubicTo(-9, 6, 0, 10, 0, 10);
    path.cubicTo(0, 10, 9, 6, 9, 1);
    path.cubicTo(9, 1, 9, -4, 5, -4);
    path.cubicTo(1, -4, 0, 2, 0, 2);

    // Scale down slightly as it's big
    canvas.save();
    canvas.scale(0.8);
    canvas.translate(0, -2);
    canvas.drawPath(path, paint..style = PaintingStyle.fill); // Fill heart
    canvas.restore();
  }

  void _drawWingIcon(Canvas canvas, Paint paint) {
    // Wing/Speed Arrow
    final path = Path();
    path.moveTo(-8, 4);
    path.quadraticBezierTo(0, 8, 8, 4); // Bottom curve
    path.lineTo(0, -8); // Tip
    path.close();

    canvas.drawPath(path, paint);

    // Inner detail
    canvas.drawLine(
      const Offset(0, -2),
      const Offset(0, 6),
      paint..strokeWidth = 1.5,
    );
  }

  void _drawSwordIcon(Canvas canvas, Paint paint) {
    // Sword
    canvas.drawLine(const Offset(0, -8), const Offset(0, 6), paint); // Blade
    canvas.drawLine(
      const Offset(-4, 2),
      const Offset(4, 2),
      paint,
    ); // Crossguard
    canvas.drawLine(const Offset(0, 6), const Offset(0, 9), paint); // Hilt
  }

  void _drawShieldIcon(Canvas canvas, Paint paint) {
    // Shield shape
    final path = Path();
    path.moveTo(-6, -6);
    path.lineTo(6, -6);
    path.lineTo(6, 0);
    path.quadraticBezierTo(0, 8, -6, 0);
    path.close();

    canvas.drawPath(path, paint);

    // Cross on shield
    paint.strokeWidth = 1.5;
    canvas.drawLine(const Offset(-3, -2), const Offset(3, -2), paint);
    canvas.drawLine(const Offset(0, -5), const Offset(0, 3), paint);
  }

  void _drawLightningIcon(Canvas canvas, Paint paint) {
    // Lightning bolt
    final path = Path();
    path.moveTo(2, -8);
    path.lineTo(-4, 0);
    path.lineTo(0, 0); // Middle point
    path.lineTo(-2, 8);
    path.lineTo(4, 0);
    path.lineTo(0, 0);
    path.close();
    // Simplified zigzag
    final zigzag = Path();
    zigzag.moveTo(3, -7);
    zigzag.lineTo(-3, -1);
    zigzag.lineTo(2, -1);
    zigzag.lineTo(-2, 7);

    canvas.drawPath(zigzag, paint);
  }

  void _drawSpreadIcon(Canvas canvas, Paint paint) {
    // Three arrows/lines fanning out
    canvas.drawLine(const Offset(0, 4), const Offset(0, -6), paint); // Center

    canvas.save();
    canvas.rotate(-0.5); // Left
    canvas.drawLine(const Offset(0, 4), const Offset(0, -5), paint);
    canvas.restore();

    canvas.save();
    canvas.rotate(0.5); // Right
    canvas.drawLine(const Offset(0, 4), const Offset(0, -5), paint);
    canvas.restore();
  }

  void _drawMagnetIcon(Canvas canvas, Paint paint) {
    // Magnet/U-shaped icon
    final path = Path();
    // Left side
    path.moveTo(-6, -6);
    path.lineTo(-6, 4);
    // Bottom curve
    path.quadraticBezierTo(-6, 8, -2, 8);
    path.quadraticBezierTo(2, 8, 6, 8);
    path.quadraticBezierTo(6, 4, 6, 4);
    // Right side
    path.lineTo(6, -6);
    // Top curve
    path.quadraticBezierTo(6, -10, 2, -10);
    path.quadraticBezierTo(-2, -10, -6, -10);
    path.quadraticBezierTo(-6, -6, -6, -6);
    path.close();
    
    canvas.drawPath(path, paint);
    
    // Magnetic field lines
    paint.strokeWidth = 1.5;
    for (int i = -4; i <= 4; i += 2) {
      canvas.drawLine(
        Offset(i.toDouble(), -8),
        Offset(i.toDouble(), -12),
        paint,
      );
    }
  }

  Color _getPowerUpColor(PowerUpType type) {
    switch (type) {
      case PowerUpType.spreadShot:
        return GameColors.spreadPowerUp;
      case PowerUpType.rapidFire:
        return GameColors.rapidPowerUp;
      case PowerUpType.shield:
        return GameColors.shieldPowerUp;
      case PowerUpType.speed:
        return GameColors.speedPowerUp;
      case PowerUpType.damage:
        return GameColors.damagePowerUp;
      case PowerUpType.health:
        return GameColors.healthPowerUp;
      case PowerUpType.magnet:
        return GameColors.magnetPowerUp;
    }
  }
}
