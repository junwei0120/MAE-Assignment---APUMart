import 'package:apumart/services/database/cart_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.items});

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> items;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  String _shippingMethod = 'Standard Delivery';
  double _shippingFee = 5;
  String _paymentMethod = 'Online banking / FPX';
  bool _loadingAddress = true;
  bool _placingOrder = false;
  String? _addressError;

  static const _shippingOptions = [
    ('Standard Delivery', 'Usually arrives in 3–5 days', 5.0),
    ('Express Delivery', 'Usually arrives in 1–2 days', 12.0),
  ];

  static const _paymentOptions = [
    'Online banking / FPX',
    'Credit / Debit Card',
    'E-wallet (Touch’n Go)',
  ];

  double get _subtotal => widget.items.fold<double>(0, (total, item) {
    final data = item.data();
    final price = data['price'];
    final quantity = data['quantity'];
    return total +
        (price is num ? price.toDouble() : 0) *
            (quantity is num ? quantity.toInt() : 1);
  });

  @override
  void initState() {
    super.initState();
    _loadAddress();
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadAddress() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _loadingAddress = false;
        _addressError = 'Sign in to check out.';
      });
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!mounted) return;
      _addressController.text = snapshot.data()?['address']?.toString() ?? '';
    } catch (error) {
      if (!mounted) return;
      setState(() => _addressError = 'Could not load saved address: $error');
    } finally {
      if (mounted) setState(() => _loadingAddress = false);
    }
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate() || _placingOrder) return;
    setState(() => _placingOrder = true);
    try {
      final orderId = await CartService.placeOrder(
        items: widget.items,
        address: _addressController.text,
        shippingMethod: _shippingMethod,
        shippingFee: _shippingFee,
        paymentMethod: _paymentMethod,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle_outline, size: 40),
          title: const Text('Order placed'),
          content: Text(
            'Order $orderId has been saved. Payment is not processed in this '
            'app yet; your selected method is $_paymentMethod.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Could not place order: $error')),
        );
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Text('Address', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _addressController,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: _loadingAddress
                      ? 'Loading saved address…'
                      : 'Enter your delivery address',
                  errorText: _addressError,
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a delivery address'
                    : null,
              ),
              const SizedBox(height: 22),
              Text('Order products', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final item in widget.items) _buildOrderItem(item),
              const SizedBox(height: 18),
              Text('Shipping option', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: _shippingMethod,
                onChanged: (value) {
                  if (value == null) return;
                  final option = _shippingOptions.firstWhere(
                    (option) => option.$1 == value,
                  );
                  setState(() {
                    _shippingMethod = value;
                    _shippingFee = option.$3;
                  });
                },
                child: Column(
                  children: [
                    for (final option in _shippingOptions)
                      Card(
                        child: RadioListTile<String>(
                          value: option.$1,
                          title: Text(option.$1),
                          subtitle: Text(option.$2),
                          secondary: Text('RM ${option.$3.toStringAsFixed(2)}'),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text('Payment method', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: _paymentMethod,
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _paymentMethod = value);
                  }
                },
                child: Column(
                  children: [
                    for (final payment in _paymentOptions)
                      Card(
                        child: RadioListTile<String>(
                          value: payment,
                          title: Text(payment),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _priceRow('Subtotal', _subtotal),
              const SizedBox(height: 6),
              _priceRow('Shipping', _shippingFee),
              const Divider(height: 24),
              _priceRow(
                'Total payment',
                _subtotal + _shippingFee,
                isTotal: true,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _placingOrder || _loadingAddress
                    ? null
                    : _placeOrder,
                icon: _placingOrder
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.arrow_upward_rounded),
                label: Text(_placingOrder ? 'Placing order…' : 'Place order'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This records your order and payment preference. No payment is '
                'processed here.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderItem(QueryDocumentSnapshot<Map<String, dynamic>> item) {
    final data = item.data();
    final imageUrl = data['imageUrl']?.toString() ?? '';
    final price = data['price'] is num
        ? (data['price'] as num).toDouble()
        : 0.0;
    final quantity = data['quantity'] is num
        ? (data['quantity'] as num).toInt()
        : 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF1E8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: imageUrl.isEmpty
                  ? const Icon(Icons.shopping_bag_outlined)
                  : CachedNetworkImage(
                    memCacheHeight: 450,
                    memCacheWidth: 450,
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['title']?.toString() ?? 'Product',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    data['variant']?.toString() ?? 'Standard',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text('RM ${price.toStringAsFixed(2)}'),
                ],
              ),
            ),
            Text('×$quantity'),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(String label, double amount, {bool isTotal = false}) {
    final style = TextStyle(
      fontWeight: isTotal ? FontWeight.w700 : FontWeight.w400,
      fontSize: isTotal ? 18 : 15,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text('RM ${amount.toStringAsFixed(2)}', style: style),
      ],
    );
  }
}
