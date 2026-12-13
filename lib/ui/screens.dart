// Yfee Duel — меню, кампания, лавка, достижения, настройки, обучение.
// Разработчик: @yfeeeee
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../audio.dart';
import '../game/engine.dart';
import '../game/models.dart';
import '../game/painter.dart';
import 'common.dart';
import 'fight_screen.dart';

// ───────────────────────── Главное меню ─────────────────────────

class MenuScreen extends StatefulWidget {
  final Game game;
  const MenuScreen({super.key, required this.game});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> with SingleTickerProviderStateMixin {
  late final Ticker ticker;
  double clock = 0;
  final stage = Fight.versus();
  Game get g => widget.game;

  @override
  void initState() {
    super.initState();
    stage.player.x = 110;
    stage.enemy.x = 300;
    ticker = createTicker((d) => setState(() => clock = d.inMicroseconds / 1e6))..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  void _go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Future<void> _daily() async {
    final now = DateTime.now();
    final got = g.save.claimDaily(now);
    if (got > 0) {
      Sfx.play('coin');
      await g.persist();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Ежедневная награда: +$got 🪙 (день ${g.save.dailyStreak} из 7)')));
    }
  }

  Widget _menuBtn(String text, IconData icon, VoidCallback onTap, {Color? color}) => SizedBox(
        width: 168,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: (color ?? const Color(0xFF2A2140)).withValues(alpha: 0.92),
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: BorderSide(color: Colors.white24)),
          onPressed: () {
            Sfx.play('click');
            onTap();
          },
          icon: Icon(icon, size: 18),
          label: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: g,
      builder: (context, _) {
        final s = g.save;
        final daily = s.dailyAvailable(DateTime.now());
        return Scaffold(
          body: Stack(children: [
            Positioned.fill(
                child: CustomPaint(
                    painter: FightPainter(stage, 1 + (s.defeated ~/ 5).clamp(0, 3), clock,
                        armorById(s.armor).defense > 0 ? armorById(s.armor).color : 0, 0xFF1A0A0A, false))),
            Positioned.fill(child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.black.withValues(alpha: 0.1), Colors.black.withValues(alpha: 0.6)])))),
            SafeArea(
              child: Stack(children: [
                Positioned(
                  left: 16,
                  top: 8,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('YFEE DUEL',
                        style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 4, color: Colors.white, shadows: [Shadow(color: ember, blurRadius: 20)])),
                    Text('Звёзд ${s.totalStars}/60  ·  Побед ${s.wins}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    const Text('Разработчик: @yfeeeee', style: TextStyle(color: Colors.white38, fontSize: 11)),
                  ]),
                ),
                Positioned(
                  right: 12,
                  top: 8,
                  bottom: 8,
                  width: 350,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Wrap(spacing: 8, runSpacing: 6, alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      if (daily) GBtn('🎁 Награда', _daily),
                      CoinChip(s.coins),
                    ]),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.end, children: [
                      _menuBtn('Кампания', Icons.map, () => _go(CampaignScreen(game: g)), color: const Color(0xFF2E9E4F)),
                      _menuBtn('Арена', Icons.local_fire_department, () => _go(FightScreen(game: g, mode: Mode.arena)), color: const Color(0xFFB8501E)),
                      _menuBtn('Вдвоём', Icons.people, () => _go(FightScreen(game: g, mode: Mode.versus))),
                      _menuBtn('Лавка', Icons.storefront, () => _go(ShopScreen(game: g))),
                      _menuBtn('Достижения', Icons.emoji_events, () => _go(AchievementsScreen(game: g))),
                      _menuBtn('Настройки', Icons.settings, () => _go(SettingsScreen(game: g))),
                      _menuBtn('Как играть', Icons.help_outline, () => _go(const HowToScreen())),
                    ]),
                  ]),
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}

// ───────────────────────── Кампания ─────────────────────────

class CampaignScreen extends StatelessWidget {
  final Game game;
  const CampaignScreen({super.key, required this.game});

  void _prefight(BuildContext context, int i) {
    final o = opponents[i];
    final s = game.save;
    showDialog(
      context: context,
      builder: (ctx) {
        final mult = const [0.8, 1.0, 1.5][s.difficulty];
        return AlertDialog(
          backgroundColor: const Color(0xFF16101F),
          title: Text('${o.name}${o.boss ? ' — БОСС' : ''}'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(actNames[o.act], style: const TextStyle(color: Colors.white54)),
              const SizedBox(height: 8),
              if (o.intro.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
                  child: Text('«${o.intro}»', style: const TextStyle(fontStyle: FontStyle.italic)),
                ),
              const SizedBox(height: 8),
              Text('Стиль: ${styleName(o.style)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(styleHint(o.style), style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 6),
              Text('Здоровье: ${(o.hp * const [0.8, 1.0, 1.3][s.difficulty]).round()}   Урон: ${(o.dmg * const [0.75, 1.0, 1.3][s.difficulty]).round()}'),
              Text('Награда: ${(o.reward * mult).round()} 🪙${i < s.defeated ? ' (повтор: 35%)' : ''}', style: const TextStyle(color: gold)),
              const SizedBox(height: 6),
              Row(children: [const Text('Рекорд: '), Stars(s.stars[i])]),
              const SizedBox(height: 4),
              const Text('★ победа   ★★ без потерянных раундов   ★★★ и больше половины здоровья',
                  style: TextStyle(color: Colors.white38, fontSize: 11)),
            ]),
          ),
          actions: [
            GBtn('В бой', () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (_) => FightScreen(game: game, mode: Mode.campaign, index: i)));
            }, icon: Icons.sports_martial_arts),
            GBtn('Отмена', () => Navigator.pop(ctx), red: true),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final s = game.save;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Кампания'),
            actions: [
              Padding(padding: const EdgeInsets.only(right: 12), child: Center(child: CoinChip(s.coins))),
            ],
          ),
          body: Backdrop(
            child: ListView(padding: const EdgeInsets.all(12), children: [
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
                const Text('Сложность: ', style: TextStyle(fontWeight: FontWeight.bold)),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Легко')),
                    ButtonSegment(value: 1, label: Text('Нормально')),
                    ButtonSegment(value: 2, label: Text('Тяжело')),
                  ],
                  selected: {s.difficulty},
                  onSelectionChanged: (v) {
                    s.difficulty = v.first;
                    game.persist();
                  },
                ),
              ]),
              for (var i = 0; i < opponents.length; i++) ...[
                if (i == 0 || opponents[i - 1].act != opponents[i].act)
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(actNames[opponents[i].act], style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: ember)),
                      Text(actStory[opponents[i].act], style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    ]),
                  ),
                _tile(context, s, i),
              ],
            ]),
          ),
        );
      },
    );
  }

  Widget _tile(BuildContext context, Save s, int i) {
    final o = opponents[i];
    final open = i <= s.defeated;
    final done = i < s.defeated;
    return Card(
      color: o.boss ? const Color(0xFF2A1810) : const Color(0xFF1E1830),
      child: ListTile(
        enabled: open,
        leading: CircleAvatar(
          backgroundColor: Color(o.color == 0 ? 0xFF222222 : o.color).withValues(alpha: 1),
          child: Icon(o.boss ? Icons.whatshot : Icons.sports_martial_arts,
              color: o.boss ? Colors.orangeAccent : Colors.white70),
        ),
        title: Text('${i + 1}. ${o.name}${o.boss ? '  — БОСС' : ''}',
            style: TextStyle(fontWeight: FontWeight.bold, color: o.boss ? Colors.orangeAccent : null)),
        subtitle: Text('${styleName(o.style)} · награда ${o.reward} 🪙'),
        trailing: open ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Stars(s.stars[i], size: 16),
          if (!done) const Text('новый', style: TextStyle(color: Colors.lightGreenAccent, fontSize: 11)),
        ]) : const Icon(Icons.lock, color: Colors.white38),
        onTap: open ? () => _prefight(context, i) : null,
      ),
    );
  }
}

// ───────────────────────── Лавка ─────────────────────────

class ShopScreen extends StatelessWidget {
  final Game game;
  const ShopScreen({super.key, required this.game});

  Widget _card(BuildContext context, Save s, String id, String name, String info, int price,
      String equipped, void Function() equip, {Color? dot}) {
    final owned = s.owned.contains(id);
    final on = equipped == id;
    Widget trailing;
    if (on) {
      trailing = const Chip(label: Text('Надето'), backgroundColor: Color(0xFF2E5E3A));
    } else if (owned) {
      trailing = GBtn('Надеть', () {
        equip();
        game.persist();
      });
    } else {
      trailing = GBtn('$price 🪙', s.coins >= price
          ? () {
              s.coins -= price;
              s.owned.add(id);
              equip();
              Sfx.play('buy');
              claimAchievements(s);
              game.persist();
            }
          : null);
    }
    return Card(
      color: const Color(0xFF1E1830),
      child: ListTile(
        leading: dot == null ? null : CircleAvatar(backgroundColor: dot, radius: 12),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(info),
        trailing: trailing,
      ),
    );
  }

  Widget _upgrade(Save s, String name, String info, int lvl, int cost, VoidCallback apply) => Card(
        color: const Color(0xFF1E1830),
        child: ListTile(
          title: Text('$name — ур. $lvl/${Save.maxLevel}', style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(info),
          trailing: lvl >= Save.maxLevel
              ? const Chip(label: Text('Макс'))
              : GBtn('$cost 🪙', s.coins >= cost
                  ? () {
                      s.coins -= cost;
                      apply();
                      Sfx.play('buy');
                      claimAchievements(s);
                      game.persist();
                    }
                  : null),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final s = game.save;
        return DefaultTabController(
          length: 5,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Лавка'),
              actions: [Padding(padding: const EdgeInsets.only(right: 12), child: Center(child: CoinChip(s.coins)))],
              bottom: const TabBar(isScrollable: true, tabs: [
                Tab(text: 'Оружие'), Tab(text: 'Броня'), Tab(text: 'Магия'), Tab(text: 'Амулеты'), Tab(text: 'Прокачка'),
              ]),
            ),
            body: Backdrop(
              child: TabBarView(children: [
                ListView(padding: const EdgeInsets.all(10), children: [
                  for (final w in weapons)
                    _card(context, s, w.id, w.name,
                        'Урон ${w.dmg.toInt()} · дальность ${w.reach.toInt()} · скорость ${(1 / w.total).toStringAsFixed(1)}\n${w.desc}',
                        w.price, s.weapon, () => s.weapon = w.id),
                ]),
                ListView(padding: const EdgeInsets.all(10), children: [
                  for (final a in armors)
                    _card(context, s, a.id, a.name, 'Защита ${(a.defense * 100).round()}%', a.price, s.armor, () => s.armor = a.id,
                        dot: Color(a.color)),
                ]),
                ListView(padding: const EdgeInsets.all(10), children: [
                  for (final m in magics)
                    _card(context, s, m.id, m.name,
                        m.id == 'none' ? m.desc : 'Урон ${m.dmg.toInt()} · энергия ${m.cost.toInt()}\n${m.desc}',
                        m.price, s.magic, () => s.magic = m.id, dot: Color(m.color)),
                ]),
                ListView(padding: const EdgeInsets.all(10), children: [
                  for (final a in amulets)
                    _card(context, s, a.id, a.name, a.desc.isEmpty ? 'Слот пуст' : a.desc, a.price, s.amulet, () => s.amulet = a.id),
                ]),
                ListView(padding: const EdgeInsets.all(10), children: [
                  _upgrade(s, 'Здоровье', 'Сейчас ${s.maxHp.round()} HP (+12% за уровень)', s.hpLvl, s.hpUpgradeCost, () => s.hpLvl++),
                  _upgrade(s, 'Сила', 'Урон ×${s.dmgMul.toStringAsFixed(1)} (+10% за уровень)', s.dmgLvl, s.dmgUpgradeCost, () => s.dmgLvl++),
                  _upgrade(s, 'Энергия', 'Восстановление ${s.energyRegen.toStringAsFixed(1)}/с (+1.5 за уровень)', s.enLvl, s.enUpgradeCost, () => s.enLvl++),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }
}

// ───────────────────────── Достижения ─────────────────────────

class AchievementsScreen extends StatelessWidget {
  final Game game;
  const AchievementsScreen({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    final s = game.save;
    final got = claimAchievements(s);
    if (got.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => game.persist());
    }
    return Scaffold(
      appBar: AppBar(title: Text('Достижения ${s.claimed.length}/${achievements.length}')),
      body: Backdrop(
        child: ListView(padding: const EdgeInsets.all(10), children: [
          for (final a in achievements)
            Card(
              color: s.claimed.contains(a.id) ? const Color(0xFF1E3024) : const Color(0xFF1E1830),
              child: ListTile(
                leading: Icon(s.claimed.contains(a.id) ? Icons.emoji_events : Icons.lock_outline,
                    color: s.claimed.contains(a.id) ? gold : Colors.white38),
                title: Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${a.desc}${a.progress(s).isEmpty ? '' : '  ·  ${a.progress(s)}'}'),
                trailing: Text('+${a.reward} 🪙', style: const TextStyle(color: gold)),
              ),
            ),
        ]),
      ),
    );
  }
}

// ───────────────────────── Настройки ─────────────────────────

class SettingsScreen extends StatelessWidget {
  final Game game;
  const SettingsScreen({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final s = game.save;
        return Scaffold(
          appBar: AppBar(title: const Text('Настройки')),
          body: Backdrop(
            child: ListView(padding: const EdgeInsets.all(12), children: [
              SwitchListTile(title: const Text('Звук и музыка'), value: s.sound, onChanged: (v) { s.sound = v; game.persist(); }),
              SwitchListTile(title: const Text('Вибрация'), value: s.vibrate, onChanged: (v) { s.vibrate = v; game.persist(); }),
              SwitchListTile(
                  title: const Text('Режим для левши'),
                  subtitle: const Text('Движение справа, действия слева'),
                  value: s.leftHanded,
                  onChanged: (v) { s.leftHanded = v; game.persist(); }),
              ListTile(
                title: Text('Размер кнопок: ${(s.btnScale * 100).round()}%'),
                subtitle: Slider(
                  min: 0.7,
                  max: 1.4,
                  divisions: 7,
                  value: s.btnScale,
                  onChanged: (v) { s.btnScale = v; game.persist(); },
                ),
              ),
              ListTile(
                title: const Text('Сложность'),
                subtitle: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Легко')),
                    ButtonSegment(value: 1, label: Text('Нормально')),
                    ButtonSegment(value: 2, label: Text('Тяжело')),
                  ],
                  selected: {s.difficulty},
                  onSelectionChanged: (v) { s.difficulty = v.first; game.persist(); },
                ),
              ),
              const Divider(),
              ListTile(
                title: const Text('Статистика'),
                subtitle: Text('Побед: ${s.wins} · поражений: ${s.losses}\n'
                    'Парирований: ${s.parries} · критов: ${s.crits} · супер-ударов: ${s.specials}\n'
                    'Уклонений: ${s.dodges} · урона нанесено: ${s.dealt.round()}\n'
                    'Лучшая волна арены: ${s.arenaBest}'),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GBtn('Сбросить прогресс', () => _confirmReset(context), red: true, icon: Icons.delete_forever),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Yfee Duel v1.1\nРазработчик: @yfeeeee', style: TextStyle(color: Colors.white38)),
              ),
            ]),
          ),
        );
      },
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Сбросить весь прогресс?'),
        content: const Text('Монеты, предметы, звёзды и достижения будут удалены. Это нельзя отменить.'),
        actions: [
          GBtn('Сбросить', () {
            game.reset();
            Navigator.pop(ctx);
          }, red: true),
          GBtn('Отмена', () => Navigator.pop(ctx)),
        ],
      ),
    );
  }
}

// ───────────────────────── Как играть ─────────────────────────

class HowToScreen extends StatelessWidget {
  const HowToScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget h(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 4), child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ember)));
    Widget p(String t) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(t, style: const TextStyle(height: 1.35)));
    return Scaffold(
      appBar: AppBar(title: const Text('Как играть')),
      body: Backdrop(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          h('Цель'),
          p('Бой идёт до двух выигранных раундов (в арене — один раунд на волну). Раунд длится 60 секунд: побеждает тот, кто нокаутировал врага или к концу времени сохранил больше здоровья.'),
          h('Кнопки'),
          p('◀ ▶ — движение. ⤒ — прыжок (уходит от магии). 💨 — перекат: короткая неуязвимость, перезарядка 0.8 с.'),
          p('👊 — быстрый удар. Нажми несколько раз подряд — выйдет серия из трёх, последний удар сильнее. 🦵 — тяжёлый удар ногой. ⚔ — удар оружием из лавки.'),
          p('✨ — магия, тратит энергию (синяя полоса). Огонь поджигает, лёд замедляет, молния оглушает, пустота пробивает блок.'),
          p('🛡 — блок гасит 85% урона, но тратит энергию. Нажми блок прямо перед ударом врага — это парирование: урона нет, враг оглушён.'),
          h('Ярость и супер-удар'),
          p('Оранжевая полоса копится от ударов, полученного урона и парирований. Когда она заполнена, кнопка ⚡ загорается: супер-удар пробивает блок и даёт неуязвимость на время замаха.'),
          h('Звёзды'),
          p('★ — победа. ★★ — без потерянных раундов. ★★★ — ещё и больше половины здоровья в конце. Звёзды дают достижения.'),
          h('Прокачка'),
          p('За победы платят монеты. В лавке покупай оружие, броню, магию, амулеты и улучшай здоровье, силу и энергию. Повторные бои кампании приносят 35% награды, а вот арена платит за каждую волну полностью.'),
          h('Режимы'),
          p('Кампания — 20 боёв в 4 актах. Арена — бесконечные волны, каждая 5-я с чемпионом. Вдвоём — дуэль на одном телефоне, у каждого свой край экрана.'),
          h('Советы'),
          p('• Против защитников бей серией и пробивай блок магией.\n• Против магов сокращай дистанцию и прыгай через снаряды.\n• Против плутов не бей вслепую: они уходят перекатом.\n• Ежедневная награда в меню растёт семь дней подряд.'),
        ]),
      ),
    );
  }
}
