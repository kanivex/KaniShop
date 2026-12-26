import 'package:shared_preferences/shared_preferences.dart';

import '../domain/shop.dart';

class Preferences implements SavedIds {
  final _storage = SharedPreferencesAsync();
  static const _key = 'favorites.v1';

  @override
  Future<Set<int>> read() async {
    final values = await _storage.getStringList(_key) ?? const <String>[];
    return values
        .map(int.tryParse)
        .whereType<int>()
        .where((id) => id > 0)
        .toSet();
  }

  @override
  Future<void> write(Set<int> ids) =>
      _storage.setStringList(_key, ids.map((id) => id.toString()).toList());
}
