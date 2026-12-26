import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/shop.dart';

class Request<T extends Object> extends ChangeNotifier {
  Request(this._fetch);
  final Future<T> Function() _fetch;
  int _version = 0;
  Timer? _timer;
  T? data;
  String? error;

  void load({bool debounce = false}) {
    _timer?.cancel();
    final version = ++_version;
    data = null;
    error = null;
    notifyListeners();
    if (debounce) {
      _timer = Timer(const Duration(milliseconds: 350), () => _run(version));
    } else {
      _run(version);
    }
  }

  Future<void> _run(int version) async {
    try {
      final result = await _fetch();
      if (version != _version) return;
      data = result;
    } catch (e) {
      if (version != _version) return;
      error = e is ShopError ? e.message : 'Не удалось загрузить данные.';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _version++;
    _timer?.cancel();
    super.dispose();
  }
}

class Catalog {
  Catalog(this.api);
  final Products api;
  String _query = '';
  late final results = Request(() => api.search(_query))..load();

  void search(String input) {
    final next = input.trim();
    if (_query == next) return;
    _query = next;
    results.load(debounce: next.isNotEmpty);
  }

  void dispose() => results.dispose();
}

class Favorites extends ChangeNotifier {
  Favorites(this._storage, this._api);
  final SavedIds _storage;
  final Products _api;
  final _items = <int, Request<Product>>{};
  Set<int> _ids = {};
  List<int> get ids => _ids.toList().reversed.toList();
  bool contains(int id) => _ids.contains(id);
  bool ready = false, busy = false, _closed = false;
  String? error;

  Request<Product> item(int id) =>
      _items.putIfAbsent(id, () => Request(() => _api.getById(id))..load());

  Future<void> restore() async {
    if (busy || ready) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      _ids = await _storage.read();
    } catch (_) {
      error = 'Не удалось открыть избранное.';
    } finally {
      busy = false;
      ready = error == null;
      if (!_closed) notifyListeners();
    }
  }

  Future<bool> toggle(Product product) async {
    if (!ready || busy) return false;
    busy = true;
    notifyListeners();
    final next = Set.of(_ids);
    final id = product.id;
    if (!next.remove(id)) next.add(id);
    try {
      await _storage.write(next);
    } catch (_) {
      busy = false;
      if (!_closed) notifyListeners();
      return false;
    }
    if (_closed) return true;
    _ids = next;
    if (next.contains(id)) {
      _items[id] = Request(() => _api.getById(id))..data = product;
    } else {
      _items.remove(id)?.dispose();
    }
    busy = false;
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _closed = true;
    for (final request in _items.values) {
      request.dispose();
    }
    super.dispose();
  }
}
