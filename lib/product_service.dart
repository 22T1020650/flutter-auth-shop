import 'package:dio/dio.dart';

import 'product.dart';

class ProductService {
  ProductService({Dio? dio})
      : _dio = dio ?? Dio(BaseOptions(baseUrl: _baseUrl));

  static const String _baseUrl = 'https://dummyjson.com';
  final Dio _dio;

  static const Map<String, String> _titleMap = {
    'Essence Mascara Lash Princess': 'Mascara Lash Princess',
    'Eyeshadow Palette with Mirror': 'Bảng phấn mắt kèm gương',
    'Powder Canister': 'Hộp phấn phủ cao cấp',
    'Red Lipstick': 'Son đỏ quyến rũ',
    'Red Nail Polish': 'Sơn móng tay đỏ ruby',
    'Calvin Klein CK One': 'Nước hoa CK One',
    'Chanel Coco Noir Eau De': 'Nước hoa Chanel Coco Noir',
    'Dior J\'adore': 'Nước hoa Dior J’adore',
    'Dolce Shine Eau de': 'Nước hoa Dolce Shine',
    'Gucci Bloom Eau de': 'Nước hoa Gucci Bloom',
  };

  static const Map<String, String> _descMap = {
    'Essence Mascara Lash Princess':
        'Mascara giúp mi dày và cong hơn, phù hợp cho trang điểm hằng ngày.',
    'Eyeshadow Palette with Mirror':
        'Bảng màu mắt hiện đại với nhiều tông dễ phối, kèm gương tiện lợi.',
    'Powder Canister':
        'Phấn phủ giúp da mịn màng, kiềm dầu tốt và giữ lớp nền lâu hơn.',
    'Red Lipstick':
        'Son môi màu đỏ cổ điển, lên màu đẹp và phù hợp nhiều phong cách.',
    'Red Nail Polish':
        'Sơn móng tay đỏ nổi bật, tạo điểm nhấn sang trọng và cuốn hút.',
    'Calvin Klein CK One':
        'Nước hoa mùi hương trẻ trung, thanh lịch và dễ dùng mỗi ngày.',
    'Chanel Coco Noir Eau De':
        'Dòng nước hoa sang trọng với hương thơm quyến rũ và hiện đại.',
    'Dior J\'adore':
        'Nước hoa nữ tính với hương hoa thanh lịch, phù hợp đi tiệc.',
    'Dolce Shine Eau de':
        'Mùi hương ngọt nhẹ, tươi mới và dễ chịu cho phong cách năng động.',
    'Gucci Bloom Eau de': 'Nước hoa hương hoa mềm mại, nữ tính và cao cấp.',
  };

  Future<List<Product>> getProducts() async {
    final response =
        await _dio.get<Map<String, dynamic>>('/products?limit=100');
    final data = response.data;
    if (data == null) return [];

    final rawProducts = data['products'];
    if (rawProducts is! List) return [];

    return rawProducts
        .whereType<Map>()
        .map((item) => Product.fromJson(Map<String, dynamic>.from(item)))
        .where(
          (product) =>
              product.category.toLowerCase() == 'beauty' ||
              product.category.toLowerCase() == 'fragrances',
        )
        .map(_toVietnameseBeautyProduct)
        .toList();
  }

  Product _toVietnameseBeautyProduct(Product product) {
    final fallbackTitle = product.category.toLowerCase() == 'beauty'
        ? 'Mỹ phẩm cao cấp ${product.id}'
        : 'Nước hoa cao cấp ${product.id}';

    return product.copyWith(
      title: _titleMap[product.title] ?? fallbackTitle,
      description: _descMap[product.title] ??
          'Sản phẩm chăm sóc sắc đẹp cao cấp, phù hợp cho nhu cầu làm đẹp hằng ngày.',
      category:
          product.category.toLowerCase() == 'beauty' ? 'Mỹ phẩm' : 'Nước hoa',
    );
  }
}
