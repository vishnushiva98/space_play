/// Audio system - manages sound effects and background music
/// Uses programmatically generated audio signals instead of asset files

library;

import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'audio_generator.dart';

/// Sound effect types
enum SoundEffect { laser, explosion, thruster, hit, powerUp }

/// Manages game audio: SFX and music
class AudioSystem {
  static final AudioSystem _instance = AudioSystem._internal();
  factory AudioSystem() => _instance;
  AudioSystem._internal();

  // Audio players
  final AudioPlayer _musicPlayer = AudioPlayer();
  final Map<SoundEffect, AudioPlayer> _sfxPlayers = {};

  // Settings
  double _musicVolume = 0.7;
  double _sfxVolume = 1.0;
  bool _isMuted = false;

  // Getters
  double get musicVolume => _musicVolume;
  double get sfxVolume => _sfxVolume;
  bool get isMuted => _isMuted;

  /// Initialize audio system
  Future<void> initialize() async {
    // Pre-create SFX players for pooling
    for (final effect in SoundEffect.values) {
      _sfxPlayers[effect] = AudioPlayer();
    }

    // Set music to loop
    await _musicPlayer.setReleaseMode(ReleaseMode.loop);
  }

  /// Play a sound effect using programmatically generated audio
  Future<void> playSfx(SoundEffect effect) async {
    if (_isMuted) return;

    final player = _sfxPlayers[effect];
    if (player == null) return;

    try {
      await player.stop();
      await player.setVolume(_sfxVolume);
      
      // Generate audio signal based on effect type
      Uint8List audioData;
      switch (effect) {
        case SoundEffect.laser:
          audioData = AudioGenerator.generateLaser();
          break;
        case SoundEffect.explosion:
          audioData = AudioGenerator.generateExplosion();
          break;
        case SoundEffect.thruster:
          audioData = AudioGenerator.generateThruster();
          break;
        case SoundEffect.hit:
          audioData = AudioGenerator.generateHit();
          break;
        case SoundEffect.powerUp:
          audioData = AudioGenerator.generatePowerUp();
          break;
      }
      
      // Convert PCM to WAV format
      final Uint8List wavData = AudioGenerator.pcmToWav(audioData);
      
      // Play the generated audio
      await player.play(BytesSource(wavData));
    } catch (e) {
      // Silently ignore audio errors
      print('Audio playback error: $e');
    }
  }

  /// Start background music (optional - can be disabled)
  Future<void> playMusic() async {
    if (_isMuted) return;
    // Background music disabled - using only SFX
    // Can be implemented later with generated music if needed
  }

  /// Stop background music
  Future<void> stopMusic() async {
    await _musicPlayer.stop();
  }

  /// Pause all audio (for pause menu)
  Future<void> pauseAll() async {
    await _musicPlayer.pause();
    for (final player in _sfxPlayers.values) {
      await player.pause();
    }
  }

  /// Resume all audio
  Future<void> resumeAll() async {
    if (!_isMuted) {
      await _musicPlayer.resume();
    }
  }

  /// Set music volume (0.0 to 1.0)
  Future<void> setMusicVolume(double volume) async {
    _musicVolume = volume.clamp(0.0, 1.0);
    await _musicPlayer.setVolume(_musicVolume);
  }

  /// Set SFX volume (0.0 to 1.0)
  void setSfxVolume(double volume) {
    _sfxVolume = volume.clamp(0.0, 1.0);
  }

  /// Toggle mute
  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    if (_isMuted) {
      await pauseAll();
    } else {
      await resumeAll();
    }
  }

  /// Set mute state
  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
    if (_isMuted) {
      await pauseAll();
    } else {
      await resumeAll();
    }
  }

  /// Dispose audio resources
  Future<void> dispose() async {
    await _musicPlayer.dispose();
    for (final player in _sfxPlayers.values) {
      await player.dispose();
    }
    _sfxPlayers.clear();
  }
}
