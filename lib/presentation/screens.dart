import 'package:material_ui/material_ui.dart';

import '../domain/shop.dart';
import 'controllers.dart';
import 'components.dart';

class StoreHome extends StatefulWidget {
  const StoreHome(this.api, this.storage, {super.key});
  final Products api;
  final SavedIds storage;
  @override
  State<StoreHome> createState() => _StoreHomeState();
}

class _StoreHomeState extends State<StoreHome> {
  late final catalog = Catalog(widget.api);
  late final saved = Favorites(widget.storage, widget.api)..restore();
  final input = TextEditingController();
  final tab = ValueNotifier(0);

  @override
  void dispose() {
    catalog.dispose();
    saved.dispose();
    input.dispose();
    tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: tab,
    builder: (context, index, child) => Scaffold(
      appBar: AppBar(title: Text(index == 0 ? 'Каталог' : 'Избранное')),
      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: ValueListenableBuilder(
                    valueListenable: input,
                    builder: (_, value, child) => TextField(
                      controller: input,
                      onChanged: catalog.search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Найти товар',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: value.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Очистить',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  input.clear();
                                  catalog.search('');
                                },
                              ),
                        filled: true,
                        fillColor: const Color(0xfff0f0ee),
                        border: const OutlineInputBorder(
                          borderRadius: radius,
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Result(
                    catalog.results,
                    (list) => list.isEmpty
                        ? const Notice(
                            'Ничего не найдено. Попробуйте другое название.',
                          )
                        : _grid(list.length, (i) => _card(list[i])),
                  ),
                ),
              ],
            ),
            if (index == 1)
              ListenableBuilder(
                listenable: saved,
                builder: (_, child) {
                  if (saved.error != null)
                    return Notice(saved.error!, retry: saved.restore);
                  if (!saved.ready)
                    return const Center(child: CircularProgressIndicator());
                  final ids = saved.ids;
                  if (ids.isEmpty)
                    return const Notice(
                      'В избранном пока пусто.\nНажмите на сердце у товара.',
                    );
                  return _grid(
                    ids.length,
                    (i) => Result(
                      saved.item(ids[i]),
                      _card,
                      key: ValueKey(ids[i]),
                    ),
                  );
                },
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) {
          FocusManager.instance.primaryFocus?.unfocus();
          tab.value = i;
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Каталог',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Избранное',
          ),
        ],
      ),
    ),
  );

  Widget _grid(int count, Widget Function(int) tile) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final columns = ((constraints.maxWidth + 12) / (176 * scale))
          .floor()
          .clamp(1, 6)
          .toInt();
      final width = (constraints.maxWidth - 32 - 12 * (columns - 1)) / columns;
      return GridView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 20,
          crossAxisSpacing: 12,
          mainAxisExtent: width + 24 + 76 * scale,
        ),
        itemCount: count,
        itemBuilder: (_, i) => tile(i),
      );
    },
  );

  Widget _card(Product p) => InkWell(
    borderRadius: radius,
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => Details(widget.api, p.id, saved)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Photo(p),
              Positioned(top: 4, right: 4, child: Heart(p, saved)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          price(p),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          p.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, height: 1.4, color: muted),
        ),
      ],
    ),
  );
}

class Details extends StatefulWidget {
  const Details(this.api, this.id, this.saved, {super.key});
  final Products api;
  final int id;
  final Favorites saved;
  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  late final request = Request(() => widget.api.getById(widget.id))..load();
  @override
  void dispose() {
    request.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: Result(
        request,
        (p) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(aspectRatio: 1.1, child: Photo(p, large: true)),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.category.toUpperCase(),
                          style: const TextStyle(
                            color: muted,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const Icon(Icons.star_rounded, color: accent, size: 20),
                      const SizedBox(width: 4),
                      Text(p.rating?.toStringAsFixed(2) ?? 'Нет оценок'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    p.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          price(p),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Heart(p, widget.saved),
                    ],
                  ),
                  const Divider(height: 40, color: Color(0xffefefef)),
                  Text(
                    p.description,
                    style: const TextStyle(fontSize: 16, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
