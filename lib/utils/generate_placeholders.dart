/// Utility script to generate placeholder images
/// Run with: dart run lib/utils/generate_placeholders.dart

import 'dart:io';
import 'dart:typed_data';

void main() async {
  print('Generating placeholder assets...');

  // Create simple 1x1 transparent PNGs for missing assets
  // These are minimal placeholders that won't cause load errors

  final placeholderPng = _createMinimalPng();

  // Power-ups
  await File('assets/sprites/powerup_shield.png').writeAsBytes(placeholderPng);
  await File('assets/sprites/powerup_spread.png').writeAsBytes(placeholderPng);
  await File('assets/sprites/powerup_rapid.png').writeAsBytes(placeholderPng);
  await File('assets/sprites/powerup_health.png').writeAsBytes(placeholderPng);

  // Backgrounds
  await File('assets/bg/starfield_far.png').writeAsBytes(placeholderPng);
  await File('assets/bg/starfield_mid.png').writeAsBytes(placeholderPng);
  await File('assets/bg/starfield_near.png').writeAsBytes(placeholderPng);

  print('Created placeholder images!');
  print('');
  print('For audio, you can use free sound effects from:');
  print('- https://freesound.org');
  print('- https://opengameart.org');
  print('');
  print('Required audio files (OGG format):');
  print('- assets/audio/laser.ogg');
  print('- assets/audio/explosion.ogg');
  print('- assets/audio/thruster.ogg');
  print('- assets/audio/hit.ogg');
  print('- assets/audio/powerup.ogg');
  print('- assets/audio/music.ogg');
}

/// Creates a minimal valid 1x1 transparent PNG
Uint8List _createMinimalPng() {
  // Minimal valid PNG: 1x1 transparent pixel
  return Uint8List.fromList([
    // PNG signature
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    // IHDR chunk
    0x00, 0x00, 0x00, 0x0D, // length
    0x49, 0x48, 0x44, 0x52, // "IHDR"
    0x00, 0x00, 0x00, 0x01, // width: 1
    0x00, 0x00, 0x00, 0x01, // height: 1
    0x08, // bit depth: 8
    0x06, // color type: RGBA
    0x00, // compression
    0x00, // filter
    0x00, // interlace
    0x1F, 0x15, 0xC4, 0x89, // CRC
    // IDAT chunk (compressed image data)
    0x00, 0x00, 0x00, 0x0A, // length
    0x49, 0x44, 0x41, 0x54, // "IDAT"
    0x78, 0x9C, 0x62, 0x00, 0x00, 0x00, 0x01, 0x00, 0x01, // zlib compressed
    0x21, 0x24, 0x60, 0x5C, // CRC
    // IEND chunk
    0x00, 0x00, 0x00, 0x00, // length
    0x49, 0x45, 0x4E, 0x44, // "IEND"
    0xAE, 0x42, 0x60, 0x82, // CRC
  ]);
}
