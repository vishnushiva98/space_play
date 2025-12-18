/// Settings overlay - audio and control configuration
/// Persists settings with shared_preferences

library;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main_game.dart';
import '../systems/audio_system.dart';

/// Settings screen overlay
class SettingsOverlay extends StatefulWidget {
  final SpaceShooterGame game;

  const SettingsOverlay({super.key, required this.game});

  @override
  State<SettingsOverlay> createState() => _SettingsOverlayState();
}

class _SettingsOverlayState extends State<SettingsOverlay> {
  double _musicVolume = 0.7;
  double _sfxVolume = 1.0;
  bool _isMuted = false;
  int _controlScheme = 0; // 0 = touch, 1 = tilt
  int _graphicsQuality = 1; // 0 = low, 1 = med, 2 = high

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _musicVolume = prefs.getDouble('musicVolume') ?? 0.7;
      _sfxVolume = prefs.getDouble('sfxVolume') ?? 1.0;
      _isMuted = prefs.getBool('isMuted') ?? false;
      _controlScheme = prefs.getInt('controlScheme') ?? 0;
      _graphicsQuality = prefs.getInt('graphicsQuality') ?? 1;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('musicVolume', _musicVolume);
    await prefs.setDouble('sfxVolume', _sfxVolume);
    await prefs.setBool('isMuted', _isMuted);
    await prefs.setInt('controlScheme', _controlScheme);
    await prefs.setInt('graphicsQuality', _graphicsQuality);

    // Apply audio settings
    final audio = AudioSystem();
    await audio.setMusicVolume(_musicVolume);
    audio.setSfxVolume(_sfxVolume);
    await audio.setMuted(_isMuted);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF0D0D1A).withValues(alpha: 0.95),
            const Color(0xFF1A1A2E).withValues(alpha: 0.95),
          ],
        ),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Header
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        _saveSettings();
                        widget.game.overlays.remove('Settings');
                      },
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const Expanded(
                      child: Text(
                        'SETTINGS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.cyan,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48), // Balance the back button
                  ],
                ),
                const SizedBox(height: 40),

                // Settings sections
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Audio section
                        _buildSectionTitle('AUDIO'),
                        const SizedBox(height: 16),
                        _buildSlider(
                          label: 'Music',
                          value: _musicVolume,
                          icon: Icons.music_note,
                          onChanged: (value) {
                            setState(() => _musicVolume = value);
                          },
                        ),
                        _buildSlider(
                          label: 'Sound Effects',
                          value: _sfxVolume,
                          icon: Icons.volume_up,
                          onChanged: (value) {
                            setState(() => _sfxVolume = value);
                          },
                        ),
                        _buildToggle(
                          label: 'Mute All',
                          value: _isMuted,
                          onChanged: (value) {
                            setState(() => _isMuted = value);
                          },
                        ),

                        const SizedBox(height: 32),

                        // Controls section
                        _buildSectionTitle('CONTROLS'),
                        const SizedBox(height: 16),
                        _buildOptionSelector(
                          label: 'Control Scheme',
                          options: const ['Touch Joystick', 'Tilt'],
                          selectedIndex: _controlScheme,
                          onChanged: (index) {
                            setState(() => _controlScheme = index);
                          },
                        ),

                        const SizedBox(height: 32),

                        // Graphics section
                        _buildSectionTitle('GRAPHICS'),
                        const SizedBox(height: 16),
                        _buildOptionSelector(
                          label: 'Quality',
                          options: const ['Low', 'Medium', 'High'],
                          selectedIndex: _graphicsQuality,
                          onChanged: (index) {
                            setState(() => _graphicsQuality = index);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.purple.shade300,
        fontSize: 14,
        fontWeight: FontWeight.bold,
        letterSpacing: 2,
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required IconData icon,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.white54, size: 20),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(color: Colors.white70)),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                activeTrackColor: Colors.cyan,
                inactiveTrackColor: Colors.white24,
                thumbColor: Colors.cyan,
                overlayColor: Colors.cyan.withValues(alpha: 0.2),
              ),
              child: Slider(value: value, onChanged: onChanged),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              '${(value * 100).toInt()}%',
              style: const TextStyle(color: Colors.white54),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggle({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            value ? Icons.volume_off : Icons.volume_up,
            color: Colors.white54,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.white70)),
          ),
          Switch(value: value, onChanged: onChanged, activeColor: Colors.cyan),
        ],
      ),
    );
  }

  Widget _buildOptionSelector({
    required String label,
    required List<String> options,
    required int selectedIndex,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        Row(
          children: List.generate(options.length, (index) {
            final isSelected = index == selectedIndex;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(index),
                child: Container(
                  margin: EdgeInsets.only(
                    right: index < options.length - 1 ? 8 : 0,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.cyan.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected ? Colors.cyan : Colors.white24,
                    ),
                  ),
                  child: Text(
                    options[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isSelected ? Colors.cyan : Colors.white54,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
