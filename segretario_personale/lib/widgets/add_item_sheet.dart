import 'package:flutter/material.dart';

import '../models/item.dart';
import '../services/item_repository.dart';
import '../theme.dart';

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
