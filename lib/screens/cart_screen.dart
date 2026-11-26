import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../services/api_service.dart';
import 'order_tracking_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _nameController = TextEditingController(text: 'Maria Fernandez');
  final _phoneController = TextEditingController(text: '+51962888111');
  final _addressController = TextEditingController(text: 'Jr. General Prado 450, Huánuco');
  String _paymentMethod = 'yape';
  bool _isProcessing = false;

  void _submitOrder() async {
    final cart = Provider.of<CartProvider>(context, listen: false);
    if (cart.items.isEmpty) return;

    setState(() => _isProcessing = true);

    try {
      final itemsPayload = cart.cartItemList.map((i) => {
        'product_id': i.product.id,
        'quantity': i.quantity,
      }).toList();

      final newOrder = await ApiService.createOrder(
        customerName: _nameController.text.trim(),
        customerPhone: _phoneController.text.trim(),
        deliveryAddress: _addressController.text.trim(),
        latitude: -9.9325,
        longitude: -76.2410,
        paymentMethod: _paymentMethod,
        items: itemsPayload,
      );

      cart.clearCart();
      setState(() => _isProcessing = false);

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: context.palette.surface,
          title: Text('¡Pedido Confirmado!', style: TextStyle(color: context.palette.text)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_outline, color: context.palette.success, size: 64),
              const SizedBox(height: 12),
              Text(
                'Tu orden #${newOrder.orderNumber} ha sido enviada al centro de despacho automotriz de Grupo Rino.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.palette.textMuted),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderTrackingScreen(orderId: newOrder.id),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
              child: Text('Rastrear Pedido en Mapa', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al enviar pedido: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: const Text('Mi Carrito & Checkout'),
      ),
      body: cart.items.isEmpty
          ? Center(
              child: Text(
                'Tu carrito está vacío',
                style: TextStyle(color: context.palette.textMuted, fontSize: 16),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Cart Item List
                      Text(
                        'Resumen del Pedido',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.palette.text),
                      ),
                      const SizedBox(height: 8),
                      ...cart.cartItemList.map((item) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.palette.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.product.name,
                                      style: TextStyle(color: context.palette.text, fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      '${item.quantity}x  S/ ${item.product.price.toStringAsFixed(2)}',
                                      style: TextStyle(color: context.palette.textMuted, fontSize: 12),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Text(
                                      'S/ ${item.subtotal.toStringAsFixed(2)}',
                                      style: TextStyle(color: context.palette.success, fontWeight: FontWeight.bold),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                      onPressed: () => cart.deleteItem(item.product.id),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )),

                      Divider(color: context.palette.textMuted, height: 32),

                      // Delivery Info Form
                      Text(
                        'Datos de Entrega en Huánuco',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.palette.text),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nameController,
                        style: TextStyle(color: context.palette.text),
                        decoration: InputDecoration(
                          labelText: 'Nombre Completo',
                          labelStyle: TextStyle(color: context.palette.textMuted),
                          filled: true,
                          fillColor: context.palette.surface,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _phoneController,
                        style: TextStyle(color: context.palette.text),
                        decoration: InputDecoration(
                          labelText: 'Teléfono de contacto',
                          labelStyle: TextStyle(color: context.palette.textMuted),
                          filled: true,
                          fillColor: context.palette.surface,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _addressController,
                        style: TextStyle(color: context.palette.text),
                        decoration: InputDecoration(
                          labelText: 'Dirección de Entrega',
                          labelStyle: TextStyle(color: context.palette.textMuted),
                          filled: true,
                          fillColor: context.palette.surface,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Payment Method Selector
                      Text(
                        'Método de Pago Digital',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.palette.text),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Yape'),
                            selected: _paymentMethod == 'yape',
                            selectedColor: Colors.purpleAccent,
                            onSelected: (_) => setState(() => _paymentMethod = 'yape'),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Tarjeta'),
                            selected: _paymentMethod == 'card',
                            selectedColor: Colors.blueAccent,
                            onSelected: (_) => setState(() => _paymentMethod = 'card'),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Efectivo'),
                            selected: _paymentMethod == 'cash',
                            selectedColor: Colors.greenAccent,
                            onSelected: (_) => setState(() => _paymentMethod = 'cash'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Bottom Totals Bar
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: context.palette.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Subtotal:', style: TextStyle(color: context.palette.textMuted)),
                          Text('S/ ${cart.subtotal.toStringAsFixed(2)}', style: TextStyle(color: context.palette.text)),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Costo Delivery:', style: TextStyle(color: context.palette.textMuted)),
                          Text('S/ ${cart.deliveryFee.toStringAsFixed(2)}', style: TextStyle(color: context.palette.text)),
                        ],
                      ),
                      Divider(color: context.palette.textMuted),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('TOTAL:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: context.palette.text)),
                          Text('S/ ${cart.total.toStringAsFixed(2)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: context.palette.success)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isProcessing ? null : _submitOrder,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                          child: _isProcessing
                              ? const CircularProgressIndicator(color: Colors.white)
                              : Text('Confirmar & Pagar Pedido', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
