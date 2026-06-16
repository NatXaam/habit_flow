import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/habit_api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
 
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const HabitFlowApp());
}
//notificaciones

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  get NotificationService => null;

  @override
  void initState() {
    super.initState();
    // Inicializar el servicio
    NotificationService.init();
    
    // Registrar el observador del ciclo de vida de la app
    WidgetsBinding.instance.addObserver(this);

    // Opcional: Mostrar una notificación la primera vez que se carga esta vista
    NotificationService.showQuickNotification(
      title: '¡Bienvenido a Habit Flow! 🌊',
      body: '¿Qué hábitos vamos a cumplir hoy?',
    );
  }

  @override
  void dispose() {
    // Es importante remover el observador cuando se destruye el widget
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    
    if (state == AppLifecycleState.resumed) {
      var NotificationService;
      NotificationService.showQuickNotification(
        title: '¡Habit Flow te espera! 🌊',
        body: 'No olvides registrar tu progreso de hoy.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Habit Flow')),
      body: Center(
        child: Text('Tus hábitos aquí'),
      ),
    );
  }
}

//MODELOS 

class Habit {
  final int id;
  String name;
  String icon;
  Color color;
  String category;
  Map<String, bool> completions;

  Habit({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.category = 'General',
    Map<String, bool>? completions,
  }) : completions = completions ?? {};

  factory Habit.fromJson(Map<String, dynamic> json) {
    final Map<String, bool> completions = {};
    if (json['completions'] != null) {
      for (final c in json['completions']) {
        completions[c['completed_on']] = true;
      }
    }
    return Habit(
      id: json['id'],
      name: json['name'],
      icon: json['icon'] ?? '⭐',
      color: HabitApiService.colorFromHex(json['color'] ?? '#A78BFA'),
      category: json['category'] ?? 'General',
      completions: completions,
    );
  }

  String get todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  bool get completedToday => completions[todayKey] ?? false;

  void toggleToday() {
    completions[todayKey] = !completedToday;
  }

  int get streak {
    int s = 0;
    final today = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final d = today.subtract(Duration(days: i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if (completions[key] == true) {
        s++;
      } else {
        break;
      }
    }
    return s;
  }

  int get totalCompleted => completions.values.where((v) => v).length;

  int get bestStreak {
    int best = 0;
    int current = 0;
    final sorted = completions.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList()
      ..sort();
    for (int i = 0; i < sorted.length; i++) {
      if (i == 0) {
        current = 1;
      } else {
        final prev = DateTime.parse(sorted[i - 1]);
        final curr = DateTime.parse(sorted[i]);
        if (curr.difference(prev).inDays == 1) {
          current++;
        } else {
          current = 1;
        }
      }
      if (current > best) best = current;
    }
    return best;
  }
}

class Event {
  final int id;
  String title;
  DateTime dateTime;
  String description;
  String priority;

  Event({
    required this.id,
    required this.title,
    required this.dateTime,
    this.description = '',
    this.priority = 'media',
  });

  Color get priorityColor {
    switch (priority) {
      case 'alta':
        return const Color(0xFFFF6B6B);
      case 'baja':
        return const Color(0xFF81C784);
      default:
        return const Color(0xFFA78BFA);
    }
  }
}

// CONSTANTES DE DISEÑO 

const kBg = Color(0xFF0A0A12);
const kSurface = Color(0xFF13131E);
const kSurface2 = Color(0xFF1A1A28);
const kBorder = Color(0xFF252535);
const kPrimary = Color(0xFF8B5CF6);
const kPrimaryLight = Color(0xFFA78BFA);
const kAccent = Color(0xFF06B6D4);
const kText = Colors.white;
const kTextSub = Color(0xFF8B8BA8);
const kTextMuted = Color(0xFF4A4A60);

//APP PRINCIPAL

class HabitFlowApp extends StatelessWidget {
  const HabitFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HabitFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(
          primary: kPrimary,
          surface: kSurface,
        ),
        fontFamily: 'Roboto',
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      home: const MainScreen(),
    );
  }
}

//PANTALLA PRINCIPAL

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> 
    with TickerProviderStateMixin, WidgetsBindingObserver { // <-- Agregado aquí
  
  int _currentIndex = 0;
  late AnimationController _navController;
  List<Habit> _habits = [];
  bool _loadingHabits = true;
  String? _errorHabits;


  final List<Event> _events = [
    Event(
      id: 1,
      title: 'Presentación de página web',
      dateTime: DateTime.now().add(const Duration(hours: 2)),
      description: 'Presentar avance del 90%',
      priority: 'alta',
    ),
    Event(
      id: 2,
      title: 'Revisión de proyecto',
      dateTime: DateTime.now().add(const Duration(days: 1, hours: 3)),
      description: 'Reunión con el equipo',
      priority: 'media',
    ),
  ];
  
  get NotificationService => null;

  @override
  void initState() {
    super.initState();
    _navController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    NotificationService.init();
    WidgetsBinding.instance.addObserver(this);
    _loadHabits();
  }

@override
  void dispose() {
   
    WidgetsBinding.instance.removeObserver(this);
    
    _navController.dispose();
    super.dispose();
  }


  // API
Future<void> _loadHabits() async {
  setState(() {
    _loadingHabits = true;
    _errorHabits = null;
  });

  try {
    final data = await HabitApiService.getHabits();

    _habits = data.map((h) => Habit(
      id: h.id,
      name: h.name,
      icon: h.icon,
      color: h.color,
      category: h.category,
      completions: {
        for (var c in h.completions) c: true,
      },
    )).toList();

    setState(() {
      _loadingHabits = false;
    });

  } catch (e) {
    setState(() {
      _errorHabits = 'No se pudo conectar con la API.';
      _loadingHabits = false;
    });
  }
}

  void _rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    // Pantalla de carga
    if (_loadingHabits) {
      return const Scaffold(
        backgroundColor: kBg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: kPrimary),
              SizedBox(height: 16),
              Text('Cargando hábitos...',
                  style: TextStyle(color: kTextSub, fontSize: 14)),
            ],
          ),
        ),
      );
    }

    // Pantalla de error
    if (_errorHabits != null) {
      return Scaffold(
        backgroundColor: kBg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('⚠️', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 16),
                Text(
                  _errorHabits!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kTextSub, fontSize: 15),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _loadHabits,
                  child: const Text('Reintentar',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final screens = [
      HomeScreen(habits: _habits, events: _events, onHabitToggle: _rebuild),
      HabitsScreen(habits: _habits, onChanged: _rebuild, onReload: _loadHabits),
      AgendaScreen(events: _events, onChanged: _rebuild),
      StatsScreen(habits: _habits),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: screens[_currentIndex],
        ),
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

//BOTTOM NAV

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': Icons.home_rounded, 'label': 'Inicio'},
      {'icon': Icons.check_circle_outline_rounded, 'label': 'Hábitos'},
      {'icon': Icons.calendar_month_rounded, 'label': 'Agenda'},
      {'icon': Icons.bar_chart_rounded, 'label': 'Estadísticas'},
    ];

    return Container(
      decoration: const BoxDecoration(
        color: kSurface,
        border: Border(top: BorderSide(color: kBorder, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: items.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final selected = currentIndex == i;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTap(i);
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? kPrimary.withValues(alpha: 0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item['icon'] as IconData,
                        color: selected ? kPrimaryLight : kTextMuted,
                        size: 22,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item['label'] as String,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: selected ? kPrimaryLight : kTextMuted,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

//PANTALLA INICIO

class HomeScreen extends StatefulWidget {
  final List<Habit> habits;
  final List<Event> events;
  final VoidCallback onHabitToggle;

  const HomeScreen({
    super.key,
    required this.habits,
    required this.events,
    required this.onHabitToggle,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _toggle(Habit h) async {
    HapticFeedback.mediumImpact();
    setState(() => h.toggleToday());
    widget.onHabitToggle();
    try {
      await HabitApiService.toggleHabit(h.id);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayEvents = widget.events
        .where((e) =>
            e.dateTime.year == now.year &&
            e.dateTime.month == now.month &&
            e.dateTime.day == now.day)
        .toList();
    final done = widget.habits.where((h) => h.completedToday).length;
    final total = widget.habits.length;
    final pct = total == 0 ? 0.0 : done / total;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: kPrimary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: kPrimary.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          _greeting(),
                          style: const TextStyle(
                            fontSize: 11,
                            color: kPrimaryLight,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('HabitFlow',
                      style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: kText,
                          letterSpacing: -0.5)),
                  Text(
                    '${_weekday(now.weekday)}, ${now.day} de ${_month(now.month)} ${now.year}',
                    style: const TextStyle(fontSize: 13, color: kTextSub),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: _ProgressCard(done: done, total: total, pct: pct),
            ),
          ),
          if (done == total && total > 0)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      kPrimary.withValues(alpha: 0.2),
                      kAccent.withValues(alpha: 0.1),
                    ]),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: kPrimary.withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    children: [
                      Text('🎉', style: TextStyle(fontSize: 20)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '¡Completaste todos habitos!',
                          style: TextStyle(
                              fontSize: 13,
                              color: kPrimaryLight,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: _SectionTitle('Hábitos de hoy')),
          if (widget.habits.isEmpty)
            const SliverToBoxAdapter(
                child: _EmptyState(
                    'Ve a Hábitos para agregar tus primeros hábitos'))
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _HabitTile(
                    habit: widget.habits[i],
                    onTap: () => _toggle(widget.habits[i])),
                childCount: widget.habits.length,
              ),
            ),
          const SliverToBoxAdapter(child: _SectionTitle('Eventos de hoy')),
          if (todayEvents.isEmpty)
            const SliverToBoxAdapter(
                child: _EmptyState('Sin eventos para hoy'))
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _EventTile(event: todayEvents[i]),
                childCount: todayEvents.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return '☀️ Buenos días';
    if (h < 18) return '🌤 Buenas tardes';
    return '🌙 Buenas noches';
  }
}

//PANTALLA HÁBITOS

class HabitsScreen extends StatefulWidget {
  final List<Habit> habits;
  final VoidCallback onChanged;
  final VoidCallback onReload;

  const HabitsScreen({
    super.key,
    required this.habits,
    required this.onChanged,
    required this.onReload,
  });

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  void _toggle(Habit h) async {
    HapticFeedback.mediumImpact();
    setState(() => h.toggleToday());
    widget.onChanged();
    try {
      await HabitApiService.toggleHabit(h.id);
    } catch (_) {}
  }

  void _showAddOrEditDialog({Habit? editing}) {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    String selectedIcon = editing?.icon ?? '⭐';
    Color selectedColor = editing?.color ?? const Color(0xFFCE93D8);
    String selectedCategory = editing?.category ?? 'General';

    final icons = [
      '💧','📚','🏃','🧘','🥗','😴','💊','🎯',
      '🎨','🎵','⭐','💪','🧠','🌿','☕'
    ];
    final colors = [
      const Color(0xFF4FC3F7), const Color(0xFF81C784),
      const Color(0xFFFF8A65), const Color(0xFFCE93D8),
      const Color(0xFFFFD54F), const Color(0xFF4DB6AC),
      const Color(0xFFFF8A9B), const Color(0xFF80CBC4),
    ];
    final categories = ['Salud','Mente','Deporte','Nutrición','Social','General'];

    showModalBottomSheet(
      context: context,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 8, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                      color: kBorder,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Text(editing != null ? 'Editar Hábito' : 'Nuevo Hábito',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800, color: kText)),
              const SizedBox(height: 16),
              _StyledInput(controller: nameCtrl, hint: 'Nombre del hábito'),
              const SizedBox(height: 14),
              const _Label('CATEGORÍA'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: categories.map((cat) => GestureDetector(
                  onTap: () => setModal(() => selectedCategory = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: selectedCategory == cat
                          ? kPrimary.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: selectedCategory == cat ? kPrimaryLight : kBorder),
                    ),
                    child: Text(cat,
                        style: TextStyle(
                          fontSize: 13,
                          color: selectedCategory == cat ? kPrimaryLight : kTextSub,
                          fontWeight: selectedCategory == cat
                              ? FontWeight.w600 : FontWeight.w400,
                        )),
                  ),
                )).toList(),
              ),
              const SizedBox(height: 14),
              const _Label('ÍCONO'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: icons.map((ic) => GestureDetector(
                  onTap: () => setModal(() => selectedIcon = ic),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: selectedIcon == ic
                          ? kPrimary.withValues(alpha: 0.2) : kSurface2,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selectedIcon == ic ? kPrimaryLight : kBorder,
                        width: selectedIcon == ic ? 1.5 : 1,
                      ),
                    ),
                    child: Center(child: Text(ic, style: const TextStyle(fontSize: 22))),
                  ),
                )).toList(),
              ),
              const SizedBox(height: 14),
              const _Label('COLOR'),
              const SizedBox(height: 8),
              Row(
                children: colors.map((c) => GestureDetector(
                  onTap: () => setModal(() => selectedColor = c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 36, height: 36,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: c, shape: BoxShape.circle,
                      border: Border.all(
                        color: selectedColor == c ? Colors.white : Colors.transparent,
                        width: 2.5,
                      ),
                      boxShadow: selectedColor == c
                          ? [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 8)]
                          : null,
                    ),
                    child: selectedColor == c
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                )).toList(),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    try {
                      if (editing != null) {
                      await HabitApiService.createHabit(
                      name: nameCtrl.text.trim(),
                      icon: selectedIcon,
                      color: HabitApiService.colorToHex(selectedColor),
                     category: selectedCategory,
                     );
                      } else {
                        await HabitApiService.createHabit(
                          name: nameCtrl.text.trim(),
                          icon: selectedIcon,
                          color: HabitApiService.colorToHex(selectedColor),
                          category: selectedCategory,
                        );
                      }
                      widget.onReload();
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    }
                    HapticFeedback.mediumImpact();
                  },
                  child: Text(
                    editing != null ? 'Guardar Cambios' : 'Agregar Hábito',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.habits.where((h) => h.completedToday).length;

    return Scaffold(
      backgroundColor: kBg,
      floatingActionButton: FloatingActionButton(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: () => _showAddOrEditDialog(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('MÓDULO',
                    style: TextStyle(fontSize: 11, color: kTextSub, letterSpacing: 2)),
                const Text('Mis Hábitos',
                    style: TextStyle(
                        fontSize: 30, fontWeight: FontWeight.w800,
                        color: kText, letterSpacing: -0.5)),
                const SizedBox(height: 4),
                Text('$done/${widget.habits.length} completados hoy',
                    style: const TextStyle(fontSize: 13, color: kTextSub)),
              ]),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: widget.habits.isEmpty
                  ? const Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('✨', style: TextStyle(fontSize: 48)),
                        SizedBox(height: 12),
                        Text('Toca + para agregar\ntu primer hábito',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: kTextSub, fontSize: 15)),
                      ]))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      itemCount: widget.habits.length,
                      itemBuilder: (ctx, i) {
                        final h = widget.habits[i];
                        return _HabitDetailTile(
                          habit: h,
                          onToggle: () => _toggle(h),
                          onEdit: () => _showAddOrEditDialog(editing: h),
                          onDelete: () async {
                            HapticFeedback.heavyImpact();
                            try {
                              await HabitApiService.deleteHabit(h.id);
                              widget.onReload();
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error al eliminar: $e'),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              }
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── PANTALLA AGENDA ────────────────────────────────────────

class AgendaScreen extends StatefulWidget {
  final List<Event> events;
  final VoidCallback onChanged;

  const AgendaScreen({super.key, required this.events, required this.onChanged});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  void _showAddDialog({Event? editing}) {
    final titleCtrl = TextEditingController(text: editing?.title ?? '');
    final descCtrl = TextEditingController(text: editing?.description ?? '');
    DateTime selectedDate = editing?.dateTime ?? DateTime.now();
    TimeOfDay selectedTime = editing != null
        ? TimeOfDay(hour: editing.dateTime.hour, minute: editing.dateTime.minute)
        : TimeOfDay.now();
    String selectedPriority = editing?.priority ?? 'media';

    showModalBottomSheet(
      context: context,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
              24, 8, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                      color: kBorder, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Text(editing != null ? 'Editar Evento' : 'Nuevo Evento',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800, color: kText)),
              const SizedBox(height: 16),
              _StyledInput(controller: titleCtrl, hint: 'Título del evento'),
              const SizedBox(height: 10),
              _StyledInput(controller: descCtrl, hint: 'Descripción (opcional)'),
              const SizedBox(height: 14),
              const _Label('PRIORIDAD'),
              const SizedBox(height: 8),
              Row(
                children: ['alta', 'media', 'baja'].map((p) {
                  final colors = {
                    'alta': const Color(0xFFFF6B6B),
                    'media': kPrimaryLight,
                    'baja': const Color(0xFF81C784),
                  };
                  final labels = {'alta': '🔴 Alta', 'media': '🟡 Media', 'baja': '🟢 Baja'};
                  final selected = selectedPriority == p;
                  return GestureDetector(
                    onTap: () => setModal(() => selectedPriority = p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? colors[p]!.withValues(alpha: 0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: selected ? colors[p]! : kBorder,
                            width: selected ? 1.5 : 1),
                      ),
                      child: Text(labels[p]!,
                          style: TextStyle(
                            fontSize: 13,
                            color: selected ? colors[p] : kTextSub,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                          )),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: selectedDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    builder: (c, child) => Theme(
                      data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(primary: kPrimary)),
                      child: child!,
                    ),
                  );
                  if (d != null) setModal(() => selectedDate = d);
                },
                child: _PickerRow(
                  icon: Icons.calendar_today_rounded,
                  text: '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () async {
                  final t = await showTimePicker(
                    context: ctx,
                    initialTime: selectedTime,
                    builder: (c, child) => Theme(
                      data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(primary: kPrimary)),
                      child: child!,
                    ),
                  );
                  if (t != null) setModal(() => selectedTime = t);
                },
                child: _PickerRow(
                  icon: Icons.access_time_rounded,
                  text: selectedTime.format(ctx),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    if (titleCtrl.text.trim().isEmpty) return;
                    final dt = DateTime(selectedDate.year, selectedDate.month,
                        selectedDate.day, selectedTime.hour, selectedTime.minute);
                    setState(() {
                      if (editing != null) {
                        editing.title = titleCtrl.text.trim();
                        editing.description = descCtrl.text.trim();
                        editing.dateTime = dt;
                        editing.priority = selectedPriority;
                      } else {
                        widget.events.add(Event(
                          id: DateTime.now().millisecondsSinceEpoch,
                          title: titleCtrl.text.trim(),
                          dateTime: dt,
                          description: descCtrl.text.trim(),
                          priority: selectedPriority,
                        ));
                      }
                      widget.events.sort((a, b) => a.dateTime.compareTo(b.dateTime));
                    });
                    widget.onChanged();
                    Navigator.pop(ctx);
                    HapticFeedback.mediumImpact();
                  },
                  child: Text(editing != null ? 'Guardar Cambios' : 'Agregar Evento',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, List<Event>> grouped = {};
    for (final e in widget.events) {
      final key =
          '${e.dateTime.year}-${e.dateTime.month.toString().padLeft(2, '0')}-${e.dateTime.day.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => []).add(e);
    }
    final keys = grouped.keys.toList()..sort();

    return Scaffold(
      backgroundColor: kBg,
      floatingActionButton: FloatingActionButton(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: () => _showAddDialog(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('MÓDULO',
                    style: TextStyle(fontSize: 11, color: kTextSub, letterSpacing: 2)),
                const Text('Agenda',
                    style: TextStyle(
                        fontSize: 30, fontWeight: FontWeight.w800,
                        color: kText, letterSpacing: -0.5)),
                Text(
                  '${widget.events.length} evento${widget.events.length != 1 ? 's' : ''} programado${widget.events.length != 1 ? 's' : ''}',
                  style: const TextStyle(fontSize: 13, color: kTextSub),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: keys.isEmpty
                  ? const Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('📅', style: TextStyle(fontSize: 48)),
                        SizedBox(height: 12),
                        Text('Toca + para agregar\ntu primer evento',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: kTextSub, fontSize: 15)),
                      ]))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      itemCount: keys.length,
                      itemBuilder: (ctx, i) {
                        final key = keys[i];
                        final evts = grouped[key]!;
                        final d = DateTime.parse(key);
                        final now = DateTime.now();
                        final isToday = d.year == now.year &&
                            d.month == now.month &&
                            d.day == now.day;
                        final isPast =
                            d.isBefore(DateTime(now.year, now.month, now.day));
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                              child: Row(children: [
                                if (isToday)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: kPrimary.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: kPrimary.withValues(alpha: 0.4)),
                                    ),
                                    child: const Text('HOY',
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 2,
                                            color: kPrimaryLight)),
                                  )
                                else
                                  Text(
                                    '${_weekday(d.weekday).toUpperCase()} ${d.day} ${_month(d.month).substring(0, 3).toUpperCase()}',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 2,
                                        color: isPast ? kTextMuted : kTextSub),
                                  ),
                              ]),
                            ),
                            ...evts.map((e) => _EventTile(
                                  event: e,
                                  onEdit: () => _showAddDialog(editing: e),
                                  onDelete: () => setState(() {
                                    widget.events.remove(e);
                                    widget.onChanged();
                                  }),
                                )),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── PANTALLA ESTADÍSTICAS ──────────────────────────────────

class StatsScreen extends StatelessWidget {
  final List<Habit> habits;
  const StatsScreen({super.key, required this.habits});

  @override
  Widget build(BuildContext context) {
    final totalCompletions = habits.fold(0, (sum, h) => sum + h.totalCompleted);
    final bestStreak =
        habits.fold(0, (best, h) => h.streak > best ? h.streak : best);
    final bestEver =
        habits.fold(0, (best, h) => h.bestStreak > best ? h.bestStreak : best);
    final todayDone = habits.where((h) => h.completedToday).length;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('MÓDULO',
                    style: TextStyle(fontSize: 11, color: kTextSub, letterSpacing: 2)),
                const Text('Estadísticas',
                    style: TextStyle(
                        fontSize: 30, fontWeight: FontWeight.w800,
                        color: kText, letterSpacing: -0.5)),
                const Text('Tu progreso en detalle',
                    style: TextStyle(fontSize: 13, color: kTextSub)),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.3,
                children: [
                  _StatCard(icon: '✅', label: 'Completados hoy',
                      value: '$todayDone/${habits.length}', color: kPrimary),
                  _StatCard(icon: '🔥', label: 'Racha activa',
                      value: '$bestStreak días', color: const Color(0xFFFF8A65)),
                  _StatCard(icon: '🏆', label: 'Mejor racha',
                      value: '$bestEver días', color: const Color(0xFFFFD54F)),
                  _StatCard(icon: '📈', label: 'Total logros',
                      value: '$totalCompletions', color: const Color(0xFF4FC3F7)),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: _SectionTitle('Detalle por hábito')),
          if (habits.isEmpty)
            const SliverToBoxAdapter(
                child: _EmptyState('Agrega hábitos para ver tus estadísticas'))
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _HabitStatTile(habit: habits[i]),
                childCount: habits.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

// ─── WIDGETS ────────────────────────────────────────────────

class _ProgressCard extends StatelessWidget {
  final int done, total;
  final double pct;
  const _ProgressCard({required this.done, required this.total, required this.pct});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [kSurface, kSurface2]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              RichText(
                text: TextSpan(children: [
                  TextSpan(text: '$done',
                      style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w900,
                          color: kText, height: 1)),
                  TextSpan(text: '/$total',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w400,
                          color: kTextSub)),
                ]),
              ),
              const SizedBox(height: 4),
              const Text('hábitos completados',
                  style: TextStyle(fontSize: 12, color: kTextSub)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct,
                  backgroundColor: kBorder,
                  valueColor: AlwaysStoppedAnimation<Color>(
                      pct == 1.0 ? const Color(0xFF81C784) : kPrimary),
                  minHeight: 6,
                ),
              ),
            ]),
          ),
          const SizedBox(width: 20),
          SizedBox(
            width: 72, height: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: pct, strokeWidth: 6,
                  backgroundColor: kBorder,
                  valueColor: AlwaysStoppedAnimation<Color>(
                      pct == 1.0 ? const Color(0xFF81C784) : kPrimary),
                  strokeCap: StrokeCap.round,
                ),
                Text('${(pct * 100).round()}%',
                    style: const TextStyle(fontSize: 14,
                        fontWeight: FontWeight.w800, color: kText)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitTile extends StatelessWidget {
  final Habit habit;
  final VoidCallback onTap;
  const _HabitTile({required this.habit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final done = habit.completedToday;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: done ? habit.color.withValues(alpha: 0.1) : kSurface2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: done ? habit.color.withValues(alpha: 0.35) : kBorder),
        ),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: done ? habit.color : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: done ? habit.color : kTextMuted, width: 2),
            ),
            child: done
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Text(habit.icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(habit.name,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                      color: done ? kTextSub : kText,
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor: kTextSub)),
              Text(habit.category,
                  style: const TextStyle(fontSize: 11, color: kTextMuted)),
            ]),
          ),
          if (habit.streak > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: habit.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20)),
              child: Text('🔥 ${habit.streak}',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                      color: habit.color)),
            ),
        ]),
      ),
    );
  }
}

class _HabitDetailTile extends StatelessWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _HabitDetailTile({
    required this.habit,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  List<bool> _getLast7() {
    final today = DateTime.now();
    return List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return habit.completions[key] ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = habit.completedToday;
    final last7 = _getLast7();
    final days = ['D', 'L', 'M', 'X', 'J', 'V', 'S'];

    return Dismissible(
      key: Key('habit_${habit.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
        ),
        child: const Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 24),
          SizedBox(height: 4),
          Text('Eliminar', style: TextStyle(color: Colors.redAccent, fontSize: 11)),
        ]),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: kSurface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('¿Eliminar "${habit.name}"?',
                style: const TextStyle(color: kText, fontSize: 17)),
            content: const Text('Esta acción no se puede deshacer.',
                style: TextStyle(color: kTextSub, fontSize: 14)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar',
                      style: TextStyle(color: kTextSub))),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Eliminar',
                      style: TextStyle(
                          color: Colors.redAccent, fontWeight: FontWeight.w700))),
            ],
          ),
        );
      },
      onDismissed: (_) => onDelete(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: done ? habit.color.withValues(alpha: 0.08) : kSurface2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: done ? habit.color.withValues(alpha: 0.3) : kBorder),
        ),
        child: Column(children: [
          Row(children: [
            GestureDetector(
              onTap: onToggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: done ? habit.color : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: done ? habit.color : kTextMuted, width: 2),
                ),
                child: done
                    ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Text(habit.icon, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(habit.name,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                        color: done ? kTextSub : kText,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: kTextSub)),
                Text(habit.category,
                    style: const TextStyle(fontSize: 11, color: kTextMuted)),
              ]),
            ),
            GestureDetector(
              onTap: onEdit,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    color: kSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kBorder)),
                child: const Icon(Icons.edit_outlined, size: 14, color: kTextSub),
              ),
            ),
            const SizedBox(width: 8),
            if (habit.streak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: habit.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20)),
                child: Text('🔥 ${habit.streak}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                        color: habit.color)),
              ),
          ]),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: last7.asMap().entries.map((entry) {
              final d = DateTime.now().subtract(Duration(days: 6 - entry.key));
              final completed = entry.value;
              final isToday = entry.key == 6;
              return Column(children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: completed ? habit.color : kSurface,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: isToday
                          ? habit.color
                          : completed
                              ? habit.color.withValues(alpha: 0.8)
                              : kBorder,
                      width: isToday ? 2 : 1,
                    ),
                    boxShadow: completed
                        ? [BoxShadow(
                            color: habit.color.withValues(alpha: 0.3),
                            blurRadius: 6)]
                        : null,
                  ),
                  child: completed
                      ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                      : null,
                ),
                const SizedBox(height: 5),
                Text(days[d.weekday % 7],
                    style: TextStyle(
                        fontSize: 10,
                        color: isToday ? habit.color : kTextMuted,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w400)),
              ]);
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: kSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kBorder)),
              child: Text('${habit.totalCompleted} veces en total',
                  style: const TextStyle(fontSize: 11, color: kTextSub)),
            ),
            const SizedBox(width: 8),
            if (habit.bestStreak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: kSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kBorder)),
                child: Text('🏆 Mejor: ${habit.bestStreak} días',
                    style: const TextStyle(fontSize: 11, color: kTextSub)),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  final Event event;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;
  const _EventTile({required this.event, this.onDelete, this.onEdit});

  @override
  Widget build(BuildContext context) {
    final time =
        '${event.dateTime.hour.toString().padLeft(2, '0')}:${event.dateTime.minute.toString().padLeft(2, '0')}';
    final now = DateTime.now();
    final isPast = event.dateTime.isBefore(now);

    return Opacity(
      opacity: isPast ? 0.5 : 1.0,
      child: Container(
        margin: const EdgeInsets.fromLTRB(0, 0, 0, 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kSurface2,
          borderRadius: BorderRadius.circular(14),
          border: Border(
            left: BorderSide(color: event.priorityColor, width: 3),
            top: const BorderSide(color: kBorder),
            right: const BorderSide(color: kBorder),
            bottom: const BorderSide(color: kBorder),
          ),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.access_time_rounded, size: 12, color: event.priorityColor),
                const SizedBox(width: 4),
                Text(time,
                    style: TextStyle(fontSize: 11, color: event.priorityColor,
                        fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: event.priorityColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(event.priority.toUpperCase(),
                      style: TextStyle(fontSize: 9, color: event.priorityColor,
                          fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                ),
              ]),
              const SizedBox(height: 5),
              Text(event.title,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                      color: isPast ? kTextSub : kText,
                      decoration: isPast ? TextDecoration.lineThrough : null,
                      decorationColor: kTextSub)),
              if (event.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(event.description,
                      style: const TextStyle(fontSize: 12, color: kTextMuted)),
                ),
            ]),
          ),
          if (onEdit != null)
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 16, color: kTextMuted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          if (onDelete != null)
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.close_rounded, size: 18, color: kTextMuted),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
        ]),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String icon, label, value;
  final Color color;
  const _StatCard({required this.icon, required this.label,
      required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurface2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Text(icon, style: const TextStyle(fontSize: 22)),
            const Spacer(),
            Container(width: 8, height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(fontSize: 22,
                fontWeight: FontWeight.w800, color: kText)),
            Text(label, style: const TextStyle(fontSize: 11, color: kTextSub)),
          ]),
        ],
      ),
    );
  }
}

class _HabitStatTile extends StatelessWidget {
  final Habit habit;
  const _HabitStatTile({required this.habit});

  @override
  Widget build(BuildContext context) {
    final last30 = List.generate(30, (i) {
      final d = DateTime.now().subtract(Duration(days: 29 - i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return habit.completions[key] ?? false;
    });
    final last30done = last30.where((v) => v).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurface2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(habit.icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(child: Text(habit.name,
              style: const TextStyle(fontSize: 15,
                  fontWeight: FontWeight.w600, color: kText))),
          if (habit.streak > 0)
            Text('🔥 ${habit.streak}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                    color: habit.color)),
        ]),
        const SizedBox(height: 12),
        Wrap(
          spacing: 4, runSpacing: 4,
          children: last30.map((done) => Container(
            width: 18, height: 18,
            decoration: BoxDecoration(
              color: done ? habit.color : kSurface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                  color: done ? habit.color.withValues(alpha: 0.5) : kBorder),
            ),
          )).toList(),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: last30done / 30,
                backgroundColor: kBorder,
                valueColor: AlwaysStoppedAnimation<Color>(habit.color),
                minHeight: 5,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('$last30done/30 días',
              style: const TextStyle(fontSize: 11, color: kTextSub)),
        ]),
      ]),
    );
  }
}

// ─── WIDGETS AUXILIARES ─────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
        child: Text(text.toUpperCase(),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                letterSpacing: 2, color: kTextSub)),
      );
}

class _EmptyState extends StatelessWidget {
  final String msg;
  const _EmptyState(this.msg);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Text(msg,
            style: const TextStyle(fontSize: 14, color: kTextMuted)),
      );
}

class _StyledInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  const _StyledInput({required this.controller, required this.hint});
  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        style: const TextStyle(color: kText, fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: kTextMuted),
          filled: true,
          fillColor: kBg,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kBorder)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kBorder)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kPrimaryLight, width: 1.5)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      );
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 11, color: kTextSub,
          letterSpacing: 1.5, fontWeight: FontWeight.w600));
}

class _PickerRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _PickerRow({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
            color: kBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kBorder)),
        child: Row(children: [
          Icon(icon, color: kPrimaryLight, size: 18),
          const SizedBox(width: 10),
          Text(text, style: const TextStyle(color: kText, fontSize: 15)),
        ]),
      );
}

// ─── HELPERS ────────────────────────────────────────────────

String _weekday(int w) =>
    ['', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'][w];

String _month(int m) => [
      '', 'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ][m];