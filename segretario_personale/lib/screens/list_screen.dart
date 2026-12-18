import 'package:flutter/material.dart';

import '../models/item.dart';
import '../services/item_repository.dart';
import '../theme.dart';
import '../widgets/add_item_sheet.dart';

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
