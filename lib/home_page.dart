import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'app_user.dart';
import 'product.dart';
import 'auth_controller.dart';
import 'cart_service.dart';
import 'product_service.dart';
import 'author_page.dart';
import 'login_page.dart';
import 'product_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.controller});

  final AuthController controller;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ProductService _productService = ProductService();
  final NumberFormat _vndFormat = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );

  late Future<AppUser?> _profileFuture;
  late Future<List<Product>> _productsFuture;

  int _selectedIndex = 0;
  int _cartCount = 0;
  String _searchText = '';
  String _selectedCategory = 'Tất cả';

  final Set<int> _favoriteIds = <int>{};
  final Set<int> _animatingCartIds = <int>{};

  @override
  void initState() {
    super.initState();
    _profileFuture = widget.controller.fetchCurrentProfile();
    _productsFuture = _productService.getProducts();
    _loadCartCount();
  }

  String _toVnd(double price) {
    const rate = 25000;
    return _vndFormat.format(price * rate);
  }

  Future<void> _loadCartCount() async {
    final count = await CartService.instance.getCartCount();
    if (!mounted) return;
    setState(() {
      _cartCount = count;
    });
  }

  void _reloadAll() {
    setState(() {
      _profileFuture = widget.controller.fetchCurrentProfile();
      _productsFuture = _productService.getProducts();
    });
    _loadCartCount();
  }

  Future<void> _logout() async {
    Navigator.of(context).pop();
    await widget.controller.logout();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginPage(controller: widget.controller),
      ),
      (route) => false,
    );
  }

  void _toggleFavorite(Product product) {
    final isFavorite = _favoriteIds.contains(product.id);
    setState(() {
      if (isFavorite) {
        _favoriteIds.remove(product.id);
      } else {
        _favoriteIds.add(product.id);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite
              ? '${product.title} đã bỏ khỏi yêu thích'
              : '${product.title} đã thêm vào yêu thích',
        ),
      ),
    );
  }

  Future<void> _addToCart(Product product) async {
    setState(() {
      _animatingCartIds.add(product.id);
    });

    await CartService.instance.addToCart(
      productId: product.id,
      title: product.title,
      price: product.price,
      thumbnail: product.thumbnail,
    );

    await _loadCartCount();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.title} đã thêm vào giỏ hàng')),
    );

    Future.delayed(const Duration(milliseconds: 420), () {
      if (!mounted) return;
      setState(() {
        _animatingCartIds.remove(product.id);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0
              ? 'Hồ sơ'
              : _selectedIndex == 1
                  ? 'Sản phẩm'
                  : 'Giỏ hàng',
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                onPressed: () {
                  setState(() => _selectedIndex = 2);
                },
                icon: const Icon(Icons.shopping_cart_outlined),
              ),
              if (_cartCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$_cartCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            onPressed: _reloadAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      drawer: Drawer(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: Colors.white,
                    backgroundImage: (user?.image?.isNotEmpty ?? false)
                        ? NetworkImage(user!.image!)
                        : null,
                    child: (user?.image?.isNotEmpty ?? false)
                        ? null
                        : const Icon(Icons.person,
                            color: Color(0xFF0F766E), size: 34),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user?.fullName.isNotEmpty == true
                        ? user!.fullName
                        : user?.username ?? 'Guest',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user?.email ?? '',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _drawerTile(
              icon: Icons.person_outline,
              title: 'Hồ sơ',
              selected: _selectedIndex == 0,
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedIndex = 0);
              },
            ),
            _drawerTile(
              icon: Icons.shopping_bag_outlined,
              title: 'Sản phẩm',
              selected: _selectedIndex == 1,
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedIndex = 1);
              },
            ),
            _drawerTile(
              icon: Icons.shopping_cart_outlined,
              title: 'Giỏ hàng',
              selected: _selectedIndex == 2,
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedIndex = 2);
              },
            ),
            _drawerTile(
              icon: Icons.info_outline,
              title: 'Thông tin tác giả',
              selected: false,
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AuthorPage()),
                );
              },
            ),
            const Spacer(),
            const Divider(height: 1),
            _drawerTile(
              icon: Icons.logout,
              title: 'Đăng xuất',
              selected: false,
              onTap: _logout,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildProfile(user),
          _buildProducts(),
          _buildCart(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          if (index == 2) {
            _loadCartCount();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Hồ sơ',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Sản phẩm',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_cart_outlined),
            selectedIcon: Icon(Icons.shopping_cart),
            label: 'Giỏ hàng',
          ),
        ],
      ),
    );
  }

  Widget _drawerTile({
    required IconData icon,
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: selected ? const Color(0xFFE6FFFA) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          leading: Icon(
            icon,
            color: selected ? const Color(0xFF0F766E) : const Color(0xFF334155),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color:
                  selected ? const Color(0xFF0F766E) : const Color(0xFF0F172A),
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _buildProfile(AppUser? user) {
    return FutureBuilder<AppUser?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        final profile = snapshot.data ?? user;

        if (snapshot.connectionState == ConnectionState.waiting &&
            profile == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (profile == null) {
          return const Center(child: Text('Chưa có dữ liệu người dùng'));
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF14B8A6).withOpacity(0.22),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 46,
                    backgroundColor: Colors.white,
                    backgroundImage: (profile.image?.isNotEmpty ?? false)
                        ? NetworkImage(profile.image!)
                        : null,
                    child: (profile.image?.isNotEmpty ?? false)
                        ? null
                        : const Icon(Icons.person,
                            color: Color(0xFF0F766E), size: 42),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    profile.fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    profile.email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _profileStatCard(
                          icon: Icons.shopping_bag_outlined,
                          value: '12',
                          label: 'Đơn hàng',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _profileStatCard(
                          icon: Icons.favorite_border_rounded,
                          value: '${_favoriteIds.length}',
                          label: 'Yêu thích',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _profileStatCard(
                          icon: Icons.star_outline_rounded,
                          value: '125',
                          label: 'Điểm',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Thông tin cá nhân',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 12),
            _profileInfoCard(
              icon: Icons.person_outline,
              title: 'Tên đăng nhập',
              value: profile.username,
            ),
            _profileInfoCard(
              icon: Icons.email_outlined,
              title: 'Email',
              value: profile.email,
            ),
            _profileInfoCard(
              icon: Icons.badge_outlined,
              title: 'Mã người dùng',
              value: '${profile.id}',
            ),
          ],
        );
      },
    );
  }

  Widget _profileStatCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFE6FFFA),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: const Color(0xFF0F766E)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProducts() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            onChanged: (value) {
              setState(() {
                _searchText = value.trim().toLowerCase();
              });
            },
            decoration: InputDecoration(
              hintText: 'Tìm sản phẩm mỹ phẩm...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: [
              _categoryChip('Tất cả'),
              _categoryChip('Mỹ phẩm'),
              _categoryChip('Nước hoa'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<Product>>(
            future: _productsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildLoadingGrid();
              }

              if (snapshot.hasError) {
                return Center(
                    child: Text('Lỗi tải sản phẩm: ${snapshot.error}'));
              }

              final products = (snapshot.data ?? []).where((product) {
                final matchSearch =
                    product.title.toLowerCase().contains(_searchText) ||
                        product.description.toLowerCase().contains(_searchText);

                final matchCategory = _selectedCategory == 'Tất cả'
                    ? true
                    : product.category == _selectedCategory;

                return matchSearch && matchCategory;
              }).toList();

              if (products.isEmpty) {
                return const Center(
                    child: Text('Không tìm thấy sản phẩm phù hợp'));
              }

              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 280,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 395,
                ),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final product = products[index];
                  return _buildProductCard(product);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _categoryChip(String label) {
    final isSelected = _selectedCategory == label;

    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) {
          setState(() {
            _selectedCategory = label;
          });
        },
        selectedColor: const Color(0xFFCCFBF1),
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? const Color(0xFF0F766E) : const Color(0xFF334155),
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildLoadingGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 280,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 395,
      ),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Container(
                  height: 180,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                    height: 16,
                    width: double.infinity,
                    color: const Color(0xFFE2E8F0)),
                const SizedBox(height: 8),
                Container(
                    height: 12, width: 100, color: const Color(0xFFE2E8F0)),
                const SizedBox(height: 8),
                Container(
                    height: 12,
                    width: double.infinity,
                    color: const Color(0xFFE2E8F0)),
                const SizedBox(height: 8),
                Container(
                    height: 12, width: 160, color: const Color(0xFFE2E8F0)),
                const Spacer(),
                Container(
                    height: 38,
                    width: double.infinity,
                    color: const Color(0xFFE2E8F0)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductCard(Product product) {
    final isFavorite = _favoriteIds.contains(product.id);
    final isAnimating = _animatingCartIds.contains(product.id);

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProductDetailPage(product: product),
          ),
        );
        _loadCartCount();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF8FAFC), Color(0xFFF1F5F9)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Image.network(
                        product.thumbnail,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) {
                          return const Center(
                            child: Icon(Icons.image_not_supported_outlined,
                                size: 42),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 1,
                        child: IconButton(
                          onPressed: () => _toggleFavorite(product),
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite
                                ? Colors.redAccent
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                product.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                product.category,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF0F766E),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                product.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF475569),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    _toVnd(product.price),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                  const SizedBox(width: 2),
                  Text(
                    product.rating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: isAnimating
                        ? const Color(0xFF14B8A6)
                        : const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => _addToCart(product),
                  icon: AnimatedScale(
                    scale: isAnimating ? 1.2 : 1,
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      isAnimating
                          ? Icons.check_circle
                          : Icons.shopping_cart_checkout,
                    ),
                  ),
                  label: Text(isAnimating ? 'Đã thêm' : 'Thêm vào giỏ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCart() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: CartService.instance.getCartItems(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return const Center(child: Text('Giỏ hàng đang trống'));
        }

        double total = 0;
        for (final item in items) {
          final price = (item['price'] as num?)?.toDouble() ?? 0;
          final qty = (item['quantity'] as num?)?.toInt() ?? 0;
          total += price * qty;
        }

        return Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final productId = item['productId'] as int;
                  final title = item['title'] as String? ?? '';
                  final thumbnail = item['thumbnail'] as String? ?? '';
                  final price = (item['price'] as num?)?.toDouble() ?? 0;
                  final quantity = (item['quantity'] as num?)?.toInt() ?? 1;

                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 90,
                          height: 90,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Image.network(
                            thumbnail,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.image_not_supported_outlined),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _toVnd(price),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () async {
                                      await CartService.instance
                                          .decreaseQuantity(productId);
                                      _reloadAll();
                                    },
                                    icon:
                                        const Icon(Icons.remove_circle_outline),
                                  ),
                                  Text(
                                    '$quantity',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () async {
                                      await CartService.instance
                                          .increaseQuantity(productId);
                                      _reloadAll();
                                    },
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: () async {
                                      await CartService.instance
                                          .removeFromCart(productId);
                                      _reloadAll();
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.redAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tổng cộng: ${_toVnd(total)}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                  FilledButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đặt hàng thành công')),
                      );
                    },
                    child: const Text('Thanh toán'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
