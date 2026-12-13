// Yfee Duel — каталог предметов, противников, сохранения и достижения.
// Разработчик: @yfeeeee
import 'dart:convert';

// ───────────────────────── Предметы ─────────────────────────

class Weapon {
  final String id, name, kind, desc;
  final double dmg, reach, total; // total — длительность удара, сек
  final int price;
  const Weapon(this.id, this.name, this.kind, this.dmg, this.reach, this.total,
      this.price, this.desc);
}

class ArmorSet {
  final String id, name;
  final double defense; // доля поглощаемого урона
  final int price, color;
  const ArmorSet(this.id, this.name, this.defense, this.price, this.color);
}

enum MagicFx { none, burn, slow, stun, pierce }

class Magic {
  final String id, name, desc;
  final double dmg, cost, speed;
  final int color, price, count;
  final MagicFx fx;
  const Magic(this.id, this.name, this.dmg, this.cost, this.color, this.price,
      {this.fx = MagicFx.none, this.count = 1, this.speed = 440, this.desc = ''});
}

class Amulet {
  final String id, name, desc;
  final int price;
  final double crit, regen, speed, lifesteal, rage;
  const Amulet(this.id, this.name, this.desc, this.price,
      {this.crit = 0, this.regen = 0, this.speed = 0, this.lifesteal = 0, this.rage = 0});
}

const weapons = <Weapon>[
  Weapon('fists', 'Кулаки', 'fist', 8, 70, 0.40, 0, 'Всегда с тобой'),
  Weapon('daggers', 'Кинжалы', 'dagger', 10, 82, 0.28, 250, 'Очень быстрые'),
  Weapon('nunchaku', 'Нунчаки', 'nunchaku', 13, 95, 0.34, 500, 'Быстрые и надёжные'),
  Weapon('spear', 'Копьё', 'spear', 17, 150, 0.50, 900, 'Большая дальность'),
  Weapon('sword', 'Меч', 'blade', 18, 112, 0.44, 1400, 'Баланс урона и скорости'),
  Weapon('katana', 'Катана', 'blade', 23, 122, 0.40, 2400, 'Острая и быстрая'),
  Weapon('staff', 'Боевой посох', 'staff', 20, 135, 0.42, 3200, 'Длинный и ловкий'),
  Weapon('axe', 'Секира', 'axe', 34, 126, 0.66, 4800, 'Медленная, но сокрушительная'),
  Weapon('shadowblade', 'Клинок теней', 'blade', 40, 138, 0.44, 8000, 'Оружие повелителя теней'),
  Weapon('dragon', 'Драконий клинок', 'blade', 50, 145, 0.42, 14000, 'Легенда. Лучший в игре'),
];

const armors = <ArmorSet>[
  ArmorSet('rags', 'Лохмотья', 0.0, 0, 0xFF555555),
  ArmorSet('leather', 'Кожаный доспех', 0.10, 500, 0xFF8D6E4A),
  ArmorSet('chain', 'Кольчуга', 0.20, 1500, 0xFF9AA5B1),
  ArmorSet('plate', 'Латы', 0.30, 3500, 0xFFC0C8D0),
  ArmorSet('ronin', 'Доспех ронина', 0.38, 6500, 0xFFB03030),
  ArmorSet('shadow', 'Теневая броня', 0.46, 10000, 0xFF7B3FD0),
  ArmorSet('dragon', 'Драконья чешуя', 0.55, 16000, 0xFFE0A020),
];

const magics = <Magic>[
  Magic('none', 'Без магии', 0, 999, 0xFF888888, 0, desc: 'Магия не выбрана'),
  Magic('fire', 'Огненный шар', 22, 35, 0xFFFF7A1A, 600,
      fx: MagicFx.burn, desc: 'Поджигает врага'),
  Magic('ice', 'Ледяное копьё', 28, 40, 0xFF5CC8FF, 2000,
      fx: MagicFx.slow, speed: 520, desc: 'Замедляет врага'),
  Magic('thunder', 'Громовой разряд', 26, 45, 0xFFFFE23A, 3500,
      fx: MagicFx.stun, speed: 700, desc: 'Оглушает врага'),
  Magic('shards', 'Рой теней', 16, 55, 0xFFB45CFF, 6000,
      count: 3, desc: 'Три снаряда веером'),
  Magic('void', 'Волна пустоты', 48, 65, 0xFF7A2CFF, 11000,
      fx: MagicFx.pierce, speed: 380, desc: 'Пробивает блок'),
];

const amulets = <Amulet>[
  Amulet('none', 'Без амулета', '', 0),
  Amulet('tiger', 'Клык тигра', '+12% шанс крита', 800, crit: 0.12),
  Amulet('wind', 'Перо ветра', '+12% скорость', 1200, speed: 0.12),
  Amulet('lotus', 'Лотос', '+6 энергии в секунду', 1800, regen: 6),
  Amulet('blood', 'Кровавый камень', 'Вампиризм 12%', 3500, lifesteal: 0.12),
  Amulet('rage', 'Сердце ярости', 'Ярость копится быстрее', 4500, rage: 0.6),
  Amulet('dragon', 'Око дракона', '+8% крит, +8% скорость, вампиризм 6%', 9000,
      crit: 0.08, speed: 0.08, lifesteal: 0.06),
];

T _byId<T>(List<T> list, String id, String Function(T) key) =>
    list.firstWhere((e) => key(e) == id, orElse: () => list.first);

Weapon weaponById(String id) => _byId(weapons, id, (e) => e.id);
ArmorSet armorById(String id) => _byId(armors, id, (e) => e.id);
Magic magicById(String id) => _byId(magics, id, (e) => e.id);
Amulet amuletById(String id) => _byId(amulets, id, (e) => e.id);

// ───────────────────────── Противники ─────────────────────────

/// Стили ИИ: 0 — обычный, 1 — натиск, 2 — черепаха, 3 — маг, 4 — плут.
class Opponent {
  final String name, intro, outro;
  final int act; // 1..4
  final double hp, dmg, speed, aggression, blockChance, reaction;
  final bool boss;
  final int style, weapon, magic, reward, color;
  const Opponent(this.name, this.act, this.hp, this.dmg, this.speed,
      this.aggression, this.blockChance, this.reaction, this.reward,
      {this.boss = false,
      this.style = 0,
      this.weapon = 1,
      this.magic = 0,
      this.color = 0xFF000000,
      this.intro = '',
      this.outro = ''});
}

const opponents = <Opponent>[
  // ── Акт I — Врата ──
  Opponent('Бродяга', 1, 80, 5, 150, 0.30, 0.05, 0.42, 60,
      weapon: 1, intro: 'Эй, путник. Кошелёк или жизнь?', color: 0xFF1A1A1A),
  Opponent('Разбойник', 1, 105, 6, 165, 0.45, 0.08, 0.36, 85,
      style: 1, weapon: 2, intro: 'Я не люблю долго разговаривать!', color: 0xFF241818),
  Opponent('Стражник', 1, 140, 7, 140, 0.35, 0.40, 0.34, 115,
      style: 2, weapon: 3, intro: 'Врата закрыты. Уходи.', color: 0xFF18202A),
  Opponent('Охотник', 1, 125, 8, 195, 0.45, 0.22, 0.30, 140,
      style: 4, weapon: 1, intro: 'Ты быстр. Но я быстрее.', color: 0xFF1C2418),
  Opponent('Капитан Рэнн', 1, 240, 11, 175, 0.55, 0.28, 0.28, 350,
      boss: true, style: 1, weapon: 4, intro: 'Никто не пройдёт мимо Рэнна!',
      outro: 'Врата... открыты. Иди.', color: 0xFF2A1414),
  // ── Акт II — Пепельные земли ──
  Opponent('Ронин', 2, 160, 11, 190, 0.52, 0.28, 0.28, 180,
      weapon: 5, intro: 'У меня больше нет господина. Только клинок.', color: 0xFF1E1E26),
  Opponent('Мясник', 2, 240, 14, 150, 0.50, 0.15, 0.30, 230,
      style: 1, weapon: 7, intro: 'Свежее мясо!', color: 0xFF2E1010),
  Opponent('Тень-убийца', 2, 170, 13, 235, 0.62, 0.30, 0.24, 270,
      style: 4, weapon: 1, intro: '...', color: 0xFF0E0E16),
  Opponent('Монах пепла', 2, 280, 13, 170, 0.40, 0.50, 0.26, 320,
      style: 2, weapon: 6, intro: 'Терпение — вот сила.', color: 0xFF2A2218),
  Opponent('Жрица пепла', 2, 330, 15, 205, 0.58, 0.32, 0.23, 750,
      boss: true, style: 3, weapon: 4, magic: 1, intro: 'Сгори в моём пламени!',
      outro: 'Пепел... возвращается к пеплу.', color: 0xFF3A1208),
  // ── Акт III — Трон теней ──
  Opponent('Страж трона', 3, 290, 17, 190, 0.52, 0.45, 0.22, 380,
      style: 2, weapon: 5, intro: 'Трон не для тебя.', color: 0xFF14121E),
  Opponent('Палач', 3, 380, 22, 175, 0.62, 0.30, 0.22, 450,
      style: 1, weapon: 7, intro: 'Твоя голова станет моей наградой.', color: 0xFF1A0C0C),
  Opponent('Двойник', 3, 330, 19, 245, 0.70, 0.40, 0.18, 520,
      style: 4, weapon: 5, intro: 'Я — это ты. Только лучше.', color: 0xFF101018),
  Opponent('Чародей', 3, 340, 19, 200, 0.60, 0.35, 0.20, 600,
      style: 3, weapon: 6, magic: 2, intro: 'Лёд помнит всё.', color: 0xFF0C1A28),
  Opponent('Повелитель теней', 3, 560, 25, 235, 0.72, 0.42, 0.16, 1800,
      boss: true, style: 3, weapon: 8, magic: 4, intro: 'Тьма была здесь до тебя.',
      outro: 'Тени... не умирают.', color: 0xFF1A0A2A),
  // ── Акт IV — Бездна ──
  Opponent('Падший', 4, 420, 25, 215, 0.62, 0.40, 0.18, 700,
      weapon: 8, intro: 'Я пал, чтобы подняться.', color: 0xFF1A1A1A),
  Opponent('Жнец', 4, 480, 30, 190, 0.70, 0.35, 0.17, 800,
      style: 1, weapon: 7, intro: 'Твоё время вышло.', color: 0xFF0A0A0A),
  Opponent('Призрак', 4, 420, 27, 260, 0.74, 0.45, 0.15, 900,
      style: 4, weapon: 5, intro: 'Ты не видишь меня.', color: 0xFF14141E),
  Opponent('Оракул', 4, 450, 26, 215, 0.66, 0.45, 0.16, 1000,
      style: 3, weapon: 6, magic: 3, intro: 'Я видел твой конец.', color: 0xFF2A2A0C),
  Opponent('Древний', 4, 800, 34, 250, 0.80, 0.50, 0.13, 4000,
      boss: true, style: 3, weapon: 9, magic: 5, intro: 'Я — начало и конец.',
      outro: 'Тьма... отступает. Ты победил.', color: 0xFF0A0014),
];

const actNames = [
  '',
  'Акт I — Врата',
  'Акт II — Пепельные земли',
  'Акт III — Трон теней',
  'Акт IV — Бездна',
];

const actStory = [
  '',
  'Город Теней закрыл врата. Чтобы пройти дальше, придётся пробиться через стражу.',
  'За вратами — выжженные земли. Здесь правит пепел, а выживают только сильные.',
  'Трон теней ждёт. Но между тобой и троном — его верные слуги.',
  'Бездна открылась. Там живёт то, что древнее самих теней. Это последний бой.',
];

const _arenaNames = [
  'Наёмник', 'Берсерк', 'Дуэлянт', 'Страж', 'Ассасин', 'Гладиатор', 'Колдун', 'Рыцарь'
];
const _arenaColors = [
  0xFF1A1A1A, 0xFF2A1414, 0xFF14202A, 0xFF1E2A14, 0xFF241430, 0xFF2A2414
];

/// Противник арены: волны усложняются без предела, каждая 5-я — босс.
Opponent arenaOpponent(int wave) {
  final boss = wave % 5 == 0;
  final k = wave - 1;
  final style = boss ? 3 : (wave * 7) % 5;
  return Opponent(
    boss ? 'Чемпион арены' : _arenaNames[(wave * 3) % _arenaNames.length],
    1 + (k ~/ 8).clamp(0, 3),
    90 + 28.0 * k + (boss ? 120 : 0),
    5 + 1.3 * k + (boss ? 4 : 0),
    (150 + 4.0 * k).clamp(150, 260).toDouble(),
    (0.32 + 0.02 * k).clamp(0.3, 0.8).toDouble(),
    (0.05 + 0.02 * k).clamp(0.05, 0.5).toDouble(),
    (0.40 - 0.012 * k).clamp(0.14, 0.4).toDouble(),
    40 + 22 * wave + (boss ? 150 : 0),
    boss: boss,
    style: style,
    weapon: (1 + k ~/ 3).clamp(1, 9),
    magic: (style == 3) ? (1 + (k ~/ 6)).clamp(1, 5) : 0,
    color: _arenaColors[wave % _arenaColors.length],
    intro: boss ? 'Чемпион выходит на арену!' : 'Волна $wave. Бой!',
  );
}

// ───────────────────────── Сохранение ─────────────────────────

class Save {
  int coins;
  int defeated; // сколько кампанейских боёв пройдено подряд
  List<int> stars; // лучшие звёзды 0..3 по каждому противнику
  Set<String> owned;
  String weapon, armor, magic, amulet;
  int hpLvl, dmgLvl, enLvl;
  int difficulty; // 0 легко, 1 нормально, 2 тяжело
  bool sound, vibrate, leftHanded;
  double btnScale;
  // статистика
  int wins, losses, parries, crits, specials, arenaBest, dodges;
  double dealt;
  Set<String> claimed; // полученные награды достижений
  String lastDaily;
  int dailyStreak;

  Save({
    this.coins = 0,
    this.defeated = 0,
    List<int>? stars,
    Set<String>? owned,
    this.weapon = 'fists',
    this.armor = 'rags',
    this.magic = 'none',
    this.amulet = 'none',
    this.hpLvl = 0,
    this.dmgLvl = 0,
    this.enLvl = 0,
    this.difficulty = 1,
    this.sound = true,
    this.vibrate = true,
    this.leftHanded = false,
    this.btnScale = 1.0,
    this.wins = 0,
    this.losses = 0,
    this.parries = 0,
    this.crits = 0,
    this.specials = 0,
    this.arenaBest = 0,
    this.dodges = 0,
    this.dealt = 0,
    Set<String>? claimed,
    this.lastDaily = '',
    this.dailyStreak = 0,
  })  : stars = stars ?? List<int>.filled(opponents.length, 0),
        owned = owned ?? {'fists', 'rags', 'none'},
        claimed = claimed ?? <String>{};

  static const maxLevel = 10;
  double get maxHp => 100 * (1 + 0.12 * hpLvl);
  double get dmgMul => 1 + 0.10 * dmgLvl;
  double get energyRegen => 9 + 1.5 * enLvl + amuletById(amulet).regen;
  int get hpUpgradeCost => 150 + 200 * hpLvl;
  int get dmgUpgradeCost => 200 + 260 * dmgLvl;
  int get enUpgradeCost => 180 + 220 * enLvl;
  int get totalStars => stars.fold(0, (a, b) => a + b);

  Map<String, dynamic> toJson() => {
        'coins': coins,
        'defeated': defeated,
        'stars': stars,
        'owned': owned.toList(),
        'weapon': weapon,
        'armor': armor,
        'magic': magic,
        'amulet': amulet,
        'hpLvl': hpLvl,
        'dmgLvl': dmgLvl,
        'enLvl': enLvl,
        'difficulty': difficulty,
        'sound': sound,
        'vibrate': vibrate,
        'leftHanded': leftHanded,
        'btnScale': btnScale,
        'wins': wins,
        'losses': losses,
        'parries': parries,
        'crits': crits,
        'specials': specials,
        'arenaBest': arenaBest,
        'dodges': dodges,
        'dealt': dealt,
        'claimed': claimed.toList(),
        'lastDaily': lastDaily,
        'dailyStreak': dailyStreak,
      };

  factory Save.fromJson(Map<String, dynamic> j) {
    int i(String k) => (j[k] is num && (j[k] as num) >= 0) ? (j[k] as num).toInt() : 0;
    bool b(String k, bool d) => j[k] is bool ? j[k] as bool : d;
    final owned = (j['owned'] is List)
        ? (j['owned'] as List).whereType<String>().toSet()
        : <String>{};
    owned.addAll(['fists', 'rags', 'none']);
    String eq(String k, String def) =>
        (j[k] is String && owned.contains(j[k])) ? j[k] as String : def;
    final st = List<int>.filled(opponents.length, 0);
    if (j['stars'] is List) {
      final l = j['stars'] as List;
      for (var n = 0; n < st.length && n < l.length; n++) {
        if (l[n] is num) st[n] = (l[n] as num).toInt().clamp(0, 3);
      }
    }
    return Save(
      coins: i('coins'),
      defeated: i('defeated').clamp(0, opponents.length),
      stars: st,
      owned: owned,
      weapon: eq('weapon', 'fists'),
      armor: eq('armor', 'rags'),
      magic: eq('magic', 'none'),
      amulet: eq('amulet', 'none'),
      hpLvl: i('hpLvl').clamp(0, maxLevel),
      dmgLvl: i('dmgLvl').clamp(0, maxLevel),
      enLvl: i('enLvl').clamp(0, maxLevel),
      difficulty: (j['difficulty'] is num ? (j['difficulty'] as num).toInt() : 1).clamp(0, 2),
      sound: b('sound', true),
      vibrate: b('vibrate', true),
      leftHanded: b('leftHanded', false),
      btnScale: (j['btnScale'] is num ? (j['btnScale'] as num).toDouble() : 1.0).clamp(0.7, 1.4),
      wins: i('wins'),
      losses: i('losses'),
      parries: i('parries'),
      crits: i('crits'),
      specials: i('specials'),
      arenaBest: i('arenaBest'),
      dodges: i('dodges'),
      dealt: j['dealt'] is num ? (j['dealt'] as num).toDouble() : 0,
      claimed: (j['claimed'] is List)
          ? (j['claimed'] as List).whereType<String>().toSet()
          : <String>{},
      lastDaily: j['lastDaily'] is String ? j['lastDaily'] as String : '',
      dailyStreak: i('dailyStreak'),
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

  /// Ежедневная награда. Возвращает сумму или 0, если уже получена сегодня.
  int claimDaily(DateTime now) {
    final today = '${now.year}-${now.month}-${now.day}';
    if (lastDaily == today) return 0;
    final y = now.subtract(const Duration(days: 1));
    final yesterday = '${y.year}-${y.month}-${y.day}';
    dailyStreak = (lastDaily == yesterday) ? (dailyStreak % 7) + 1 : 1;
    lastDaily = today;
    final reward = 100 * dailyStreak;
    coins += reward;
    return reward;
  }

  bool dailyAvailable(DateTime now) =>
      lastDaily != '${now.year}-${now.month}-${now.day}';
}

// ───────────────────────── Достижения ─────────────────────────

class Achievement {
  final String id, name, desc;
  final int reward;
  final bool Function(Save) done;
  final String Function(Save) progress;
  const Achievement(this.id, this.name, this.desc, this.reward, this.done, this.progress);
}

final achievements = <Achievement>[
  Achievement('first', 'Первая кровь', 'Выиграй первый бой', 50,
      (s) => s.wins >= 1, (s) => '${s.wins.clamp(0, 1)}/1'),
  Achievement('wins10', 'Боец', 'Выиграй 10 боёв', 200,
      (s) => s.wins >= 10, (s) => '${s.wins.clamp(0, 10)}/10'),
  Achievement('wins50', 'Ветеран', 'Выиграй 50 боёв', 800,
      (s) => s.wins >= 50, (s) => '${s.wins.clamp(0, 50)}/50'),
  Achievement('act1', 'Врата пали', 'Пройди Акт I', 200,
      (s) => s.defeated >= 5, (s) => '${s.defeated.clamp(0, 5)}/5'),
  Achievement('act2', 'Пепел позади', 'Пройди Акт II', 400,
      (s) => s.defeated >= 10, (s) => '${s.defeated.clamp(0, 10)}/10'),
  Achievement('act3', 'Тени повержены', 'Пройди Акт III', 700,
      (s) => s.defeated >= 15, (s) => '${s.defeated.clamp(0, 15)}/15'),
  Achievement('act4', 'Конец бездны', 'Пройди всю кампанию', 2000,
      (s) => s.defeated >= 20, (s) => '${s.defeated.clamp(0, 20)}/20'),
  Achievement('stars30', 'Звёздный путь', 'Набери 30 звёзд', 600,
      (s) => s.totalStars >= 30, (s) => '${s.totalStars.clamp(0, 30)}/30'),
  Achievement('stars60', 'Совершенство', 'Набери все 60 звёзд', 3000,
      (s) => s.totalStars >= 60, (s) => '${s.totalStars.clamp(0, 60)}/60'),
  Achievement('parry10', 'Мастер парирования', 'Парируй 10 ударов', 300,
      (s) => s.parries >= 10, (s) => '${s.parries.clamp(0, 10)}/10'),
  Achievement('crit25', 'Меткий', 'Нанеси 25 критов', 300,
      (s) => s.crits >= 25, (s) => '${s.crits.clamp(0, 25)}/25'),
  Achievement('special5', 'Взрыв ярости', 'Используй супер-удар 5 раз', 300,
      (s) => s.specials >= 5, (s) => '${s.specials.clamp(0, 5)}/5'),
  Achievement('dodge20', 'Неуловимый', 'Уклонись 20 раз', 300,
      (s) => s.dodges >= 20, (s) => '${s.dodges.clamp(0, 20)}/20'),
  Achievement('arena10', 'Гладиатор', 'Дойди до 10-й волны арены', 800,
      (s) => s.arenaBest >= 10, (s) => '${s.arenaBest.clamp(0, 10)}/10'),
  Achievement('arena25', 'Чемпион арены', 'Дойди до 25-й волны арены', 3000,
      (s) => s.arenaBest >= 25, (s) => '${s.arenaBest.clamp(0, 25)}/25'),
  Achievement('maxup', 'Закалка', 'Прокачай любой параметр до максимума', 500,
      (s) => s.hpLvl >= 10 || s.dmgLvl >= 10 || s.enLvl >= 10, (s) => ''),
  Achievement('collector', 'Коллекционер', 'Купи 10 предметов в лавке', 700,
      (s) => s.owned.length >= 13, (s) => '${(s.owned.length - 3).clamp(0, 10)}/10'),
];

/// Забирает награды выполненных достижений. Возвращает их названия.
List<Achievement> claimAchievements(Save s) {
  final got = <Achievement>[];
  for (final a in achievements) {
    if (!s.claimed.contains(a.id) && a.done(s)) {
      s.claimed.add(a.id);
      s.coins += a.reward;
      got.add(a);
    }
  }
  return got;
}
