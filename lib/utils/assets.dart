/// Asset path constants and loader helpers

library;

class AssetPaths {
  // Sprites
  static const String spritesDir = 'assets/sprites/';
  static const String player = '${spritesDir}player.png';
  static const String scout = '${spritesDir}scout.png';
  static const String interceptor = '${spritesDir}interceptor.png';
  static const String mothership = '${spritesDir}mothership.png';
  static const String bullet = '${spritesDir}bullet.png';
  static const String enemyBullet = '${spritesDir}enemy_bullet.png';

  // Power-ups
  static const String shieldPowerUp = '${spritesDir}powerup_shield.png';
  static const String spreadPowerUp = '${spritesDir}powerup_spread.png';
  static const String rapidPowerUp = '${spritesDir}powerup_rapid.png';
  static const String healthPowerUp = '${spritesDir}powerup_health.png';

  // Backgrounds
  static const String bgDir = 'assets/bg/';
  static const String starfieldFar = '${bgDir}starfield_far.png';
  static const String starfieldMid = '${bgDir}starfield_mid.png';
  static const String starfieldNear = '${bgDir}starfield_near.png';

  // Audio
  static const String audioDir = 'assets/audio/';
  static const String laserSound = '${audioDir}laser.ogg';
  static const String explosionSound = '${audioDir}explosion.ogg';
  static const String thrusterSound = '${audioDir}thruster.ogg';
  static const String hitSound = '${audioDir}hit.ogg';
  static const String powerUpSound = '${audioDir}powerup.ogg';
  static const String bgMusic = '${audioDir}music.ogg';
}
