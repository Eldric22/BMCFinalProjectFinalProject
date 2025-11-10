
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Model: Cart Item
class CartItem {
  final String id;
  final String name;
  final double price;
  int quantity;
  final String? size;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.size,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'quantity': quantity,
    'size': size,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    id: json['id'],
    name: json['name'],
    price: (json['price'] as num).toDouble(),
    quantity: json['quantity'] ?? 1,
    size: json['size'],
  );
}

// Provider
class CartProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<CartItem> _items = [];
  String? _userId;
  StreamSubscription? _authSubscription;

  List<CartItem> get items => _items;

  // --- Computed Getters ---
  int get itemCount => _items.fold(0, (acc, item) => acc + item.quantity);
  double get subtotal =>
      _items.fold(0.0, (acc, item) => acc + (item.price * item.quantity));
  double get vat => subtotal * 0.12;
  double get totalPriceWithVat => subtotal + vat;

  CartProvider() {
    if (kDebugMode) debugPrint('CartProvider initialized');
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        _userId = null;
        _items = [];
        notifyListeners();
      } else {
        _userId = user.uid;
        _fetchCart();
      }
    });
  }

  // --- Fetch user's saved cart from Firestore ---
  Future<void> _fetchCart() async {
    if (_userId == null) return;
    try {
      final doc = await _firestore.collection('userCarts').doc(_userId).get();
      if (doc.exists && doc.data()?['cartItems'] != null) {
        final List<dynamic> cartData = doc['cartItems'];
        _items = cartData
            .map((item) => CartItem.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } else {
        _items = [];
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error fetching cart: $e');
      _items = [];
    }
    notifyListeners();
  }

  // --- Save cart to Firestore ---
  Future<void> _saveCart() async {
    if (_userId == null) return;
    try {
      await _firestore.collection('userCarts').doc(_userId).set({
        'cartItems': _items.map((item) => item.toJson()).toList(),
      });
    } catch (e) {
      if (kDebugMode) debugPrint('Error saving cart: $e');
    }
  }

  // --- Add item to cart ---
  void addItem(String id, String name, double price, int quantity,
      [String? size]) {
    final index = _items.indexWhere(
            (item) => item.id == id && (item.size ?? '') == (size ?? ''));
    if (index != -1) {
      _items[index].quantity += quantity;
    } else {
      _items.add(CartItem(
        id: id,
        name: name,
        price: price,
        quantity: quantity,
        size: size,
      ));
    }
    _saveCart();
    notifyListeners();
  }

  // --- Remove item from cart ---
  void removeItem(String id, [String? size]) {
    _items.removeWhere(
            (item) => item.id == id && (item.size ?? '') == (size ?? ''));
    _saveCart();
    notifyListeners();
  }

  // --- Update quantity (Fix for instant UI refresh) ---
  void updateQuantity(String id, int newQuantity, [String? size]) {
    final index = _items.indexWhere(
            (item) => item.id == id && (item.size ?? '') == (size ?? ''));
    if (index != -1) {
      if (newQuantity <= 0) {
        _items.removeAt(index);
      } else {
        _items[index].quantity = newQuantity;
      }
      notifyListeners();
      _saveCart();
    }
  }

  // --- Place Order (includes VAT + Notifications) ---
  Future<void> placeOrder() async {
    if (_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user not logged in.');
    }

    try {
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      // Create order document
      final orderRef = await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'subtotal': subtotal,
        'vat': vat,
        'totalPrice': totalPriceWithVat,
        'itemCount': itemCount,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Add user notification
      await _firestore.collection('notifications').add({
        'userId': _userId,
        'orderId': orderRef.id,
        'title': 'Order Placed Successfully',
        'body': 'Your order has been received and is being processed.',
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      // 3Notify admin
      await _firestore.collection('notifications').add({
        'userId': 'admin',
        'orderId': orderRef.id,
        'title': 'New Order Received',
        'body': 'A customer placed a new order.',
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      // Clear cart after placing order
      await clearCart();

      if (kDebugMode) debugPrint('Order placed successfully.');
    } catch (e) {
      if (kDebugMode) debugPrint('Error placing order: $e');
      rethrow;
    }
  }

  // --- Clear cart ---
  Future<void> clearCart() async {
    _items = [];
    if (_userId != null) {
      try {
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
        });
      } catch (e) {
        if (kDebugMode) debugPrint('⚠️ Error clearing cart: $e');
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
