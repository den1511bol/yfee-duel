// Yfee Duel — меню, карта боёв, магазин. Разработчик: @yfeeeee
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game/models.dart';
import 'ui/fight_screen.dart';

const _saveKey = 'yfee_duel_save_v1';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final prefs = await SharedPreferences.getInstance();
  runApp(YfeeDuelApp(prefs: prefs, save: Save.decode(prefs.getString(_saveKey))));
}

class YfeeDuelApp extends StatelessWidget {
  final SharedPreferences prefs;
  final Save save;
  const YfeeDuelApp({super.key, required this.prefs, required this.save});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Yfee Duel',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange, brightness: Brightness.dark),
        ),
        home: MenuScreen(prefs: prefs, save: save),
      );
}

class MenuScreen extends StatefulWidget {
  final SharedPreferences prefs;
  final Save save;
  const MenuScreen({super.key, required this.prefs, required this.save});
  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  Save get s => widget.save;

  Future<void> persist() async {
    await widget.prefs.setString(_saveKey, s.encode());
    if (mounted) setState(() {});
  }

  Future<void> fight(int i) async {
    final won = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => FightScreen(save: s, index: i)));
    if (won == true) {
      s.coins += opponents[i].reward;
      if (i == s.defeated) s.defeated = i + 1;
    }
    await persist();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Yfee Duel'),
          actions: [
            Center(child: Padding(padding: const EdgeInsets.only(right: 8), child: Text('🪙 ${s.coins}', style: const TextStyle(fontSize: 18, color: Colors.amber)))),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Бои'), Tab(text: 'Лавка')]),
        ),
        body: TabBarView(children: [_map(), _shop()]),
      ),
    );
  }

  Widget _map() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: opponents.length,
      itemBuilder: (_, i) {
        final o = opponents[i];
        final open = i <= s.defeated;
        final done = i < s.defeated;
        final header = i == 0 || opponents[i - 1].act != o.act;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (header)
            Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(actNames[o.act], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          Card(
            child: ListTile(
              enabled: open,
              leading: Icon(o.boss ? Icons.whatshot : Icons.sports_martial_arts, color: o.boss ? Colors.redAccent : null),
              title: Text('${o.name}${o.boss ? ' — БОСС' : ''}'),
              subtitle: Text('Награда: ${o.reward} 🪙   Здоровье: ${o.hp.toInt()}'),
              trailing: done ? const Icon(Icons.check_circle, color: Colors.green) : (open ? const Icon(Icons.play_arrow) : const Icon(Icons.lock)),
              onTap: open ? () => fight(i) : null,
            ),
          ),
        ]);
      },
    );
  }

  Widget _shop() {
    Widget section(String t) => Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));

    Widget item(String id, String name, String info, int price, String equipped, void Function() equip) {
      final owned = s.owned.contains(id);
      final on = equipped == id;
      return Card(
        child: ListTile(
          title: Text(name),
          subtitle: Text(info),
          trailing: on
              ? const Chip(label: Text('Надето'))
              : owned
                  ? FilledButton(onPressed: () { equip(); persist(); }, child: const Text('Надеть'))
                  : FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.green),
                      onPressed: s.coins >= price
                          ? () { s.coins -= price; s.owned.add(id); equip(); persist(); }
                          : null,
                      child: Text('$price 🪙')),
        ),
      );
    }

    Widget upgrade(String name, String info, int lvl, int cost, VoidCallback apply) => Card(
          child: ListTile(
            title: Text('$name  ур. $lvl/${Save.maxLevel}'),
            subtitle: Text(info),
            trailing: lvl >= Save.maxLevel
                ? const Chip(label: Text('Макс'))
                : FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.green),
                    onPressed: s.coins >= cost ? () { s.coins -= cost; apply(); persist(); } : null,
                    child: Text('$cost 🪙')),
          ),
        );

    return ListView(padding: const EdgeInsets.all(12), children: [
      section('Прокачка'),
      upgrade('Здоровье', 'Сейчас ${s.maxHp.toInt()} HP', s.hpLvl, s.hpUpgradeCost, () => s.hpLvl++),
      upgrade('Сила', 'Урон ×${s.dmgMul.toStringAsFixed(1)}', s.dmgLvl, s.dmgUpgradeCost, () => s.dmgLvl++),
      section('Оружие'),
      for (final w in weapons)
        item(w.id, w.name, 'Урон ${w.dmg.toInt()} · дальность ${w.reach.toInt()}', w.price, s.weapon, () => s.weapon = w.id),
      section('Броня'),
      for (final a in armors)
        item(a.id, a.name, 'Защита ${(a.defense * 100).toInt()}%', a.price, s.armor, () => s.armor = a.id),
      section('Магия'),
      for (final m in magics)
        item(m.id, m.name, m.id == 'none' ? '—' : 'Урон ${m.dmg.toInt()} · энергия ${m.cost.toInt()}', m.price, s.magic, () => s.magic = m.id),
    ]);
  }
}
