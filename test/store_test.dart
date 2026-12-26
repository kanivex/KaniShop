import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/data/api.dart';
import 'package:store/domain/shop.dart';
import 'package:store/presentation/controllers.dart';
import 'package:store/presentation/screens.dart';

const product = Product(id: 1, title: 'Coat', price: 40);

class Memory implements SavedIds {
  Set<int> ids = {};
  bool fail = false;
  @override
  Future<Set<int>> read() async => Set.of(ids);
  @override
  Future<void> write(Set<int> values) async {
    if (fail) throw StateError('write failed');
    ids = Set.of(values);
  }
}

class FakeApi implements Products {
  final queries = <String>[];
  @override
  Future<Product> getById(int id) async =>
      const Product(id: 1, title: 'Coat', price: 35, description: 'Cotton');
  @override
  Future<List<Product>> search(String query) async {
    queries.add(query);
    return query.isEmpty ? [product] : [];
  }
}

void main() {
  test('Malformed values are never displayed as a zero price', () {
    expect(parseProduct({'id': 1, 'price': 'free'}), isNull);
    expect(parseProduct({'id': 1, 'price': double.nan}), isNull);
    final p = parseProduct({
      'id': 1,
      'price': 9,
      'rating': 10,
      'title': [],
      'thumbnail': 'http://example.com',
    });
    expect(p?.title, 'Товар №1');
    expect(p?.rating, isNull);
    expect(p?.image, isNull);
  });

  test('Late response cannot overwrite new data', () async {
    final old = Completer<int>();
    var calls = 0;
    final request = Request(() => calls++ == 0 ? old.future : Future.value(2));
    addTearDown(request.dispose);
    request.load();
    request.load();
    await Future<void>.delayed(Duration.zero);
    old.complete(1);
    await Future<void>.delayed(Duration.zero);
    expect(request.data, 2);
  });

  test('Favorites survive restart and failed writes', () async {
    final storage = Memory();
    final first = Favorites(storage, FakeApi());
    await first.restore();
    expect(await first.toggle(product), isTrue);
    first.dispose();
    final second = Favorites(storage, FakeApi());
    addTearDown(second.dispose);
    await second.restore();
    storage.fail = true;
    expect(await second.toggle(product), isFalse);
    expect(second.ids, [1]);
    storage.fail = false;
    expect(await second.toggle(product), isTrue);
    expect(storage.ids, isEmpty);
  });

  testWidgets('Search waits 350 ms and clears immediately', (tester) async {
    final api = FakeApi();
    await tester.pumpWidget(MaterialApp(home: StoreHome(api, Memory())));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    await tester.enterText(field, 'c');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(field, 'cat');
    await tester.pump(const Duration(milliseconds: 349));
    expect(api.queries, ['']);
    await tester.pumpAndSettle();
    expect(api.queries, ['', 'cat']);
    expect(find.textContaining('Ничего'), findsOneWidget);
    await tester.tap(find.byTooltip('Очистить'));
    await tester.pumpAndSettle();
    expect(find.text('Coat'), findsOneWidget);
  });

  testWidgets('Details load separately and share favorites with grid', (
    tester,
  ) async {
    final memory = Memory();
    await tester.pumpWidget(MaterialApp(home: StoreHome(FakeApi(), memory)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coat'));
    await tester.pumpAndSettle();
    expect(find.text('Cotton'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Добавить в избранное'));
    await tester.tap(find.byTooltip('Добавить в избранное'));
    await tester.pumpAndSettle();
    expect(memory.ids, {1});
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Избранное').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Удалить из избранного'));
    await tester.pumpAndSettle();
    expect(memory.ids, isEmpty);
    expect(find.textContaining('пока пусто'), findsOneWidget);
  });
}
