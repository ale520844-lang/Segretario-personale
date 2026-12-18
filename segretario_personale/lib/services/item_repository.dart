import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/item.dart';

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
