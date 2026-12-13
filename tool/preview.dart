// Yfee Duel — превью поз и фонов для проверки отрисовки (не входит в игру). @yfeeeee
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:yfee_duel/game/engine.dart';
import 'package:yfee_duel/game/models.dart';
import 'package:yfee_duel/game/painter.dart';

Fight scene(int act, void Function(Fight) setup) {
  final f = Fight.start(Save(weapon: 'katana', magic: 'fire', owned: {'fists','rags','none','katana','fire'}), opponents[act * 5 - 1], rng: Random(3));
  f.phase = Phase.fight;
  f.player.x = 280;
  f.enemy.x = 470;
  setup(f);
  return f;
}

void atk(Fighter f, Act a, double p) {
  f.act = a;
  f.attackTotal = 0.5;
  f.attackT = 0.5 * p;
}

void main() {
  final scenes = <(String, Fight, int)>[
    ('idle act1', scene(1, (f) {}), 1),
    ('katana slash', scene(1, (f) {
      atk(f.player, Act.weapon, 0.55);
      f.player.x = 330;
      f.particles.add(Particle(400, 60, 0, 0, 5, 5, 0xFFFF5A4A, 0));
      f.floaters.add(Floater(470, 100, '23', 0xFFFFFFFF, false));
    }), 1),
    ('kick', scene(2, (f) => atk(f.player, Act.kick, 0.5)), 2),
    ('magic', scene(2, (f) {
      atk(f.player, Act.magic, 0.7);
      f.projectiles.add(Projectile(360, 55, 400, 0, 20, 0xFFFF7A1A, true, MagicFx.burn));
      f.enemy.burnT = 2;
    }), 2),
    ('special', scene(3, (f) {
      f.player.weapon;
      atk(f.player, Act.special, 0.7);
    }), 3),
    ('block+parry', scene(3, (f) {
      f.player.blocking = true;
      atk(f.enemy, Act.weapon, 0.5);
      f.floaters.add(Floater(280, 130, 'ПАРИРОВАНИЕ', 0xFF7CE8FF, true));
    }), 3),
    ('KO + jump', scene(4, (f) {
      f.enemy.hp = 0;
      f.player.y = 70;
      f.player.vy = 100;
    }), 4),
    ('dodge + walk', scene(4, (f) {
      atk(f.player, Act.dodge, 0.5);
      f.player.dodgeDir = 1;
      f.enemy.vx = -100;
      f.enemy.walkPhase = 1.2;
      f.enemy.facing = -1;
    }), 4),
    ('punch combo', scene(1, (f) {
      f.player.chain = 2;
      atk(f.player, Act.punch, 0.5);
      f.player.x = 380;
    }), 2),
  ];
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      backgroundColor: Colors.black,
      body: GridView.count(
        crossAxisCount: 3,
        childAspectRatio: 800 / 360,
        children: [
          for (final s in scenes)
            Stack(children: [
              Positioned.fill(child: CustomPaint(painter: FightPainter(s.$2, s.$3, 1.3, 0xFFC0C8D0, opponents[s.$3 * 5 - 1].color, s.$3 == 3))),
              Positioned(left: 6, top: 4, child: Text(s.$1, style: const TextStyle(color: Colors.white, fontSize: 12))),
            ]),
        ],
      ),
    ),
  ));
}
