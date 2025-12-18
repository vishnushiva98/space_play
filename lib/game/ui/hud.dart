/// HUD overlay - in-game heads-up display
/// Shows score, health, lives, power-ups, and pause button

library;

import 'package:flutter/material.dart';

import '../../utils/constants.dart';
import '../main_game.dart';
import '../entities/enemy.dart';

/// In-game HUD overlay
class HudOverlay extends StatelessWidget {
  final SpaceShooterGame game;

  const HudOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Top row: Score, Gold, Health
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildScoreSection(),
                    const SizedBox(height: 4),
                    _buildGoldSection(),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildLevelSection(),
                    const SizedBox(height: 8),
                    _buildHealthSection(),
                  ],
                ),
              ],
            ),

            const Spacer(),

            // Boss Health Bar (Centered, if boss active)
            if (game.spawnSystem.isBossActive) _buildBossHealthBar(),

            const Spacer(),

            // Bottom row: Power-ups and controls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_buildPowerUpSection(), _buildPauseButton()],
            ),

            // Alert Banner (Centered)
            if (game.gameController.alertMessage.value != null)
              Spacer(), // Placeholder, we should use Stack for centering or specific placement
          ],
        ),
      ),
    );
  }

  Widget _buildGoldSection() {
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(milliseconds: 100)),
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: GameColors.goldCoin.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.monetization_on,
                color: GameColors.goldCoin,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                '${game.gameController.gold}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildScoreSection() {
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(milliseconds: 100)),
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.cyan.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              const Icon(Icons.star, color: Colors.amber, size: 20),
              const SizedBox(width: 8),
              Text(
                '${game.gameController.score}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'WAVE ${game.spawnSystem.currentWave}',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLevelSection() {
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(milliseconds: 100)),
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.purpleAccent.withValues(alpha: 0.8),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.purpleAccent.withValues(alpha: 0.3),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.trending_up,
                color: Colors.purpleAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'LEVEL ${game.gameController.wave}',
                style: const TextStyle(
                  color: Colors.purpleAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHealthSection() {
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(milliseconds: 100)),
      builder: (context, _) {
        final health = game.gameController.health;
        final maxHealth = PlayerConfig.maxHealth;
        final healthPercent = health / maxHealth;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Health bar
            Container(
              width: 120,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.withValues(alpha: 0.5)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 118 * healthPercent,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          healthPercent > 0.5
                              ? Colors.green
                              : healthPercent > 0.25
                              ? Colors.orange
                              : Colors.red,
                          healthPercent > 0.5
                              ? Colors.green.shade300
                              : healthPercent > 0.25
                              ? Colors.orange.shade300
                              : Colors.red.shade300,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Lives
            Row(
              children: List.generate(
                game.gameController.lives,
                (index) => Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.favorite,
                    color: Colors.red.shade400,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPowerUpSection() {
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(milliseconds: 100)),
      builder: (context, _) {
        final stacks = game.gameController.powerUpStacks;

        return Row(
          children: stacks.entries.map((entry) {
            final type = entry.key;
            final stack = entry.value;

            // Skip non-stackable powerups just in case (e.g. Health if it slipped in)
            if (type == PowerUpType.health) return SizedBox.shrink();

            final tier = game.gameController.getPowerUpTier(type);
            
            IconData icon;
            Color color;
            String label;

            switch (type) {
              case PowerUpType.spreadShot:
                icon = Icons.call_split;
                color = GameColors.spreadPowerUp;
                label = "SPREAD";
                break;
              case PowerUpType.rapidFire:
                icon = Icons.flash_on;
                color = GameColors.rapidPowerUp;
                label = "RAPID";
                break;
              case PowerUpType.shield:
                icon = Icons.shield;
                color = GameColors.shieldPowerUp;
                label = "SHIELD";
                break;
              case PowerUpType.speed:
                icon = Icons.speed;
                color = GameColors.speedPowerUp;
                label = "SPEED";
                break;
              case PowerUpType.damage:
                icon = Icons.whatshot;
                color = GameColors.damagePowerUp;
                label = "DMG";
                break;
              case PowerUpType.health:
                // Should not happen due to filter, but handle for lint
                icon = Icons.favorite;
                color = GameColors.healthPowerUp;
                label = "HP";
                break;
              case PowerUpType.magnet:
                icon = Icons.attach_file;
                color = GameColors.magnetPowerUp;
                label = "MAG";
                break;
            }

            // Tier-based visual enhancements
            final baseAlpha = 0.2;
            final tierAlpha = (baseAlpha + tier * 0.15).clamp(0.0, 0.6);
            final borderAlpha = (0.6 + tier * 0.2).clamp(0.6, 1.0);
            final iconSize = 18.0 + (tier * 2.0);
            final fontSize = 12.0 + (tier * 1.0);
            
            // Enhanced color for higher tiers (brighter/more saturated)
            Color tierColor = color;
            if (tier >= 1) {
              // Make color brighter for tier 1+
              tierColor = Color.fromARGB(
                color.alpha,
                (color.red + tier * 20).clamp(0, 255),
                (color.green + tier * 20).clamp(0, 255),
                (color.blue + tier * 20).clamp(0, 255),
              );
            }

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Container(
                padding: EdgeInsets.all(8 + tier * 1.0),
                decoration: BoxDecoration(
                  color: tierColor.withValues(alpha: tierAlpha),
                  borderRadius: BorderRadius.circular(8 + tier * 1.0),
                  border: Border.all(
                    color: tierColor.withValues(alpha: borderAlpha),
                    width: 1.0 + tier * 0.5,
                  ),
                  boxShadow: tier >= 2 ? [
                    BoxShadow(
                      color: tierColor.withValues(alpha: 0.5),
                      blurRadius: 8 + tier * 2,
                      spreadRadius: 1,
                    ),
                  ] : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: tierColor, size: iconSize),
                    const SizedBox(width: 4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$label x$stack',
                          style: TextStyle(
                            color: tierColor,
                            fontSize: fontSize,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (tier > 0)
                          Text(
                            'Tier $tier',
                            style: TextStyle(
                              color: tierColor.withValues(alpha: 0.8),
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildPauseButton() {
    return GestureDetector(
      onTap: () => game.pauseGame(),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white30),
        ),
        child: const Icon(Icons.pause, color: Colors.white, size: 24),
      ),
    );
  }

  Widget _buildBossHealthBar() {
    return StreamBuilder<void>(
      stream: Stream.periodic(const Duration(milliseconds: 100)),
      builder: (context, _) {
        // Find active boss
        final bosses = game.world.children.whereType<Enemy>().where(
          (e) => e.modifier == EnemyModifier.boss && e.state == EnemyState.active,
        ).toList();
        
        if (bosses.isEmpty) return SizedBox.shrink();
        
        final boss = bosses.first;
        final healthPercent = boss.health / boss.maxHealth;
        final bossTier = (game.gameController.wave ~/ 10).clamp(1, 5);
        final bossName = _getBossName(bossTier);
        
        // Phase indicators
        String phaseText = "";
        Color phaseColor = Colors.red;
        if (healthPercent > 0.75) {
          phaseText = "PHASE 1";
          phaseColor = Colors.red;
        } else if (healthPercent > 0.5) {
          phaseText = "PHASE 2";
          phaseColor = Colors.orange;
        } else if (healthPercent > 0.25) {
          phaseText = "PHASE 3";
          phaseColor = Colors.deepOrange;
        } else {
          phaseText = "ENRAGE";
          phaseColor = Colors.purple;
        }
        
        return Container(
          width: 400,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: phaseColor.withValues(alpha: 0.8),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: phaseColor.withValues(alpha: 0.5),
                blurRadius: 15,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Boss name
              Text(
                bossName,
                style: TextStyle(
                  color: phaseColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              // Health bar
              Container(
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Stack(
                    children: [
                      // Background
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.red.shade900,
                              Colors.red.shade700,
                            ],
                          ),
                        ),
                      ),
                      // Health fill
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 398.0 * healthPercent,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                phaseColor,
                                phaseColor.withValues(alpha: 0.7),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Health text
                      Center(
                        child: Text(
                          '${boss.health}/${boss.maxHealth}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 4),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // Phase indicator
              Text(
                phaseText,
                style: TextStyle(
                  color: phaseColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  String _getBossName(int tier) {
    switch (tier) {
      case 1:
        return "CHARGE BRUTE";
      case 2:
        return "HIVE MOTHER";
      case 3:
        return "VOID SHIFTER";
      case 4:
        return "MAGNETAR";
      case 5:
        return "TITAN";
      default:
        return "BOSS";
    }
  }
}
