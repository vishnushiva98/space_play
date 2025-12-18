/// Main menu overlay - title screen with Play, Settings, Credits, Exit
/// Modern dark theme with glassmorphism effects

library;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main_game.dart';

/// Main menu overlay
class MainMenuOverlay extends StatelessWidget {
  final SpaceShooterGame game;

  const MainMenuOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D0D1A), Color(0xFF1A1A2E), Color(0xFF0D0D1A)],
        ),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Title
                _buildTitle(),
                const SizedBox(height: 60),
                // Menu buttons
                _buildMenuButton(
                  icon: Icons.play_arrow,
                  label: 'PLAY',
                  color: Colors.cyan,
                  onTap: () => game.startGame(),
                ),
                const SizedBox(height: 16),
                _buildMenuButton(
                  icon: Icons.settings,
                  label: 'SETTINGS',
                  color: Colors.purple,
                  onTap: () => game.overlays.add('Settings'),
                ),
                const SizedBox(height: 16),
                _buildMenuButton(
                  icon: Icons.info_outline,
                  label: 'CREDITS',
                  color: Colors.amber,
                  onTap: () => _showCredits(context),
                ),
                const SizedBox(height: 16),
                _buildMenuButton(
                  icon: Icons.exit_to_app,
                  label: 'EXIT',
                  color: Colors.red,
                  onTap: () => SystemNavigator.pop(),
                ),
                const SizedBox(height: 40),
                // Version
                Text(
                  'v1.0.0',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.3),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Colors.cyan, Colors.purple, Colors.cyan],
      ).createShader(bounds),
      child: const Column(
        children: [
          Text(
            'SPACE',
            style: TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.w900,
              letterSpacing: 12,
              color: Colors.white,
              shadows: [Shadow(color: Colors.cyan, blurRadius: 20)],
            ),
          ),
          Text(
            'SHOOTER',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w300,
              letterSpacing: 16,
              color: Colors.white,
              shadows: [Shadow(color: Colors.purple, blurRadius: 20)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.2),
              color.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.5), width: 1),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.2),
              blurRadius: 15,
              spreadRadius: -5,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCredits(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.cyan, width: 1),
        ),
        title: const Text(
          'CREDITS',
          style: TextStyle(color: Colors.cyan),
          textAlign: TextAlign.center,
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Space Shooter',
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
            SizedBox(height: 16),
            Text(
              'Built with Flutter + Flame',
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 8),
            Text('© 2024', style: TextStyle(color: Colors.white54)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CLOSE', style: TextStyle(color: Colors.cyan)),
          ),
        ],
      ),
    );
  }
}
