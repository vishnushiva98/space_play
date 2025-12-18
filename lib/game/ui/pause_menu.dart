/// Pause menu overlay - Resume, Restart, Quit options
/// Semi-transparent overlay with blur effect

library;

import 'dart:ui';

import 'package:flutter/material.dart';

import '../main_game.dart';

/// Pause menu overlay
class PauseMenuOverlay extends StatelessWidget {
  final SpaceShooterGame game;

  const PauseMenuOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(32),
            margin: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E).withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.cyan.withValues(alpha: 0.3),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyan.withValues(alpha: 0.1),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pause icon
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.cyan, width: 2),
                  ),
                  child: const Icon(Icons.pause, color: Colors.cyan, size: 40),
                ),
                const SizedBox(height: 24),
                const Text(
                  'PAUSED',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 32),
                // Resume button
                _buildButton(
                  label: 'RESUME',
                  icon: Icons.play_arrow,
                  color: Colors.green,
                  onTap: () => game.resumeGame(),
                ),
                const SizedBox(height: 12),
                // Restart button
                _buildButton(
                  label: 'RESTART',
                  icon: Icons.refresh,
                  color: Colors.orange,
                  onTap: () {
                    game.resumeGame();
                    game.startGame();
                  },
                ),
                const SizedBox(height: 12),
                // Quit button
                _buildButton(
                  label: 'QUIT',
                  icon: Icons.home,
                  color: Colors.red,
                  onTap: () {
                    game.resumeGame();
                    game.showMainMenu();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 180,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.3),
              color.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
