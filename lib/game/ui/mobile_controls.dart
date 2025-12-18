/// Mobile Controls - Virtual joystick and fire button for touch devices
/// Beautiful, responsive controls for mobile gameplay

library;

import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main_game.dart';

/// Mobile controls overlay with joystick and fire button
class MobileControlsOverlay extends StatefulWidget {
  final SpaceShooterGame game;

  const MobileControlsOverlay({super.key, required this.game});

  @override
  State<MobileControlsOverlay> createState() => _MobileControlsOverlayState();
}

class _MobileControlsOverlayState extends State<MobileControlsOverlay>
    with TickerProviderStateMixin {
  // Joystick state
  Offset _joystickCenter = Offset.zero;
  Offset _joystickPosition = Offset.zero;
  bool _joystickActive = false;
  
  // Fire button state
  bool _fireButtonPressed = false;
  
  // Animation controllers
  late AnimationController _fireGlowController;
  late AnimationController _joystickPulseController;
  
  // Joystick configuration
  static const double joystickBaseRadius = 70;
  static const double joystickKnobRadius = 30;
  static const double joystickDeadZone = 10;

  @override
  void initState() {
    super.initState();
    _fireGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _joystickPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _fireGlowController.dispose();
    _joystickPulseController.dispose();
    super.dispose();
  }

  void _handleJoystickStart(Offset localPosition) {
    // Light haptic feedback when starting to move
    HapticFeedback.selectionClick();
    setState(() {
      _joystickActive = true;
      _joystickCenter = localPosition;
      _joystickPosition = localPosition;
    });
  }

  void _handleJoystickUpdate(Offset localPosition) {
    if (!_joystickActive) return;
    
    final delta = localPosition - _joystickCenter;
    final distance = delta.distance;
    
    Offset clampedPosition;
    if (distance > joystickBaseRadius) {
      // Clamp to the edge of the base
      final direction = delta / distance;
      clampedPosition = _joystickCenter + direction * joystickBaseRadius;
    } else {
      clampedPosition = localPosition;
    }
    
    setState(() {
      _joystickPosition = clampedPosition;
    });
    
    // Calculate movement direction
    final moveDelta = clampedPosition - _joystickCenter;
    if (moveDelta.distance > joystickDeadZone) {
      final direction = moveDelta / joystickBaseRadius;
      widget.game.player.setMoveDirection(Vector2(direction.dx, direction.dy));
    } else {
      widget.game.player.setMoveDirection(Vector2.zero());
    }
  }

  void _handleJoystickEnd() {
    setState(() {
      _joystickActive = false;
      _joystickPosition = _joystickCenter;
    });
    widget.game.player.setMoveDirection(Vector2.zero());
  }

  void _handleFireStart() {
    setState(() {
      _fireButtonPressed = true;
    });
    _fireGlowController.forward();
    // Haptic feedback
    HapticFeedback.lightImpact();
    widget.game.player.startFiring();
  }

  void _handleFireEnd() {
    setState(() {
      _fireButtonPressed = false;
    });
    _fireGlowController.reverse();
    widget.game.player.stopFiring();
  }

  @override
  Widget build(BuildContext context) {
    // Only show controls when game is playing
    if (widget.game.state != GameState.playing) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      child: IgnorePointer(
        ignoring: false,
        child: Stack(
        children: [
          // Joystick Area (left side)
          Positioned(
            left: 20,
            bottom: 40,
            child: _buildJoystickArea(),
          ),
          
          // Fire Button (right side)
          Positioned(
            right: 20,
            bottom: 40,
            child: _buildFireButton(),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildJoystickArea() {
    final containerSize = joystickBaseRadius * 2 + 40;
    final centerOffset = containerSize / 2;
    
    return GestureDetector(
      onPanStart: (details) => _handleJoystickStart(details.localPosition),
      onPanUpdate: (details) => _handleJoystickUpdate(details.localPosition),
      onPanEnd: (_) => _handleJoystickEnd(),
      onPanCancel: () => _handleJoystickEnd(),
      child: AnimatedBuilder(
        animation: _joystickPulseController,
        builder: (context, child) {
          final pulseValue = _joystickPulseController.value;
          
          // Calculate knob position relative to container center
          Offset knobOffset;
          if (_joystickActive) {
            final delta = _joystickPosition - _joystickCenter;
            knobOffset = Offset(centerOffset + delta.dx, centerOffset + delta.dy);
          } else {
            knobOffset = Offset(centerOffset, centerOffset);
          }
          
          return Container(
            width: containerSize,
            height: containerSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.cyan.withOpacity(0.08 + pulseValue * 0.04),
                  Colors.transparent,
                ],
              ),
            ),
            child: Stack(
              children: [
                // Base joystick painter
                CustomPaint(
                  size: Size(containerSize, containerSize),
                  painter: JoystickPainter(
                    baseCenter: Offset(centerOffset, centerOffset),
                    knobCenter: knobOffset,
                    baseRadius: joystickBaseRadius,
                    knobRadius: joystickKnobRadius,
                    isActive: _joystickActive,
                    pulseValue: pulseValue,
                  ),
                ),
                // Label
                Positioned(
                  bottom: 5,
                  left: 0,
                  right: 0,
                  child: Text(
                    'MOVE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _joystickActive
                          ? Colors.cyan
                          : Colors.cyan.withOpacity(0.5),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      shadows: [
                        Shadow(
                          color: Colors.cyan.withOpacity(0.5),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFireButton() {
    return Listener(
      onPointerDown: (_) => _handleFireStart(),
      onPointerUp: (_) => _handleFireEnd(),
      onPointerCancel: (_) => _handleFireEnd(),
      child: AnimatedBuilder(
        animation: Listenable.merge([_fireGlowController, _joystickPulseController]),
        builder: (context, child) {
          final fireValue = _fireGlowController.value;
          final pulseValue = _joystickPulseController.value;
          return Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                // Outer glow
                BoxShadow(
                  color: _fireButtonPressed
                      ? Colors.orange.withOpacity(0.7)
                      : Colors.red.withOpacity(0.2 + pulseValue * 0.15),
                  blurRadius: _fireButtonPressed ? 40 : 20,
                  spreadRadius: _fireButtonPressed ? 8 : 3,
                ),
                // Inner glow
                if (_fireButtonPressed)
                  BoxShadow(
                    color: Colors.yellow.withOpacity(0.5),
                    blurRadius: 25,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: CustomPaint(
              painter: FireButtonPainter(
                isPressed: _fireButtonPressed,
                pressValue: fireValue,
                pulseValue: pulseValue,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department,
                      size: _fireButtonPressed ? 48 : 42,
                      color: _fireButtonPressed
                          ? Colors.yellow
                          : Colors.orange.withOpacity(0.9),
                      shadows: [
                        Shadow(
                          color: _fireButtonPressed
                              ? Colors.orange
                              : Colors.red.withOpacity(0.5),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    Text(
                      'FIRE',
                      style: TextStyle(
                        color: _fireButtonPressed
                            ? Colors.yellow
                            : Colors.orange.withOpacity(0.8),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        shadows: [
                          Shadow(
                            color: _fireButtonPressed
                                ? Colors.orange
                                : Colors.red.withOpacity(0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Custom painter for the joystick
class JoystickPainter extends CustomPainter {
  final Offset baseCenter;
  final Offset knobCenter;
  final double baseRadius;
  final double knobRadius;
  final bool isActive;
  final double pulseValue;

  JoystickPainter({
    required this.baseCenter,
    required this.knobCenter,
    required this.baseRadius,
    required this.knobRadius,
    required this.isActive,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw outer ring (decorative)
    final outerRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = SweepGradient(
        colors: [
          Colors.cyan.withOpacity(0.3 + pulseValue * 0.2),
          Colors.blue.withOpacity(0.1),
          Colors.purple.withOpacity(0.3 + pulseValue * 0.2),
          Colors.cyan.withOpacity(0.3 + pulseValue * 0.2),
        ],
      ).createShader(Rect.fromCircle(center: baseCenter, radius: baseRadius + 10));
    canvas.drawCircle(baseCenter, baseRadius + 10, outerRingPaint);

    // Draw base background
    final baseBgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.cyan.withOpacity(isActive ? 0.15 : 0.08),
          Colors.blue.withOpacity(isActive ? 0.08 : 0.03),
          Colors.transparent,
        ],
        stops: const [0.0, 0.7, 1.0],
      ).createShader(Rect.fromCircle(center: baseCenter, radius: baseRadius));
    canvas.drawCircle(baseCenter, baseRadius, baseBgPaint);

    // Draw base border
    final baseBorderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = LinearGradient(
        colors: [
          Colors.cyan.withOpacity(isActive ? 0.8 : 0.4),
          Colors.blue.withOpacity(isActive ? 0.6 : 0.2),
          Colors.cyan.withOpacity(isActive ? 0.8 : 0.4),
        ],
      ).createShader(Rect.fromCircle(center: baseCenter, radius: baseRadius));
    canvas.drawCircle(baseCenter, baseRadius, baseBorderPaint);

    // Draw direction indicators
    _drawDirectionIndicators(canvas, baseCenter, baseRadius);

    // Draw center cross
    final crossPaint = Paint()
      ..color = Colors.cyan.withOpacity(0.3)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(baseCenter.dx - 15, baseCenter.dy),
      Offset(baseCenter.dx + 15, baseCenter.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(baseCenter.dx, baseCenter.dy - 15),
      Offset(baseCenter.dx, baseCenter.dy + 15),
      crossPaint,
    );

    // Draw knob shadow
    final knobShadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(knobCenter + const Offset(2, 2), knobRadius, knobShadowPaint);

    // Draw knob gradient background
    final knobBgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.3),
        colors: [
          isActive ? Colors.cyan : Colors.cyan.withOpacity(0.7),
          isActive ? Colors.blue : Colors.blue.withOpacity(0.5),
          isActive ? Colors.indigo : Colors.indigo.withOpacity(0.4),
        ],
      ).createShader(Rect.fromCircle(center: knobCenter, radius: knobRadius));
    canvas.drawCircle(knobCenter, knobRadius, knobBgPaint);

    // Draw knob highlight
    final highlightPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.5, -0.5),
        radius: 0.8,
        colors: [
          Colors.white.withOpacity(isActive ? 0.5 : 0.3),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: knobCenter, radius: knobRadius));
    canvas.drawCircle(knobCenter, knobRadius * 0.8, highlightPaint);

    // Draw knob border
    final knobBorderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(isActive ? 0.6 : 0.3),
          Colors.cyan.withOpacity(isActive ? 0.8 : 0.4),
        ],
      ).createShader(Rect.fromCircle(center: knobCenter, radius: knobRadius));
    canvas.drawCircle(knobCenter, knobRadius, knobBorderPaint);

    // Draw inner glow when active
    if (isActive) {
      final innerGlowPaint = Paint()
        ..color = Colors.cyan.withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawCircle(knobCenter, knobRadius + 3, innerGlowPaint);
    }
  }

  void _drawDirectionIndicators(Canvas canvas, Offset center, double radius) {
    final indicatorPaint = Paint()
      ..color = Colors.cyan.withOpacity(0.4)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final positions = [
      Offset(center.dx, center.dy - radius + 10), // Up
      Offset(center.dx, center.dy + radius - 10), // Down
      Offset(center.dx - radius + 10, center.dy), // Left
      Offset(center.dx + radius - 10, center.dy), // Right
    ];

    for (final pos in positions) {
      canvas.drawCircle(pos, 3, indicatorPaint);
    }
  }

  @override
  bool shouldRepaint(covariant JoystickPainter oldDelegate) {
    return oldDelegate.knobCenter != knobCenter ||
        oldDelegate.isActive != isActive ||
        oldDelegate.pulseValue != pulseValue;
  }
}

/// Custom painter for the fire button
class FireButtonPainter extends CustomPainter {
  final bool isPressed;
  final double pressValue;
  final double pulseValue;

  FireButtonPainter({
    required this.isPressed,
    required this.pressValue,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw outer decorative ring
    final outerRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = SweepGradient(
        colors: [
          Colors.red.withOpacity(0.4 + pulseValue * 0.2),
          Colors.orange.withOpacity(0.2),
          Colors.yellow.withOpacity(0.4 + pulseValue * 0.2),
          Colors.red.withOpacity(0.4 + pulseValue * 0.2),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius - 2, outerRingPaint);

    // Draw button background
    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.2, -0.2),
        colors: isPressed
            ? [
                Colors.orange.withOpacity(0.9),
                Colors.red.withOpacity(0.7),
                Colors.red.shade900.withOpacity(0.8),
              ]
            : [
                Colors.red.withOpacity(0.3 + pulseValue * 0.1),
                Colors.red.shade800.withOpacity(0.2),
                Colors.red.shade900.withOpacity(0.15),
              ],
      ).createShader(Rect.fromCircle(center: center, radius: radius - 5));
    canvas.drawCircle(center, radius - 5, bgPaint);

    // Draw inner ring
    final innerRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isPressed
            ? [
                Colors.yellow.withOpacity(0.8),
                Colors.orange.withOpacity(0.6),
              ]
            : [
                Colors.red.withOpacity(0.5),
                Colors.orange.withOpacity(0.3),
              ],
      ).createShader(Rect.fromCircle(center: center, radius: radius - 8));
    canvas.drawCircle(center, radius - 8, innerRingPaint);

    // Draw fire effect when pressed
    if (isPressed) {
      // Draw energy particles
      final random = Random(42); // Fixed seed for consistent look
      final particlePaint = Paint()
        ..color = Colors.yellow.withOpacity(0.6);
      
      for (int i = 0; i < 8; i++) {
        final angle = (i / 8) * 2 * pi + pressValue * pi;
        final particleRadius = radius - 20 - random.nextDouble() * 10;
        final particlePos = Offset(
          center.dx + cos(angle) * particleRadius,
          center.dy + sin(angle) * particleRadius,
        );
        canvas.drawCircle(particlePos, 2 + random.nextDouble() * 2, particlePaint);
      }
    }

    // Draw highlight
    final highlightPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.4, -0.4),
        radius: 0.6,
        colors: [
          Colors.white.withOpacity(isPressed ? 0.4 : 0.2),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius - 10));
    canvas.drawCircle(center, radius - 15, highlightPaint);
  }

  @override
  bool shouldRepaint(covariant FireButtonPainter oldDelegate) {
    return oldDelegate.isPressed != isPressed ||
        oldDelegate.pressValue != pressValue ||
        oldDelegate.pulseValue != pulseValue;
  }
}

