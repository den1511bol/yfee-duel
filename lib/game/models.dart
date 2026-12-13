// Yfee Duel — каталог предметов и противников. Разработчик: @yfeeeee
import 'dart:convert';

class Weapon {
  final String id, name;
  final double dmg, reach, total; // total — длительность удара, сек
  final int price;
  const Weapon(this.id, this.name, this.dmg, this.reach, this.total, this.price);
}

class ArmorSet {
  final String id, name;
  final double defense; // доля поглощаемого урона 0..0.6
  final int price;
  const ArmorSet(this.id, this.name, this.defense, this.price);
}

class Magic {
  final String id, name;
  final double dmg, cost;
  final int color, price;
  const Magic(this.id, this.name, this.dmg, this.cost, this.color, this.price);
}

const weapons = <Weapon>[
  Weapon('fists', 'Кулаки', 8, 70, 0.40, 0),
  Weapon('nunchaku', 'Нунчаки', 12, 95, 0.34, 300),
  Weapon('sword', 'Меч', 16, 110, 0.45, 700),
  Weapon('katana', 'Катана', 20, 120, 0.40, 1500),
  Weapon('axe', 'Секира', 30, 125, 0.65, 2800),
  Weapon('shadowblade', 'Клинок теней', 36, 135, 0.45, 6000),
];

const armors = <ArmorSet>[
  ArmorSet('rags', 'Лохмотья', 0.0, 0),
  ArmorSet('leather', 'Кожаный доспех', 0.10, 400),
  ArmorSet('chain', 'Кольчуга', 0.20, 1200),
  ArmorSet('plate', 'Латы', 0.32, 3000),
  ArmorSet('shadow', 'Теневая броня', 0.45, 7000),
];

const magics = <Magic>[
  Magic('none', 'Без магии', 0, 999, 0xFF888888, 0),
  Magic('fire', 'Огненный шар', 22, 35, 0xFFFF7A1A, 500),
  Magic('ice', 'Ледяное копьё', 30, 45, 0xFF5CC8FF, 1800),
  Magic('void', 'Волна пустоты', 45, 60, 0xFFB45CFF, 5000),
];

T byId<T>(List<T> list, String id, String Function(T) key) =>
    list.firstWhere((e) => key(e) == id, orElse: () => list.first);

Weapon weaponById(String id) => byId(weapons, id, (e) => e.id);
ArmorSet armorById(String id) => byId(armors, id, (e) => e.id);
Magic magicById(String id) => byId(magics, id, (e) => e.id);

class Opponent {
  final String name;
  final int act; // 1..3
  final double hp, dmg, speed, aggression, blockChance, reaction;
  final bool boss, usesMagic;
  final int reward, color;
  const Opponent(this.name, this.act, this.hp, this.dmg, this.speed,
      this.aggression, this.blockChance, this.reaction, this.reward,
      {this.boss = false, this.usesMagic = false, this.color = 0xFF000000});
}

const opponents = <Opponent>[
  // Акт I — Врата
  Opponent('Бродяга', 1, 80, 5, 150, 0.30, 0.05, 0.40, 60),
  Opponent('Разбойник', 1, 100, 6, 160, 0.38, 0.10, 0.35, 80),
  Opponent('Стражник', 1, 130, 7, 150, 0.40, 0.20, 0.32, 110),
  Opponent('Капитан Рэнн', 1, 220, 10, 175, 0.50, 0.25, 0.28, 300,
      boss: true),
  // Акт II — Пепельные земли
  Opponent('Ронин', 2, 150, 10, 190, 0.50, 0.25, 0.28, 160),
  Opponent('Мясник', 2, 220, 13, 150, 0.45, 0.20, 0.30, 200),
  Opponent('Тень-убийца', 2, 160, 12, 230, 0.60, 0.30, 0.24, 240),
  Opponent('Жрица пепла', 2, 300, 14, 200, 0.55, 0.30, 0.24, 600,
      boss: true, usesMagic: true),
  // Акт III — Трон теней
  Opponent('Страж трона', 3, 260, 16, 200, 0.60, 0.35, 0.22, 320),
  Opponent('Палач', 3, 340, 20, 170, 0.55, 0.35, 0.22, 380),
  Opponent('Двойник', 3, 300, 18, 240, 0.70, 0.40, 0.18, 450),
  Opponent('Повелитель теней', 3, 520, 24, 230, 0.70, 0.40, 0.16, 1500,
      boss: true, usesMagic: true),
];

const actNames = ['', 'Акт I — Врата', 'Акт II — Пепельные земли', 'Акт III — Трон теней'];

/// Прогресс игрока. Хранится локально (shared_preferences), без сети.
class Save {
  int coins;
  int defeated; // сколько противников побеждено подряд по порядку
  Set<String> owned;
  String weapon, armor, magic;
  int hpLvl, dmgLvl;

  Save({
    this.coins = 0,
    this.defeated = 0,
    Set<String>? owned,
    this.weapon = 'fists',
    this.armor = 'rags',
    this.magic = 'none',
    this.hpLvl = 0,
    this.dmgLvl = 0,
  }) : owned = owned ?? {'fists', 'rags', 'none'};

  double get maxHp => 100 * (1 + 0.12 * hpLvl);
  double get dmgMul => 1 + 0.10 * dmgLvl;
  int get hpUpgradeCost => 150 + 150 * hpLvl;
  int get dmgUpgradeCost => 200 + 200 * dmgLvl;
  static const maxLevel = 10;

  Map<String, dynamic> toJson() => {
        'coins': coins,
        'defeated': defeated,
        'owned': owned.toList(),
        'weapon': weapon,
        'armor': armor,
        'magic': magic,
        'hpLvl': hpLvl,
        'dmgLvl': dmgLvl,
      };

  factory Save.fromJson(Map<String, dynamic> j) {
    int i(String k) => (j[k] is int && (j[k] as int) >= 0) ? j[k] as int : 0;
    final owned = (j['owned'] is List)
        ? (j['owned'] as List).whereType<String>().toSet()
        : <String>{};
    owned.addAll(['fists', 'rags', 'none']);
    String eq(String k, Set<String> d, String def) =>
        (j[k] is String && owned.contains(j[k])) ? j[k] as String : def;
    return Save(
      coins: i('coins'),
      defeated: i('defeated').clamp(0, opponents.length),
      owned: owned,
      weapon: eq('weapon', owned, 'fists'),
      armor: eq('armor', owned, 'rags'),
      magic: eq('magic', owned, 'none'),
      hpLvl: i('hpLvl').clamp(0, maxLevel),
      dmgLvl: i('dmgLvl').clamp(0, maxLevel),
    );
  }

  String encode() => jsonEncode(toJson());

  static Save decode(String? s) {
    if (s == null) return Save();
    try {
      final j = jsonDecode(s);
      if (j is Map<String, dynamic>) return Save.fromJson(j);
    } catch (_) {}
    return Save();
  }
}
