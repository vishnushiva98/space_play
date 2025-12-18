/// Audio Generator - creates programmatic audio signals
/// Generates tones and sound effects without requiring asset files

library;

import 'dart:math' as math;
import 'dart:typed_data';

/// Generates audio signals programmatically
class AudioGenerator {
  static const int sampleRate = 44100;
  static const int bitsPerSample = 16;
  static const int channels = 1; // Mono
  
  /// Generate a tone with frequency, duration, and envelope
  static Uint8List generateTone({
    required double frequency,
    required double duration,
    double volume = 0.5,
    String waveType = 'sine', // 'sine', 'square', 'sawtooth', 'triangle'
    double attackTime = 0.01,
    double decayTime = 0.1,
    double sustainLevel = 0.7,
    double releaseTime = 0.1,
  }) {
    final int samples = (sampleRate * duration).round();
    final int totalSamples = samples;
    final ByteData buffer = ByteData(totalSamples * 2); // 16-bit = 2 bytes per sample
    
    for (int i = 0; i < totalSamples; i++) {
      final double t = i / sampleRate;
      final double phase = 2.0 * math.pi * frequency * t;
      
      // Generate waveform
      double sample;
      switch (waveType) {
        case 'square':
          sample = math.sin(phase) > 0 ? 1.0 : -1.0;
          break;
        case 'sawtooth':
          sample = 2.0 * (t * frequency - (t * frequency).floor()) - 1.0;
          break;
        case 'triangle':
          sample = 2.0 * (2.0 * ((t * frequency) % 1.0) - 1.0).abs() - 1.0;
          break;
        default: // sine
          sample = math.sin(phase);
      }
      
      // Apply ADSR envelope
      double envelope = 1.0;
      final double currentTime = t;
      
      if (currentTime < attackTime) {
        envelope = currentTime / attackTime;
      } else if (currentTime < attackTime + decayTime) {
        final double decayProgress = (currentTime - attackTime) / decayTime;
        envelope = 1.0 - (1.0 - sustainLevel) * decayProgress;
      } else if (currentTime < duration - releaseTime) {
        envelope = sustainLevel;
      } else {
        final double releaseProgress = (currentTime - (duration - releaseTime)) / releaseTime;
        envelope = sustainLevel * (1.0 - releaseProgress);
      }
      
      sample *= volume * envelope;
      
      // Convert to 16-bit integer
      final int intSample = (sample * 32767).round().clamp(-32768, 32767);
      buffer.setInt16(i * 2, intSample, Endian.little);
    }
    
    return buffer.buffer.asUint8List();
  }
  
  /// Generate laser sound (high-pitched zap)
  static Uint8List generateLaser() {
    final double duration = 0.1;
    final int samples = (sampleRate * duration).round();
    final ByteData buffer = ByteData(samples * 2);
    
    for (int i = 0; i < samples; i++) {
      final double t = i / sampleRate;
      // Frequency sweep from high to low
      final double freq = 1200 - (t / duration) * 400;
      final double phase = 2.0 * math.pi * freq * t;
      
      // Quick attack, fast decay
      final double envelope = math.exp(-t * 30);
      double sample = math.sin(phase) * envelope * 0.3;
      
      final int intSample = (sample * 32767).round().clamp(-32768, 32767);
      buffer.setInt16(i * 2, intSample, Endian.little);
    }
    
    return buffer.buffer.asUint8List();
  }
  
  /// Generate explosion sound (low rumble with noise)
  static Uint8List generateExplosion() {
    final double duration = 0.3;
    final int samples = (sampleRate * duration).round();
    final ByteData buffer = ByteData(samples * 2);
    final math.Random random = math.Random();
    
    for (int i = 0; i < samples; i++) {
      final double t = i / sampleRate;
      
      // Low frequency rumble
      final double freq = 60 + (t / duration) * 40;
      final double phase = 2.0 * math.pi * freq * t;
      double sample = math.sin(phase) * 0.4;
      
      // Add noise
      sample += (random.nextDouble() * 2 - 1) * 0.3;
      
      // Envelope: quick attack, slow decay
      final double envelope = math.exp(-t * 4);
      sample *= envelope;
      
      final int intSample = (sample * 32767).round().clamp(-32768, 32767);
      buffer.setInt16(i * 2, intSample, Endian.little);
    }
    
    return buffer.buffer.asUint8List();
  }
  
  /// Generate hit sound (short click)
  static Uint8List generateHit() {
    final double duration = 0.05;
    final int samples = (sampleRate * duration).round();
    final ByteData buffer = ByteData(samples * 2);
    
    for (int i = 0; i < samples; i++) {
      final double t = i / sampleRate;
      // Sharp click with frequency sweep
      final double freq = 800 - (t / duration) * 600;
      final double phase = 2.0 * math.pi * freq * t;
      
      // Very quick envelope
      final double envelope = math.exp(-t * 50);
      double sample = math.sin(phase) * envelope * 0.2;
      
      final int intSample = (sample * 32767).round().clamp(-32768, 32767);
      buffer.setInt16(i * 2, intSample, Endian.little);
    }
    
    return buffer.buffer.asUint8List();
  }
  
  /// Generate power-up sound (ascending chime)
  static Uint8List generatePowerUp() {
    final double duration = 0.4;
    final int samples = (sampleRate * duration).round();
    final ByteData buffer = ByteData(samples * 2);
    
    for (int i = 0; i < samples; i++) {
      final double t = i / sampleRate;
      // Ascending frequency
      final double freq = 400 + (t / duration) * 300;
      final double phase = 2.0 * math.pi * freq * t;
      
      // Add harmonics for richer sound
      double sample = math.sin(phase) * 0.3;
      sample += math.sin(phase * 2) * 0.15;
      sample += math.sin(phase * 3) * 0.1;
      
      // Smooth envelope
      final double envelope = math.sin(t / duration * math.pi);
      sample *= envelope;
      
      final int intSample = (sample * 32767).round().clamp(-32768, 32767);
      buffer.setInt16(i * 2, intSample, Endian.little);
    }
    
    return buffer.buffer.asUint8List();
  }
  
  /// Generate thruster sound (low rumble)
  static Uint8List generateThruster() {
    final double duration = 0.2;
    final int samples = (sampleRate * duration).round();
    final ByteData buffer = ByteData(samples * 2);
    final math.Random random = math.Random();
    
    for (int i = 0; i < samples; i++) {
      final double t = i / sampleRate;
      // Low frequency with slight variation
      final double freq = 80 + random.nextDouble() * 20;
      final double phase = 2.0 * math.pi * freq * t;
      
      double sample = math.sin(phase) * 0.2;
      // Add slight noise
      sample += (random.nextDouble() * 2 - 1) * 0.1;
      
      // Sustained envelope
      final double envelope = 0.7 + 0.3 * math.sin(t * 10);
      sample *= envelope;
      
      final int intSample = (sample * 32767).round().clamp(-32768, 32767);
      buffer.setInt16(i * 2, intSample, Endian.little);
    }
    
    return buffer.buffer.asUint8List();
  }
  
  /// Convert PCM data to WAV format
  static Uint8List pcmToWav(Uint8List pcmData) {
    final int dataSize = pcmData.length;
    final int fileSize = 36 + dataSize;
    
    final ByteData header = ByteData(44);
    
    // RIFF header
    header.setUint8(0, 0x52); // 'R'
    header.setUint8(1, 0x49); // 'I'
    header.setUint8(2, 0x46); // 'F'
    header.setUint8(3, 0x46); // 'F'
    header.setUint32(4, fileSize, Endian.little);
    
    // WAVE header
    header.setUint8(8, 0x57); // 'W'
    header.setUint8(9, 0x41); // 'A'
    header.setUint8(10, 0x56); // 'V'
    header.setUint8(11, 0x45); // 'E'
    
    // fmt chunk
    header.setUint8(12, 0x66); // 'f'
    header.setUint8(13, 0x6D); // 'm'
    header.setUint8(14, 0x74); // 't'
    header.setUint8(15, 0x20); // ' '
    header.setUint32(16, 16, Endian.little); // fmt chunk size
    header.setUint16(20, 1, Endian.little); // audio format (PCM)
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, sampleRate * channels * (bitsPerSample ~/ 8), Endian.little); // byte rate
    header.setUint16(32, channels * (bitsPerSample ~/ 8), Endian.little); // block align
    header.setUint16(34, bitsPerSample, Endian.little);
    
    // data chunk
    header.setUint8(36, 0x64); // 'd'
    header.setUint8(37, 0x61); // 'a'
    header.setUint8(38, 0x74); // 't'
    header.setUint8(39, 0x61); // 'a'
    header.setUint32(40, dataSize, Endian.little);
    
    // Combine header and PCM data
    final Uint8List wavData = Uint8List(44 + dataSize);
    wavData.setRange(0, 44, header.buffer.asUint8List());
    wavData.setRange(44, 44 + dataSize, pcmData);
    
    return wavData;
  }
}

