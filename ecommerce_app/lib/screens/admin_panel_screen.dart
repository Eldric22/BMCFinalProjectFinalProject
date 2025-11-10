
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ecommerce_app/screens/admin_chat_list_screen.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  int _selectedTab = 0;

  // Form controllers for Add Product
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _basePriceController = TextEditingController();
  final List<Map<String, dynamic>> _variants = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      appBar: AppBar(
        title: const Text("Admin Panel"),
        centerTitle: true,
        backgroundColor: const Color(0xFFFC6C85),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
            tooltip: 'Chat with Users',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminChatListScreen()),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _buildOrdersTab(),
          _buildAddProductTab(),
          _buildProductsTab(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        backgroundColor: const Color(0xFFFC6C85),
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        onTap: (index) => setState(() => _selectedTab = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.receipt), label: 'Orders'),
          BottomNavigationBarItem(icon: Icon(Icons.add_box), label: 'Add Product'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_bag), label: 'Products'),
        ],
      ),
    );
  }

  // ==========================================================
  // ORDERS TAB
  // ==========================================================
  Widget _buildOrdersTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No orders found.'));
        }

        final orders = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            final data = order.data() as Map<String, dynamic>;
            final items = List<Map<String, dynamic>>.from(data['items']);
            final date = data['createdAt'] != null
                ? DateFormat('MMM dd, yyyy hh:mm a')
                .format((data['createdAt'] as Timestamp).toDate())
                : 'Unknown Date';

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: ExpansionTile(
                leading:
                const Icon(Icons.shopping_cart, color: Colors.pinkAccent),
                title: Text(
                  "Order ID: ${order.id}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  "Status: ${data['status'] ?? 'Pending'}\nTotal: ₱${(data['totalPrice'] ?? 0).toStringAsFixed(2)}",
                ),
                children: [
                  Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(" Date: $date"),
                        const SizedBox(height: 8),
                        const Text("🛍 Items:",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        ...items.map((item) => Text(
                            "- ${item['name']} (${item['size'] ?? 'Default'}) × ${item['quantity']}")),
                        const Divider(height: 20, thickness: 1),
                        Text(
                            "Subtotal: ₱${(data['subtotal'] ?? 0).toStringAsFixed(2)}"),
                        Text(
                            "VAT (12%): ₱${(data['vat'] ?? 0).toStringAsFixed(2)}"),
                        Text(
                          "Total: ₱${(data['totalPrice'] ?? 0).toStringAsFixed(2)}",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple),
                        ),
                        const SizedBox(height: 12),
                        _buildStatusDropdown(
                            order.id, data['status'], data['userId']),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================================
  // ADD PRODUCT TAB
  // ==========================================================
  Widget _buildAddProductTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text("Add New Product",
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple)),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Product Name"),
              validator: (value) =>
              value!.isEmpty ? "Please enter product name" : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: "Description"),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _imageUrlController,
              decoration: const InputDecoration(labelText: "Image URL"),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _basePriceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: "Base Price (for smallest size)"),
            ),
            const SizedBox(height: 16),
            const Text("Size / Variant Options",
                style: TextStyle(
                    color: Colors.pinkAccent, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._variants.map((v) => ListTile(
              title: Text("${v['name']} - ₱${v['price']}"),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => setState(() => _variants.remove(v)),
              ),
            )),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                icon: const Icon(Icons.add_circle, color: Colors.pinkAccent),
                onPressed: _showAddVariantDialog,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _addProduct,
              icon: const Icon(Icons.add),
              label: const Text("Add Product"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  //PRODUCTS TAB (With Delete)
  // ==========================================================
  Widget _buildProductsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('products')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No products found.'));
        }

        final products = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final doc = products[index];
            final data = doc.data() as Map<String, dynamic>;
            final name = data['name'] ?? 'No name';
            final price =
            (data['price'] is num) ? (data['price'] as num).toDouble() : 0.0;
            final imageUrl = data['imageUrl'] ?? '';

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              elevation: 3,
              child: ListTile(
                leading: Image.network(
                  imageUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.image_not_supported),
                ),
                title: Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                subtitle: Text("₱${price.toStringAsFixed(2)}"),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () => _confirmDeleteProduct(doc.id, name),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================================
  // DELETE PRODUCT
  // ==========================================================
  void _confirmDeleteProduct(String productId, String productName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Product"),
        content: Text("Are you sure you want to delete \"$productName\"?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
            onPressed: () async {
              Navigator.pop(context);
              await FirebaseFirestore.instance
                  .collection('products')
                  .doc(productId)
                  .delete();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content:
                    Text("\"$productName\" deleted successfully!")),
              );
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // STATUS DROPDOWN
  // ==========================================================
  Widget _buildStatusDropdown(
      String orderId, String? currentStatus, String? userId) {
    final statuses = ['Pending', 'Processing', 'Shipped', 'Delivered', 'Completed'];
    final validCurrent =
    statuses.contains(currentStatus) ? currentStatus : 'Pending';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text("Change Status:"),
        DropdownButton<String>(
          value: validCurrent,
          items: statuses
              .map((status) => DropdownMenuItem(
            value: status,
            child: Text(status),
          ))
              .toList(),
          onChanged: (newStatus) async {
            if (newStatus == null || userId == null) return;

            await FirebaseFirestore.instance
                .collection('orders')
                .doc(orderId)
                .update({'status': newStatus});

            await FirebaseFirestore.instance.collection('notifications').add({
              'userId': userId,
              'orderId': orderId,
              'title': 'Order Status Updated',
              'body': 'Your order is now "$newStatus".',
              'createdAt': FieldValue.serverTimestamp(),
              'isRead': false,
            });

            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Order status updated to "$newStatus"')),
            );
          },
        ),
      ],
    );
  }

  // ==========================================================
  // VARIANT DIALOG
  // ==========================================================
  void _showAddVariantDialog() {
    final nameController = TextEditingController();
    final priceController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Variant"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Variant Name")),
            TextField(
                controller: priceController,
                decoration: const InputDecoration(labelText: "Price"),
                keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              final price = double.tryParse(priceController.text.trim()) ?? 0.0;
              if (name.isNotEmpty && price > 0) {
                setState(() {
                  _variants.add({'name': name, 'price': price});
                });
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent),
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  //  ADD PRODUCT
  // ==========================================================
  Future<void> _addProduct() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await FirebaseFirestore.instance.collection('products').add({
        'name': _nameController.text.trim(),
        'description': _descController.text.trim(),
        'imageUrl': _imageUrlController.text.trim(),
        'price': double.tryParse(_basePriceController.text.trim()) ?? 0.0,
        'variants': _variants,
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _nameController.clear();
        _descController.clear();
        _imageUrlController.clear();
        _basePriceController.clear();
        _variants.clear();
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Product added successfully!")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error adding product: $e")));
    }
  }
}
