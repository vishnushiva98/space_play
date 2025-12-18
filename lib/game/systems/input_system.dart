/// Input system - unified input abstraction for all platforms
/// Supports keyboard, mouse, touch, and gamepad

library;

import 'package:flame/components.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import '../main_game.dart';

/// Input action types
enum InputAction { moveUp, moveDown, moveLeft, moveRight, fire, pause }

/// Unified input manager
class InputSystem extends Component with HasGameReference<SpaceShooterGame> {
  // Current input state
  final Set<InputAction> _activeActions = {};
  final Vector2 _moveDirection = Vector2.zero();

  // Touch/joystick state
  Vector2? _joystickCenter;
  Vector2? _joystickPosition;
  static const double _joystickRadius = 60;
  bool _isTouchFiring = false;

  // Getters
  Vector2 get moveDirection => _moveDirection;
  bool get isFiring =>
      _activeActions.contains(InputAction.fire) || _isTouchFiring;

  /// Process keyboard event
  void handleKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    _activeActions.clear();
    _moveDirection.setZero();

    // Movement keys
    if (keysPressed.contains(LogicalKeyboardKey.keyW) ||
        keysPressed.contains(LogicalKeyboardKey.arrowUp)) {
      _activeActions.add(InputAction.moveUp);
      _moveDirection.y -= 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.keyS) ||
        keysPressed.contains(LogicalKeyboardKey.arrowDown)) {
      _activeActions.add(InputAction.moveDown);
      _moveDirection.y += 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.keyA) ||
        keysPressed.contains(LogicalKeyboardKey.arrowLeft)) {
      _activeActions.add(InputAction.moveLeft);
      _moveDirection.x -= 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.keyD) ||
        keysPressed.contains(LogicalKeyboardKey.arrowRight)) {
      _activeActions.add(InputAction.moveRight);
      _moveDirection.x += 1;
    }

    // Fire
    if (keysPressed.contains(LogicalKeyboardKey.space)) {
      _activeActions.add(InputAction.fire);
    }

    // Normalize direction
    if (_moveDirection.length > 0) {
      _moveDirection.normalize();
    }
  }

  /// Handle mouse/touch down for fire button area
  void handlePointerDown(PointerDownEvent event) {
    final position = Vector2(event.localPosition.dx, event.localPosition.dy);

    // Check if in joystick area (bottom left quarter)
    if (position.x < game.size.x * 0.4 && position.y > game.size.y * 0.6) {
      _joystickCenter = position.clone();
      _joystickPosition = position.clone();
    }
    // Check if in fire button area (bottom right quarter)
    else if (position.x > game.size.x * 0.6 && position.y > game.size.y * 0.6) {
      _isTouchFiring = true;
    }
  }

  /// Handle pointer move for joystick
  void handlePointerMove(PointerMoveEvent event) {
    if (_joystickCenter != null) {
      _joystickPosition = Vector2(
        event.localPosition.dx,
        event.localPosition.dy,
      );

      // Calculate direction from center
      final delta = _joystickPosition! - _joystickCenter!;
      final distance = delta.length;

      if (distance > _joystickRadius) {
        delta.normalize();
        delta.scale(_joystickRadius);
        _joystickPosition = _joystickCenter! + delta;
      }

      // Update move direction
      if (distance > 10) {
        // Dead zone
        _moveDirection.setFrom(delta.normalized());
      } else {
        _moveDirection.setZero();
      }
    }
  }

  /// Handle pointer up
  void handlePointerUp(PointerUpEvent event) {
    _joystickCenter = null;
    _joystickPosition = null;
    _moveDirection.setZero();
    _isTouchFiring = false;
  }

  /// Get joystick center for rendering (null if not active)
  Vector2? get joystickCenter => _joystickCenter;

  /// Get joystick position for rendering (null if not active)
  Vector2? get joystickPosition => _joystickPosition;

  /// Check if an action is currently active
  bool isActionActive(InputAction action) => _activeActions.contains(action);
}
