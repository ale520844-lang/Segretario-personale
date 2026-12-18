import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============ theme.dart ============
/// Palette ispirata a Revolut (solo dark mode).
class AppColors {
  static const background = Color(0xFF000000);
  static const surface = Color(0xFF1C1C1E);
  static const surfaceHigh = Color(0xFF242426);
  static const border = Color(0x14FFFFFF); // bianco al ~8%
  static const accent = Color(0xFF0075EB);
  static const textSecondary = Color(0xFF8E8E93);
  static const danger = Color(0xFFFF453A);
}

/// Decorazione comune per card/riquadri: angoli molto arrotondati,
/// bordo quasi impercettibile e ombra leggera.
BoxDecoration surfaceDecoration({double radius = 24, Color color = AppColors.surface}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: AppColors.border, width: 1),
    boxShadow: const [
      BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 8)),
    ],
  );
}

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide.none,
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.accent,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
    // Sans-serif di sistema (SF Pro su iOS, Roboto su Android), titoli bold.
    textTheme: base.textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: Colors.white,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceHigh,
      hintStyle: const TextStyle(color: AppColors.textSecondary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      modalBackgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

// ============ models/item.dart ============
/// Le 4 categorie dell'app.
enum Category { todo, daily, goal, appointment }

extension CategoryX on Category {
  String get label => switch (this) {
        Category.todo => 'Da Fare',
        Category.daily => 'Giornalieri',
        Category.goal => 'Obiettivi',
        Category.appointment => 'Appuntamenti',
      };

  IconData get icon => switch (this) {
        Category.todo => Icons.check_circle_outline_rounded,
        Category.daily => Icons.wb_sunny_outlined,
        Category.goal => Icons.track_changes_rounded,
        Category.appointment => Icons.event_rounded,
      };
}

/// Un elemento salvato (attività, abitudine, obiettivo o appuntamento).
class Item {
  final String id;
  final Category category;
  final String title;
  final String note;
  final DateTime? dateTime; // solo per gli appuntamenti
  final DateTime createdAt;
  DateTime? completedAt;

  Item({
    required this.id,
    required this.category,
    required this.title,
    this.note = '',
    this.dateTime,
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// I "Giornalieri" si azzerano ogni giorno: sono completati
  /// solo se la data di completamento è oggi.
  bool get isDone {
    if (completedAt == null) return false;
    if (category != Category.daily) return true;
    final n = DateTime.now(), c = completedAt!;
    return n.year == c.year && n.month == c.month && n.day == c.day;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.name,
        'title': title,
        'note': note,
        'dateTime': dateTime?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        id: j['id'] as String,
        category: Category.values.byName(j['category'] as String),
        title: j['title'] as String,
        note: (j['note'] as String?) ?? '',
        dateTime: j['dateTime'] == null ? null : DateTime.parse(j['dateTime'] as String),
        createdAt: DateTime.parse(j['createdAt'] as String),
        completedAt: j['completedAt'] == null ? null : DateTime.parse(j['completedAt'] as String),
      );
}

// ============ services/item_repository.dart ============
/// Gestisce la lista degli elementi e li salva in locale
/// (shared_preferences, come stringa JSON).
class ItemRepository extends ChangeNotifier {
  static const _key = 'items_v1';

  final SharedPreferences _prefs;
  List<Item> _items;

  ItemRepository._(this._prefs, this._items);

  static Future<ItemRepository> load() async {
    final prefs = await SharedPreferences.getInstance();
    var items = <Item>[];
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        items = (jsonDecode(raw) as List)
            .map((e) => Item.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        items = []; // dati corrotti: si riparte da zero
      }
    }
    return ItemRepository._(prefs, items);
  }

  /// Elementi di una categoria, già ordinati.
  List<Item> itemsFor(Category c) {
    final list = _items.where((i) => i.category == c).toList();
    if (c == Category.appointment) {
      list.sort((a, b) => a.dateTime!.compareTo(b.dateTime!));
    } else {
      list.sort((a, b) {
        if (a.isDone != b.isDone) return a.isDone ? 1 : -1; // i completati in fondo
        return b.createdAt.compareTo(a.createdAt);
      });
    }
    return list;
  }

  Future<void> add(Item item) async {
    _items.add(item);
    await _save();
  }

  Future<void> toggle(String id) async {
    final item = _items.firstWhere((i) => i.id == id);
    item.completedAt = item.isDone ? null : DateTime.now();
    await _save();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((i) => i.id == id);
    await _save();
  }

  Future<void> _save() async {
    notifyListeners();
    await _prefs.setString(_key, jsonEncode(_items.map((i) => i.toJson()).toList()));
  }
}

// ============ widgets/secretary_illustration.dart ============
/// Illustrazione geometrica del "segretario digitale", disegnata via codice.
class SecretaryIllustration extends StatelessWidget {
  final double size;
  const SecretaryIllustration({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.scale(scale: v, child: child),
      ),
      child: CustomPaint(size: Size.square(size), painter: _SecretaryPainter()),
    );
  }
}

class _SecretaryPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    // Alone luminoso di sfondo.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.accent.withAlpha(90), Colors.transparent],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Anelli concentrici sottili.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withAlpha(28);
    canvas.drawCircle(c, r * 0.82, ring);
    canvas.drawCircle(c, r * 0.62, ring);

    // Disco interno.
    final disc = Rect.fromCircle(center: c, radius: r * 0.62);
    canvas.drawCircle(c, r * 0.62, Paint()..color = AppColors.surface);

    // Busto (ritagliato nel disco).
    canvas.save();
    canvas.clipPath(Path()..addOval(disc));
    final body = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.44), width: r * 0.86, height: r * 0.6),
      topLeft: Radius.circular(r * 0.42),
      topRight: Radius.circular(r * 0.42),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.accent, Color(0xFF004FA3)],
        ).createShader(body.outerRect),
    );
    // Colletto/cravatta stilizzata.
    final tie = Path()
      ..moveTo(c.dx, c.dy + r * 0.2)
      ..lineTo(c.dx - r * 0.06, c.dy + r * 0.3)
      ..lineTo(c.dx, c.dy + r * 0.55)
      ..lineTo(c.dx + r * 0.06, c.dy + r * 0.3)
      ..close();
    canvas.drawPath(tie, Paint()..color = Colors.white);
    canvas.restore();

    // Testa.
    final headC = Offset(c.dx, c.dy - r * 0.1);
    canvas.drawCircle(headC, r * 0.2, Paint()..color = Colors.white);

    // Cuffia (arco + microfono).
    final headset = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.04
      ..strokeCap = StrokeCap.round
      ..color = AppColors.accent;
    canvas.drawArc(Rect.fromCircle(center: headC, radius: r * 0.27), 3.14159, 3.14159, false, headset);
    canvas.drawCircle(headC.translate(-r * 0.27, r * 0.02), r * 0.05, Paint()..color = AppColors.accent);
    canvas.drawCircle(headC.translate(r * 0.27, r * 0.02), r * 0.05, Paint()..color = AppColors.accent);
    final mic = Path()
      ..moveTo(headC.dx + r * 0.27, headC.dy + r * 0.04)
      ..quadraticBezierTo(headC.dx + r * 0.27, headC.dy + r * 0.24, headC.dx + r * 0.08, headC.dy + r * 0.24);
    canvas.drawPath(mic, headset);

    // Badge "spunta" in alto a destra.
    final badgeC = Offset(c.dx + r * 0.62, c.dy - r * 0.62);
    canvas.drawCircle(badgeC, r * 0.14, Paint()..color = AppColors.accent);
    final check = Path()
      ..moveTo(badgeC.dx - r * 0.06, badgeC.dy)
      ..lineTo(badgeC.dx - r * 0.015, badgeC.dy + r * 0.05)
      ..lineTo(badgeC.dx + r * 0.07, badgeC.dy - r * 0.05);
    canvas.drawPath(
      check,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.035
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );

    // Puntini decorativi.
    final dot = Paint()..color = Colors.white.withAlpha(70);
    canvas.drawCircle(Offset(c.dx - r * 0.78, c.dy + r * 0.2), 3, dot);
    canvas.drawCircle(Offset(c.dx + r * 0.8, c.dy + r * 0.35), 2.5, dot);
    canvas.drawCircle(Offset(c.dx - r * 0.55, c.dy - r * 0.72), 2, dot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============ widgets/action_card.dart ============
/// Riquadro rettangolare della Home ("Aggiungi" / "Visualizza").
class ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const ActionCard({super.key, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: surfaceDecoration(),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                    child: Icon(icon, color: Colors.white, size: 24),
                  ),
                  Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============ widgets/category_overlay.dart ============
/// Overlay al centro dello schermo con la griglia 2x2 delle categorie.
/// Restituisce la categoria scelta (o null se chiuso).
Future<Category?> pickCategory(BuildContext context, {required String title}) {
  return showGeneralDialog<Category>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Chiudi',
    barrierColor: Colors.black.withAlpha(200),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, _, __) => _CategoryGrid(title: title),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _CategoryGrid extends StatelessWidget {
  final String title;
  const _CategoryGrid({required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                ),
                const SizedBox(height: 20),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  children: [
                    for (final c in Category.values) _CategoryTile(category: c),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final Category category;
  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: surfaceDecoration(),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => Navigator.of(context).pop(category),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(category.icon, size: 36, color: AppColors.accent),
              const SizedBox(height: 12),
              Text(
                category.label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============ widgets/add_item_sheet.dart ============
String two(int n) => n.toString().padLeft(2, '0');

/// Formatta una data/ora come "18/12/2026 · 09:30".
String formatDateTime(DateTime d) =>
    '${two(d.day)}/${two(d.month)}/${d.year} · ${two(d.hour)}:${two(d.minute)}';

/// Apre il modulo di inserimento. Restituisce true se è stato salvato qualcosa.
Future<bool> showAddItemSheet(BuildContext context, ItemRepository repo, Category category) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddItemForm(repo: repo, category: category),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Aggiunto in ${category.label}')));
  }
  return saved ?? false;
}

class _AddItemForm extends StatefulWidget {
  final ItemRepository repo;
  final Category category;
  const _AddItemForm({required this.repo, required this.category});

  @override
  State<_AddItemForm> createState() => _AddItemFormState();
}

class _AddItemFormState extends State<_AddItemForm> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  DateTime? _when;
  String? _error;

  bool get _isAppointment => widget.category == Category.appointment;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _when ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when ?? now),
    );
    if (time == null) return;
    setState(() => _when = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Inserisci un titolo');
      return;
    }
    if (_isAppointment && _when == null) {
      setState(() => _error = 'Scegli data e ora');
      return;
    }
    await widget.repo.add(Item(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      category: widget.category,
      title: title,
      note: _note.text.trim(),
      dateTime: _isAppointment ? _when : null,
    ));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Alza il modulo quando compare la tastiera.
      padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Icon(widget.category.icon, color: AppColors.accent),
              const SizedBox(width: 10),
              Text('Nuovo • ${widget.category.label}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 20),
            TextField(
              controller: _title,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Titolo'),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Nota (opzionale)'),
            ),
            if (_isAppointment) ...[
              const SizedBox(height: 12),
              Material(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _pickDateTime,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    child: Row(children: [
                      const Icon(Icons.schedule_rounded, color: AppColors.accent),
                      const SizedBox(width: 12),
                      Text(
                        _when == null ? 'Data e ora' : formatDateTime(_when!),
                        style: TextStyle(
                          fontSize: 16,
                          color: _when == null ? AppColors.textSecondary : Colors.white,
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: const Text('Salva', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============ screens/list_screen.dart ============
/// Elenco degli elementi di una categoria: checkbox + swipe per eliminare.
class ListScreen extends StatelessWidget {
  final ItemRepository repo;
  final Category category;
  const ListScreen({super.key, required this.repo, required this.category});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(category.label)),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: () => showAddItemSheet(context, repo, category),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      // Si ricostruisce da solo quando i dati cambiano.
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final items = repo.itemsFor(category);
          if (items.isEmpty) return _EmptyState(category: category);
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _ItemTile(repo: repo, item: items[i]),
          );
        },
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final ItemRepository repo;
  final Item item;
  const _ItemTile({required this.repo, required this.item});

  @override
  Widget build(BuildContext context) {
    final done = item.isDone;
    final subtitle = [
      if (item.dateTime != null) formatDateTime(item.dateTime!),
      if (item.note.isNotEmpty) item.note,
    ].join('\n');

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        repo.remove(item.id);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Elemento eliminato')));
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 28),
      ),
      child: Container(
        decoration: surfaceDecoration(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Checkbox(
              value: done,
              onChanged: (_) => repo.toggle(item.id),
              shape: const CircleBorder(),
              activeColor: AppColors.accent,
              side: const BorderSide(color: AppColors.textSecondary, width: 1.5),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: done ? AppColors.textSecondary : Colors.white,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final Category category;
  const _EmptyState({required this.category});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 56, color: AppColors.textSecondary),
          const SizedBox(height: 16),
          const Text('Ancora niente qui', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Tocca + per aggiungere il primo elemento',
              style: TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// ============ screens/home_screen.dart ============
class HomeScreen extends StatelessWidget {
  final ItemRepository repo;
  const HomeScreen({super.key, required this.repo});

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 6) return 'Buonanotte';
    if (h < 13) return 'Buongiorno';
    if (h < 18) return 'Buon pomeriggio';
    return 'Buonasera';
  }

  /// Mostra la griglia delle categorie, poi apre modulo o elenco.
  Future<void> _open(BuildContext context, {required bool adding}) async {
    final category = await pickCategory(
      context,
      title: adding ? 'Cosa vuoi aggiungere?' : 'Cosa vuoi vedere?',
    );
    if (category == null || !context.mounted) return;
    if (adding) {
      await showAddItemSheet(context, repo, category);
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ListScreen(repo: repo, category: category)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_greeting, style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              const Text(
                'Il tuo segretario',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8),
              ),
              // Illustrazione al centro-alto, si adatta allo spazio disponibile.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final size = math.min(math.min(box.maxWidth, box.maxHeight), 300.0);
                    return Center(child: SecretaryIllustration(size: size));
                  },
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: ActionCard(
                      icon: Icons.add_rounded,
                      label: 'Aggiungi',
                      onTap: () => _open(context, adding: true),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ActionCard(
                      icon: Icons.format_list_bulleted_rounded,
                      label: 'Visualizza',
                      onTap: () => _open(context, adding: false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============ main.dart ============
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Barra di stato con icone chiare su sfondo scuro.
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  // Carica i dati salvati prima di mostrare l'app.
  final repo = await ItemRepository.load();
  runApp(SegretarioApp(repo: repo));
}

class SegretarioApp extends StatelessWidget {
  final ItemRepository repo;
  const SegretarioApp({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Segretario',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      themeMode: ThemeMode.dark, // Solo tema notte
      darkTheme: buildTheme(),
      home: HomeScreen(repo: repo),
    );
  }
}
