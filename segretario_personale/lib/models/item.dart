import 'package:flutter/material.dart';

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
