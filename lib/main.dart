/// Space Shooter - A cross-platform 2D space shooter game
/// Built with Flutter and Flame game engine

library;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/main_game.dart';
import 'game/systems/audio_system.dart';
import 'game/ui/hud.dart';
import 'game/ui/menu.dart';
import 'game/ui/settings.dart';
import 'game/ui/pause_menu.dart';
import 'game/ui/game_over.dart';
import 'game/ui/mobile_controls.dart';

void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations (portrait for mobile)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set fullscreen mode
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // Initialize audio system
  final audioSystem = AudioSystem();
  await audioSystem.initialize();

  // Run the app
  runApp(const SpaceShooterApp());
}

/// Main application widget
class SpaceShooterApp extends StatelessWidget {
  const SpaceShooterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Space Shooter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFF0A0A1A),
      ),
      home: const GameScreen(),
    );
  }
}

/// Game screen with Flame GameWidget
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late SpaceShooterGame _game;

  @override
  void initState() {
    super.initState();
    _game = SpaceShooterGame();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameWidget<SpaceShooterGame>(
        game: _game,
        overlayBuilderMap: {
          'MainMenu': (context, game) => MainMenuOverlay(game: game),
          'HUD': (context, game) => HudOverlay(game: game),
          'Settings': (context, game) => SettingsOverlay(game: game),
          'PauseMenu': (context, game) => PauseMenuOverlay(game: game),
          'GameOver': (context, game) => GameOverOverlay(game: game),
          'MobileControls': (context, game) => MobileControlsOverlay(game: game),
        },
        initialActiveOverlays: const ['MainMenu'],
        loadingBuilder: (context) => Container(
          color: const Color(0xFF0A0A1A),
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.cyan),
                SizedBox(height: 20),
                Text(
                  'LOADING...',
                  style: TextStyle(
                    color: Colors.cyan,
                    fontSize: 16,
                    letterSpacing: 4,
                  ),
                ),
              ],
            ),
          ),
        ),
        errorBuilder: (context, error) => Container(
          color: const Color(0xFF0A0A1A),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Error: $error',
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
