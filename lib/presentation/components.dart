import 'package:material_ui/material_ui.dart';

import '../domain/shop.dart';
import 'controllers.dart';

const accent = Color(0xff365c4a);
const muted = Color(0xff6b7280);
const paper = Color(0xfffafafa);
const ink = Color(0xff111111);
const radius = BorderRadius.all(Radius.circular(12));

String price(Product p) => '\$${p.price.toStringAsFixed(2)}';

class Notice extends StatelessWidget {
  const Notice(this.text, {this.retry, super.key});
  final String text;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (retry != null)
            TextButton(onPressed: retry, child: const Text('Повторить')),
        ],
      ),
    ),
  );
}

class Result<T extends Object> extends StatelessWidget {
  const Result(this.request, this.content, {super.key});
  final Request<T> request;
  final Widget Function(T) content;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: request,
    builder: (_, child) {
      final data = request.data;
      final error = request.error;
      if (error != null) return Notice(error, retry: request.load);
      if (data == null)
        return const Center(child: CircularProgressIndicator.adaptive());
      return content(data);
    },
  );
}

class Photo extends StatelessWidget {
  const Photo(this.product, {this.large = false, super.key});
  final Product product;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final url = product.image;
    const missing = Center(
      child: Icon(Icons.image_not_supported_outlined, color: muted),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xfff3f3f1),
        borderRadius: radius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: url == null
            ? missing
            : Image.network(
                url,
                fit: BoxFit.contain,
                semanticLabel: product.title,
                cacheWidth: large ? null : 480,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const Center(
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                errorBuilder: (_, error, stack) => missing,
              ),
      ),
    );
  }
}

class Heart extends StatelessWidget {
  const Heart(this.product, this.saved, {super.key});
  final Product product;
  final Favorites saved;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: saved,
    builder: (context, child) {
      final selected = saved.contains(product.id);
      return IconButton(
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: accent,
        ),
        tooltip: selected ? 'Удалить из избранного' : 'Добавить в избранное',
        icon: Icon(selected ? Icons.favorite : Icons.favorite_border, size: 20),
        onPressed: saved.busy
            ? null
            : () async {
                final messenger = ScaffoldMessenger.of(context);
                if (!saved.ready) await saved.restore();
                if (!context.mounted) return;
                final ok = await saved.toggle(product);
                if (!ok && context.mounted && messenger.mounted) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Не удалось обновить избранное.'),
                    ),
                  );
                }
              },
      );
    },
  );
}
