class Product {
  const Product({
    required this.id,
    required this.title,
    required this.price,
    this.image,
    this.rating,
    this.category = 'Без категории',
    this.description = 'Описание отсутствует',
  });

  final int id;
  final String title, category, description;
  final double price;
  final double? rating;
  final String? image;
}

abstract interface class Products {
  Future<List<Product>> search(String query);
  Future<Product> getById(int id);
}

abstract interface class SavedIds {
  Future<Set<int>> read();
  Future<void> write(Set<int> ids);
}

class ShopError implements Exception {
  const ShopError(this.message);
  final String message;
}
