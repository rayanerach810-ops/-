
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ASWSMApp());
}

class ASWSMApp extends StatelessWidget {
  const ASWSMApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ASWSM Futsal',
      locale: const Locale('ar'),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class Player {
  int number;
  String name;
  Player(this.number, this.name);

  Map<String, dynamic> toJson() =>
      {'number': number, 'name': name};

  factory Player.fromJson(Map<String, dynamic> json) =>
      Player(json['number'], json['name']);
}

class CardEvent {
  int playerNumber;
  String type;
  String half;
  int minute;

  CardEvent(this.playerNumber, this.type, this.half, this.minute);

  Map<String, dynamic> toJson() => {
    'playerNumber': playerNumber,
    'type': type,
    'half': half,
    'minute': minute,
  };

  factory CardEvent.fromJson(Map<String, dynamic> json) =>
      CardEvent(
        json['playerNumber'],
        json['type'],
        json['half'],
        json['minute'],
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Player> players = [];
  List<CardEvent> events = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final p = prefs.getString('players');
    final e = prefs.getString('events');

    setState(() {
      if (p != null) {
        players = (jsonDecode(p) as List)
            .map((x) => Player.fromJson(x))
            .toList();
      }
      if (e != null) {
        events = (jsonDecode(e) as List)
            .map((x) => CardEvent.fromJson(x))
            .toList();
      }
      loading = false;
    });
  }

  Future<void> saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'players',
      jsonEncode(players.map((p) => p.toJson()).toList()),
    );
    await prefs.setString(
      'events',
      jsonEncode(events.map((e) => e.toJson()).toList()),
    );
  }

  int yellowCount(int number) {
    return events.where((e) =>
      e.playerNumber == number && e.type == 'صفراء'
    ).length;
  }

  int redCount(int number) {
    return events.where((e) =>
      e.playerNumber == number && e.type == 'حمراء'
    ).length;
  }

  Future<void> addPlayer() async {
    final nameController = TextEditingController();
    final numberController = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة لاعب'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'اسم اللاعب',
              ),
            ),
            TextField(
              controller: numberController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'رقم القميص',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final number = int.tryParse(numberController.text);

              if (name.isEmpty || number == null ||
                  number < 0 || number > 99 ||
                  players.any((p) => p.number == number)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تحقق من الاسم والرقم، فالرقم يجب ألا يكون مكرراً'),
                  ),
                );
                return;
              }

              setState(() {
                players.add(Player(number, name));
              });
              await saveData();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> addCard() async {
    if (players.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أضف اللاعبين أولاً'),
        ),
      );
      return;
    }

    int selectedPlayer = players.first.number;
    String selectedType = 'صفراء';
    String selectedHalf = 'الشوط الأول';
    int minute = 1;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, updateDialog) => AlertDialog(
          title: const Text('تسجيل بطاقة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedPlayer,
                  decoration: const InputDecoration(
                    labelText: 'اللاعب',
                  ),
                  items: players.map((p) =>
                    DropdownMenuItem(
                      value: p.number,
                      child: Text('${p.name} - #${p.number}'),
                    )
                  ).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      updateDialog(() => selectedPlayer = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'نوع البطاقة',
                  ),
                  items: ['صفراء', 'حمراء'].map((v) =>
                    DropdownMenuItem(value: v, child: Text(v))
                  ).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      updateDialog(() => selectedType = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedHalf,
                  decoration: const InputDecoration(
                    labelText: 'الشوط',
                  ),
                  items: ['الشوط الأول', 'الشوط الثاني'].map((v) =>
                    DropdownMenuItem(value: v, child: Text(v))
                  ).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      updateDialog(() => selectedHalf = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: '1',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'الدقيقة',
                  ),
                  onChanged: (v) {
                    minute = int.tryParse(v) ?? 1;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                if (minute < 1 || minute > 40) {
                  return;
                }

                setState(() {
                  events.add(CardEvent(
                    selectedPlayer,
                    selectedType,
                    selectedHalf,
                    minute,
                  ));
                });

                await saveData();

                final count = yellowCount(selectedPlayer);
                final name = players
                    .firstWhere((p) => p.number == selectedPlayer)
                    .name;

                if (ctx.mounted) Navigator.pop(ctx);

                if (selectedType == 'صفراء' && count == 4) {
                  if (!mounted) return;
                  showDialog(
                    context: context,
                    builder: (c) => AlertDialog(
                      icon: const Icon(
                        Icons.warning_amber,
                        color: Colors.red,
                        size: 45,
                      ),
                      title: const Text('تنبيه مهم'),
                      content: Text(
                        'اللاعب $name وصل إلى 4 إنذارات صفراء. يرجى مراجعة وضعه وفق نظام المسابقة.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('حسناً'),
                        ),
                      ],
                    ),
                  );
                }
              },
              child: const Text('تسجيل'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> deletePlayer(Player player) async {
    setState(() {
      players.remove(player);
      events.removeWhere(
        (e) => e.playerNumber == player.number,
      );
    });
    await saveData();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green.shade800,
          foregroundColor: Colors.white,
          title: const Text(
            'ASWSM FUTSAL',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.green.shade800,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.sports_soccer,
                    color: Colors.white,
                    size: 55,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'فريق ASWSM',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'إدارة اللاعبين والبطاقات',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _statCard(
                    'اللاعبون',
                    '${players.length}',
                    Icons.people,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard(
                    'الصفراء',
                    '${events.where((e) => e.type == 'صفراء').length}',
                    Icons.square,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard(
                    'الحمراء',
                    '${events.where((e) => e.type == 'حمراء').length}',
                    Icons.square,
                    Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: addPlayer,
              icon: const Icon(Icons.person_add),
              label: const Text('إضافة لاعب جديد'),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: addCard,
              icon: const Icon(Icons.add_alert),
              label: const Text('تسجيل بطاقة للاعب'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.orange.shade800,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'قائمة اللاعبين',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (players.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('لم تتم إضافة أي لاعب بعد'),
                ),
              ),
            ...players.map((p) => Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.green.shade800,
                  foregroundColor: Colors.white,
                  child: Text('${p.number}'),
                ),
                title: Text(
                  p.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  'صفراء: ${yellowCount(p.number)} | حمراء: ${redCount(p.number)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (yellowCount(p.number) >= 4)
                      const Icon(Icons.warning, color: Colors.red),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      onPressed: () => deletePlayer(p),
                    ),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 22),
            const Text(
              'سجل البطاقات والمباريات',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (events.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('لا توجد بطاقات مسجلة'),
              ),
            ...events.reversed.map((e) {
              final player = players.where(
                (p) => p.number == e.playerNumber,
              );
              final name = player.isEmpty
                  ? 'لاعب محذوف'
                  : player.first.name;

              return Card(
                child: ListTile(
                  leading: Icon(
                    Icons.square,
                    color: e.type == 'صفراء'
                        ? Colors.amber
                        : Colors.red,
                    size: 30,
                  ),
                  title: Text('$name - #${e.playerNumber}'),
                  subtitle: Text(
                    '${e.type} | ${e.half} | الدقيقة ${e.minute}',
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
