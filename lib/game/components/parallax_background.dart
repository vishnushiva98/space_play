/// Parallax starfield background - layered scrolling stars
/// Creates depth effect with multiple layers moving at different speeds

library;

import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

/// Star data for rendering
class Star {
  double x;
  double y;
  double size;
  double brightness;
  int layer; // 0 = far, 1 = mid, 2 = near

  Star({
    required this.x,
    required this.y,
    required this.size,
    required this.brightness,
    required this.layer,
  });
}

/// Parallax starfield background component
class StarfieldBackground extends Component with HasGameReference {
  final List<Star> _stars = [];
  final Random _random = Random();

  // Layer speeds (pixels per second)
  static const List<double> _layerSpeeds = [20, 50, 100];
  static const List<int> _starsPerLayer = [100, 60, 30];

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _generateStars();
  }

  /// Generate stars for all layers
  void _generateStars() {
    _stars.clear();

    for (int layer = 0; layer < 3; layer++) {
      final count = _starsPerLayer[layer];
      for (int i = 0; i < count; i++) {
        _stars.add(_createStar(layer, randomY: true));
      }
    }
  }

  /// Create a single star
  Star _createStar(int layer, {bool randomY = false}) {
    final screenWidth = game.size.x;
    final screenHeight = game.size.y;

    // Size based on layer (far = small, near = big)
    final baseSize = 1.0 + layer * 0.8;
    final size = baseSize + _random.nextDouble() * 1.5;

    // Brightness based on layer
    final baseBrightness = 0.3 + layer * 0.25;
    final brightness = baseBrightness + _random.nextDouble() * 0.2;

    return Star(
      x: _random.nextDouble() * screenWidth,
      y: randomY
          ? _random.nextDouble() * screenHeight
          : -size, // Start above screen
      size: size,
      brightness: brightness,
      layer: layer,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);

    final screenHeight = game.size.y;
    final screenWidth = game.size.x;

    // Update each star
    for (final star in _stars) {
      // Move down based on layer speed
      star.y += _layerSpeeds[star.layer] * dt;

      // Wrap around when off screen
      if (star.y > screenHeight + star.size) {
        star.y = -star.size;
        star.x = _random.nextDouble() * screenWidth;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Sort by layer for proper depth rendering
    final sortedStars = List<Star>.from(_stars)
      ..sort((a, b) => a.layer.compareTo(b.layer));

    for (final star in sortedStars) {
      final color = Color.fromRGBO(255, 255, 255, star.brightness);
      final paint = Paint()..color = color;

      // Draw star with glow for larger ones
      if (star.layer == 2) {
        // Near layer - add glow
        final glowPaint = Paint()
          ..color = color.withValues(alpha: star.brightness * 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
        canvas.drawCircle(Offset(star.x, star.y), star.size * 2, glowPaint);
      }

      canvas.drawCircle(Offset(star.x, star.y), star.size, paint);
    }

    // Draw occasional nebula clouds (mid layer)
    _drawNebulaClouds(canvas);
  }

  /// Draw subtle nebula clouds for atmosphere
  void _drawNebulaClouds(Canvas canvas) {
    // Use time-based animation for slow drift
    final time = DateTime.now().millisecondsSinceEpoch / 10000.0;

    // Purple/blue nebula hints
    final nebulaColor1 = const Color(0xFF2A1B4D).withValues(alpha: 0.1);
    final nebulaColor2 = const Color(0xFF1B3D4D).withValues(alpha: 0.08);

    final screenWidth = game.size.x;
    final screenHeight = game.size.y;

    // Draw a few large gradient circles
    final nebulaPaint1 = Paint()
      ..color = nebulaColor1
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80);

    final nebulaPaint2 = Paint()
      ..color = nebulaColor2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 100);

    canvas.drawCircle(
      Offset(screenWidth * 0.2, screenHeight * (0.3 + _sin(time) * 0.05)),
      200,
      nebulaPaint1,
    );

    canvas.drawCircle(
      Offset(screenWidth * 0.8, screenHeight * (0.6 + _sin(time + 1.5) * 0.05)),
      250,
      nebulaPaint2,
    );
  }

  double _sin(double x) {
    x = x % (2 * 3.14159265359);
    double result = x;
    double term = x;
    for (int i = 1; i <= 10; i++) {
      term *= -x * x / ((2 * i) * (2 * i + 1));
      result += term;
    }
    return result;
  }
}
