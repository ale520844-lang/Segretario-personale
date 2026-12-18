import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/item_repository.dart';
import '../theme.dart';
import '../widgets/action_card.dart';
import '../widgets/add_item_sheet.dart';
import '../widgets/category_overlay.dart';
import '../widgets/secretary_illustration.dart';
import 'list_screen.dart';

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
