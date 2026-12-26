import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../domain/shop.dart';

Dio createClient() {
  final client = Dio(
    BaseOptions(
      baseUrl: 'https://dummyjson.com',
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
      followRedirects: false,
    ),
  );
  client.interceptors.add(
    InterceptorsWrapper(
      onError: (error, handler) {
        if (kDebugMode) {
          debugPrint(
            'GET ${error.requestOptions.path} ${error.type} ${error.response?.statusCode}',
          );
        }
        handler.next(error);
      },
    ),
  );
  return client;
}

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

double? _number(Object? value) =>
    value is num && value.isFinite && value >= 0 ? value.toDouble() : null;

String? _image(Object? value) {
  final uri = Uri.tryParse(_text(value) ?? '');
  return uri != null && uri.scheme == 'https' && uri.host == 'cdn.dummyjson.com'
      ? uri.toString()
      : null;
}

Product? parseProduct(Object? json) {
  if (json is! Map) return null;
  final id = json['id'];
  final price = _number(json['price']);
  if (id is! int || id <= 0 || price == null) return null;
  final images = json['images'];
  final rating = _number(json['rating']);
  return Product(
    id: id,
    price: price,
    title: _text(json['title']) ?? 'Товар №$id',
    image:
        (images is List
            ? images.map(_image).whereType<String>().firstOrNull
            : null) ??
        _image(json['thumbnail']),
    category: _text(json['category']) ?? 'Без категории',
    description: _text(json['description']) ?? 'Описание отсутствует',
    rating: rating != null && rating <= 5 ? rating : null,
  );
}

String _message(DioException error) => switch (error.type) {
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout => 'Сервер долго не отвечает.',
  DioExceptionType.connectionError => 'Проверьте подключение к интернету.',
  DioExceptionType.badCertificate =>
    'Не удалось установить защищённое соединение.',
  DioExceptionType.badResponse => switch (error.response?.statusCode) {
    404 => 'Товар больше недоступен.',
    429 => 'Слишком много запросов. Попробуйте чуть позже.',
    _ => 'Магазин временно недоступен.',
  },
  _ => 'Не удалось получить данные.',
};

class ProductApi implements Products {
  ProductApi(this._client);
  final Dio _client;
  static const _invalid = ShopError('Получены некорректные данные.');

  Future<Object?> _get(String path, [Map<String, Object>? params]) async {
    try {
      return (await _client.get<Object?>(path, queryParameters: params)).data;
    } on DioException catch (error) {
      throw ShopError(_message(error));
    }
  }

  @override
  Future<List<Product>> search(String query) async {
    final body = await _get(query.isEmpty ? '/products' : '/products/search', {
      'limit': 0,
      if (query.isNotEmpty) 'q': query,
    });
    final rows = body is Map ? body['products'] : null;
    if (rows is! List) throw _invalid;
    final products = rows.map(parseProduct).whereType<Product>().toList();
    if (rows.isNotEmpty && products.isEmpty) throw _invalid;
    return products;
  }

  @override
  Future<Product> getById(int id) async {
    final product = parseProduct(await _get('/products/$id'));
    if (product == null || product.id != id) throw _invalid;
    return product;
  }
}
