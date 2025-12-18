# Space Shooter

A cross-platform 2D space shooter game built with **Flutter** and **Flame** game engine. Runs on Windows, Android, and iOS.

## Features

- 🎮 **Jetpack Fighter** - Move freely on X/Y plane with inertia physics
- 👾 **Multiple Enemy Types** - Scout, Interceptor, and Mothership with distinct AI patterns
- 🌊 **Wave System** - Progressive difficulty with increasing enemy counts
- ⚡ **Power-ups** - Spread shot, rapid fire, shield, and health packs
- 🎯 **Score System** - Points, lives, and high score tracking
- 🎨 **Parallax Background** - Layered starfield with nebula effects
- 🔊 **Audio** - Sound effects and background music with volume controls
- ⚙️ **Settings** - Persistent audio, controls, and graphics options

## Requirements

- Flutter SDK 3.0+
- Dart 3.0+
- Windows/Android/iOS development setup

## Getting Started

### 1. Install Dependencies

```powershell
cd c:\Users\User\Documents\personal\play
flutter pub get
```

### 2. Run on Windows

```powershell
flutter run -d windows
```

### 3. Run on Android

```powershell
flutter run -d android
```

### 4. Run on iOS

```bash
flutter run -d ios
```

## Controls

### Desktop (Windows)
- **Movement**: WASD or Arrow keys
- **Fire**: Space or Left Mouse Button
- **Pause**: Escape

### Mobile (Android/iOS)
- **Movement**: Virtual joystick (bottom-left)
- **Fire**: Fire button (bottom-right)
- **Pause**: Pause button (top-right)

## Project Structure

```
lib/
├── main.dart                 # Entry point
├── game/
│   ├── main_game.dart       # FlameGame implementation
│   ├── game_controller.dart # Game state management
│   ├── entities/
│   │   ├── player.dart      # Player ship
│   │   ├── enemy.dart       # Enemy types & AI
│   │   ├── projectile.dart  # Bullets
│   │   └── powerup.dart     # Power-up collectibles
│   ├── systems/
│   │   ├── spawn_system.dart   # Wave spawner
│   │   ├── audio_system.dart   # Sound management
│   │   └── input_system.dart   # Input abstraction
│   ├── components/
│   │   └── parallax_background.dart  # Starfield
│   └── ui/
│       ├── hud.dart         # In-game HUD
│       ├── menu.dart        # Main menu
│       ├── settings.dart    # Settings screen
│       ├── pause_menu.dart  # Pause overlay
│       └── game_over.dart   # Game over screen
└── utils/
    ├── constants.dart       # Game configuration
    ├── assets.dart          # Asset paths
    └── object_pool.dart     # Memory optimization

assets/
├── sprites/                 # Sprite sheets
├── bg/                      # Background layers
└── audio/                   # Sound files
```

## Testing

### Run Unit Tests

```powershell
flutter test test/game_logic_test.dart
```

### Testing Checklist

- [ ] Player movement feels responsive (keyboard & touch)
- [ ] Bullets fire correctly (single and spread)
- [ ] Enemies spawn and follow movement patterns
- [ ] Collision detection works (bullets hit enemies, enemies hit player)
- [ ] Score increments on enemy kill
- [ ] Power-ups apply and expire correctly
- [ ] Pause/resume works without issues
- [ ] Settings persist between sessions
- [ ] 60 FPS maintained during gameplay
- [ ] No memory leaks (bullet/enemy count stable)

## Build for Release

### Windows

```powershell
flutter build windows --release
```

### Android

```powershell
flutter build apk --release
```

### iOS

```bash
flutter build ios --release
```

## Gameplay Values

Values can be tuned in `lib/utils/constants.dart`:

| Parameter | Value |
|-----------|-------|
| Player Speed | 380 px/s |
| Player Health | 100 HP |
| Player Lives | 3 |
| Fire Rate | 4 shots/sec |
| Scout HP | 15 |
| Interceptor HP | 35 |
| Mothership HP | 250 |
| Base Wave Size | 6 enemies |

## Adding Custom Assets

Replace placeholder sprites with custom art:

1. Add sprite sheets to `assets/sprites/`
2. Add backgrounds to `assets/bg/`
3. Add audio files to `assets/audio/`
4. Update `lib/utils/assets.dart` if paths change

### Recommended Asset Formats

- **Sprites**: PNG with transparency (128×128 or 256×256)
- **Backgrounds**: PNG, seamless horizontal tiling
- **Audio**: OGG (recommended) or WAV

## License

MIT License
