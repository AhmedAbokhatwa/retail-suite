import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/bottom_nav.dart';
import '../cart/cart_item.dart';
import '../cart/cart_provider.dart';
import '../purchases/purchases_screen.dart';
import 'product_edit_screen.dart';

// BACKLOG M-030/M-040. No Figma design exists for this screen (the
// shared file only covered Dashboard/Trial/Settings) — built in the
// same visual language established there (green #006948, card style)
// instead. Wired to the real backend: `posapp.get_items` for the
// list/search/category-filter, `Item Group` for the category chips.

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);
const _kLowStockBg = Color(0xFFFFF1C2);
const _kLowStockText = Color(0xFF7A5B00);
const _kOutOfStockBg = Color(0xFFFFEDEA);
const _kOutOfStockText = Color(0xFFBA1A1A);
const _kInStockBg = Color(0xFF85F8C4);
const _kInStockText = Color(0xFF005137);

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchController = TextEditingController();
  String _selectedGroup = 'All';
  List<String> _groups = ['All'];
  List<CartItem> _products = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadGroups();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGroups() async {
    try {
      final groups = await ref.read(productSearchServiceProvider).itemGroups();
      if (mounted) setState(() => _groups = ['All', ...groups]);
    } catch (_) {
      // Category chips are a nice-to-have — a failure here shouldn't
      // block the product list itself.
    }
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref.read(productSearchServiceProvider).list(
            query: _searchController.text,
            itemGroup: _selectedGroup == 'All' ? '' : _selectedGroup,
          );
      if (mounted) setState(() => _products = items);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load products: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openEdit({CartItem? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ProductEditScreen(existing: existing)),
    );
    if (saved == true) _loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        title: const Text('Products', style: TextStyle(color: _kHeading, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.local_shipping_outlined),
            tooltip: 'Purchases & Suppliers',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PurchasesScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search products',
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _loadProducts();
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onSubmitted: (_) => _loadProducts(),
              onChanged: (_) => setState(() {}), // just to refresh the clear icon
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _groups.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final group = _groups[i];
                final selected = group == _selectedGroup;
                return ChoiceChip(
                  label: Text(group),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _selectedGroup = group);
                    _loadProducts();
                  },
                  selectedColor: _kGreen,
                  labelStyle: TextStyle(color: selected ? Colors.white : _kHeading, fontSize: 12),
                  backgroundColor: Colors.white,
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(child: _buildBody()),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEdit(),
        backgroundColor: _kGreen,
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
        ),
      );
    }
    if (_products.isEmpty) {
      return const Center(child: Text('No products found', style: TextStyle(color: _kBody)));
    }
    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.78,
        ),
        itemCount: _products.length,
        itemBuilder: (context, i) => _ProductCard(product: _products[i], onEdit: () => _openEdit(existing: _products[i])),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.product, required this.onEdit});
  final CartItem product;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = product.actualQty ?? 0;
    final (badgeText, badgeBg, badgeText2) = qty <= 0
        ? ('Out of stock', _kOutOfStockBg, _kOutOfStockText)
        : qty < 10
            ? ('Low stock', _kLowStockBg, _kLowStockText)
            : ('In stock', _kInStockBg, _kInStockText);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onEdit,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.4,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              child: Container(
                color: _kCardBg,
                child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                    ? Image.network(
                        product.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, color: _kBody),
                      )
                    : const Icon(Icons.inventory_2_outlined, color: _kBody),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(8)),
                  child: Text(badgeText, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: badgeText2)),
                ),
                const SizedBox(height: 4),
                Text(
                  product.itemName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kHeading),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(product.rate.toStringAsFixed(2), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _kGreen)),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: qty <= 0
                          ? null
                          : () {
                              ref.read(cartControllerProvider.notifier).addItem(product);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Added ${product.itemName} to cart')),
                              );
                            },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: qty <= 0 ? Colors.grey.shade300 : _kGreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.add, size: 14, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }
}
