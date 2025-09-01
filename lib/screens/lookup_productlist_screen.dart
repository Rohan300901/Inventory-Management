import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../model/product.dart';
import '../services/inventory_provider.dart';

class LookupScreen extends StatefulWidget {
  const LookupScreen({Key? key}) : super(key: key);

  @override
  _LookupScreenState createState() => _LookupScreenState();
}

class _LookupScreenState extends State<LookupScreen> {
  String _searchQuery = '';
  final Set<Product> _selectedProducts = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Medicine View'),
        centerTitle: true,
        actions: [
          if (_selectedProducts.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.sell),
              onPressed: _showSellDialog,
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by product or batch...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          Expanded(
            child: Consumer<InventoryProvider>(
              builder: (context, provider, _) {
                final filteredProducts = provider.products.where((p) {
                  return p.productDescription
                      .toLowerCase()
                      .contains(_searchQuery.toLowerCase()) ||
                      p.batchNo
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase());
                }).toList();

                if (filteredProducts.isEmpty) {
                  return const Center(child: Text('No products found'));
                }

                return ListView.builder(
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    final isSelected = _selectedProducts.contains(product);

                    return CheckboxListTile(
                      value: isSelected,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selectedProducts.add(product);
                          } else {
                            _selectedProducts.remove(product);
                          }
                        });
                      },
                      title: Text(product.productDescription),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('HSN: ${product.hsn} | Packing: ${product.packing}'),
                          Text('Batch: ${product.batchNo} | Exp: ${product.expiry}'),
                          Text('MRP: ₹${product.mrp.toStringAsFixed(2)} | Rate: ₹${product.rate.toStringAsFixed(2)}'),
                          Text('Quantity: ${product.quantity}'),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showSellDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final provider = context.read<InventoryProvider>();
        Map<Product, TextEditingController> controllers = {};
        for (var p in _selectedProducts) {
          controllers[p] = TextEditingController();
        }

        return AlertDialog(
          title: const Text('Sell Products'),
          content: SingleChildScrollView(
            child: Column(
              children: _selectedProducts.map((product) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: Row(
                    children: [
                      Expanded(child: Text(product.productDescription)),
                      SizedBox(
                        width: 60,
                        child: TextField(
                          controller: controllers[product],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: 'Qty',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                for (var entry in controllers.entries) {
                  int sellQty = int.tryParse(entry.value.text) ?? 0;
                  int newQty = entry.key.quantity - sellQty;
                  if (newQty < 0) newQty = 0;

                  Product updatedProduct = entry.key.copyWith(quantity: newQty);
                  await provider.updateProductQuantity(updatedProduct);

                }

                setState(() {
                  _selectedProducts.clear();
                });

                Navigator.of(context).pop();
              },
              child: const Text('Sell'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }
}
