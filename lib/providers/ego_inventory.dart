import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum EgoItem {
  sparks(2, 'Star trail', 'An arc of gold stars follows each attack.'),
  crown(3, 'Solar crown', 'A floating gold crown for any guardian.'),
  aurora(4, 'Aurora', 'A mint and lilac theme for Home and the focus timer.'),
  rift(6, 'Rift strike', 'A second, violet slash splits the final impact.');

  const EgoItem(this.cost, this.title, this.description);
  final int cost;
  final String title;
  final String description;
  bool get androidOnly => this != aurora;
}

// Unique purchases are the debit ledger. Prices are recorded when an item is
// unlocked, so moving the shop price later never changes a user's balance.
class EgoInventory {
  static const _key = 'ego_inventory_v1';
  static const _bridge = MethodChannel('com.sdes.focus/blocker');
  final Map<String, int> _paid = {};
  final Set<String> _equipped = {};
  int get spent => _paid.values.fold(0, (sum, n) => sum + n);
  bool owns(EgoItem item) => _paid.containsKey(item.name);
  bool equipped(EgoItem item) => _equipped.contains(item.name);
  bool busy = false;

  Future<void> restore(SharedPreferences prefs) async {
    final raw = prefs.getString(_key);
    if (raw == null) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _paid
      ..clear()
      ..addAll(Map<String, int>.from(data['paid']));
    _equipped
      ..clear()
      ..addAll(List<String>.from(data['equipped']).where(_paid.containsKey));
    await _sync();
  }

  Future<void> _sync() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _bridge.invokeMethod<void>('egoEffects', _equipped.toList());
    } on MissingPluginException {
      // Flutter-only preview.
    } on PlatformException catch (e) {
      debugPrint('Could not sync Ego effects: $e');
    }
  }

  Future<bool> change(EgoItem item, {required int available, required bool enable}) async {
    if (busy || (!owns(item) && (!enable || available < item.cost))) return false;
    busy = true;
    try {
      final paid = {..._paid};
      paid.putIfAbsent(item.name, () => item.cost);
      final active = {..._equipped};
      if (enable) {
        active.add(item.name);
      } else {
        active.remove(item.name);
      }
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(_key, jsonEncode({'paid': paid, 'equipped': active.toList()}));
      if (!saved) return false;
      _paid
        ..clear()
        ..addAll(paid);
      _equipped
        ..clear()
        ..addAll(active);
      await _sync();
      return true;
    } finally {
      busy = false;
    }
  }

  Future<void> preview(EgoItem item) =>
      _bridge.invokeMethod<void>('previewEgo', {..._equipped, item.name}.toList());
}
