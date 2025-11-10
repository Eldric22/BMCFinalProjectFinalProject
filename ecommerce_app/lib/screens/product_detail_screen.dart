
import 'package:flutter/material.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_app/screens/home_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> productData;
  final String productId;

  const ProductDetailScreen({
    super.key,
    required this.productData,
    required this.productId,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  String? _selectedVariantName;
  double? _selectedVariantPrice;

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context, listen: false);

    final String name = widget.productData['name'] ?? 'No name';
    final String description = widget.productData['description'] ?? '';
    final String imageUrl = widget.productData['imageUrl'] ?? '';

    // Handle variants safely
    final List<dynamic>? variants =
    widget.productData['variants'] != null ? List.from(widget.productData['variants']) : null;

    // Determine displayed price safely
    double displayedPrice;
    if (variants != null && variants.isNotEmpty) {
      final prices =
      variants.map((v) => (v['price'] as num).toDouble()).toList()..sort();
      displayedPrice = _selectedVariantPrice ?? prices.first;
    } else {
      displayedPrice = (widget.productData['price'] is num)
          ? (widget.productData['price'] as num).toDouble()
          : 0.0;
    }

    //VAT & Total
    final double subtotal = displayedPrice * _quantity;
    final double vatAmount = subtotal * 0.12;
    final double totalWithVat = subtotal + vatAmount;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      appBar: AppBar(
        title: Text(name, style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFFFC6C85),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 🖼 Product Image
            Image.network(
              imageUrl,
              height: 300,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
              const Icon(Icons.broken_image, size: 100),
            ),
            const SizedBox(height: 16),

            // 🏷 Product Name
            Center(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.pinkAccent,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Price Range
            Center(
              child: Text(
                variants != null && variants.isNotEmpty
                    ? '₱${variants.map((v) => (v['price'] as num).toDouble()).reduce((a, b) => a < b ? a : b).toStringAsFixed(2)} - ₱${variants.map((v) => (v['price'] as num).toDouble()).reduce((a, b) => a > b ? a : b).toStringAsFixed(2)}'
                    : '₱${displayedPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.deepPurple,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Variant Picker
            if (variants != null && variants.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: "Select Size / Variant",
                  border: OutlineInputBorder(),
                ),
                initialValue: _selectedVariantName,
                items: variants.map((variant) {
                  final name = variant['name'];
                  final price = (variant['price'] as num).toDouble();
                  return DropdownMenuItem<String>(
                    value: name,
                    child: Text("$name — ₱${price.toStringAsFixed(2)}"),
                  );
                }).toList(),
                onChanged: (newValue) {
                  final selected = variants.firstWhere(
                        (v) => v['name'] == newValue,
                    orElse: () => {'price': displayedPrice},
                  );
                  setState(() {
                    _selectedVariantName = newValue;
                    _selectedVariantPrice =
                        (selected['price'] as num).toDouble();
                  });
                },
              ),
              const SizedBox(height: 16),
            ],

            const Divider(thickness: 1),
            const SizedBox(height: 16),

            // Description
            Text(
              "About this item",
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 20),

            // 🔢 Quantity Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed:
                  _quantity > 1 ? () => setState(() => _quantity--) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$_quantity',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => setState(() => _quantity++),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // VAT + Total
            Container(
              padding:
              const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.pink[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Subtotal: ₱${subtotal.toStringAsFixed(2)}",
                      style: const TextStyle(fontSize: 16)),
                  Text("VAT (12%): ₱${vatAmount.toStringAsFixed(2)}",
                      style: const TextStyle(fontSize: 16)),
                  const Divider(),
                  Text(
                    "Total: ₱${totalWithVat.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.pink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 🛒 Add to Cart Button
            ElevatedButton.icon(
              onPressed: () async {
                if (variants != null &&
                    variants.isNotEmpty &&
                    _selectedVariantName == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please select a variant first.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }

                final double finalPrice =
                    _selectedVariantPrice ?? displayedPrice;
                final String? finalVariant =
                    _selectedVariantName ??
                        (variants != null && variants.isNotEmpty
                            ? variants.first['name']
                            : null);

                cart.addItem(widget.productId, name, finalPrice, _quantity,
                    finalVariant);

                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Product added to cart successfully!'),
                    duration: Duration(seconds: 1),
                  ),
                );

                //Redirect to HomeScreen
                await Future.delayed(const Duration(milliseconds: 700));
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                      (route) => false,
                );
              },
              icon: const Icon(Icons.shopping_cart_outlined),
              label: const Text('Add to Cart'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFC6C85),
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}