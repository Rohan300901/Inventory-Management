import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../model/product.dart';
import '../services/inventory_provider.dart';

class AddProductScreen extends StatefulWidget {
  @override
  _AddProductScreenState createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  final _hsnController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _packingController = TextEditingController();
  final _batchController = TextEditingController();
  final _expiryController = TextEditingController();
  final _mrpController = TextEditingController();
  final _rateController = TextEditingController();
  final _igstController = TextEditingController();
  final _quantityController = TextEditingController();

  @override
  void dispose() {
    _hsnController.dispose();
    _descriptionController.dispose();
    _packingController.dispose();
    _batchController.dispose();
    _expiryController.dispose();
    _mrpController.dispose();
    _rateController.dispose();
    _igstController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_hsnController, 'HSN', icon: Icons.code),
              _buildTextField(
                _descriptionController,
                'Product Description',
                requiredField: true,
                icon: Icons.description,
              ),
              _buildTextField(_packingController, 'Packing', icon: Icons.layers),
              _buildTextField(
                _batchController,
                'Batch No',
                requiredField: true,
                icon: Icons.confirmation_number,
              ),
              _buildTextField(_expiryController, 'Expiry', icon: Icons.calendar_today),
              _buildTextField(_mrpController, 'MRP', icon: Icons.currency_rupee),
              _buildTextField(_rateController, 'Rate', icon: Icons.attach_money),
              _buildTextField(_igstController, 'IGST', icon: Icons.percent),
              _buildTextField(_quantityController, 'Quantity', icon: Icons.production_quantity_limits),

              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: Icon(Icons.add),
                  label: Text('Add Product', style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      _showConfirmDialog(provider);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showConfirmDialog(InventoryProvider provider) {
    final description = _descriptionController.text.trim();
    final batch = _batchController.text.trim();
    final qty = int.tryParse(_quantityController.text) ?? 0;
    final mrp = double.tryParse(_mrpController.text) ?? 0;
    final rate = double.tryParse(_rateController.text) ?? 0;
    final igst = double.tryParse(_igstController.text) ?? 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Product'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildConfirmRow('Description', description),
            _buildConfirmRow('Batch', batch),
            _buildConfirmRow('Quantity', qty.toString()),
            _buildConfirmRow('MRP', '₹$mrp'),
            _buildConfirmRow('Rate', '₹$rate'),
            _buildConfirmRow('IGST', '$igst%'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _addOrUpdateProduct(provider);
            },
            child: Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text('$label:', style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _addOrUpdateProduct(InventoryProvider provider) async {
    final description = _descriptionController.text.trim();
    final batch = _batchController.text.trim();

    final existing = provider.products.firstWhere(
          (p) =>
      p.productDescription.toLowerCase() == description.toLowerCase() &&
          p.batchNo.toLowerCase() == batch.toLowerCase(),
      orElse: () => Product(
        id: null,
        hsn: '',
        productDescription: '',
        packing: '',
        quantity: 0,
        batchNo: '',
        expiry: '',
        mrp: 0,
        rate: 0,
        igst: 0,
        amount: 0,
        createdAt: DateTime.now(),
      ),
    );

    int qty = int.tryParse(_quantityController.text) ?? 0;
    double mrp = double.tryParse(_mrpController.text) ?? 0;
    double rate = double.tryParse(_rateController.text) ?? 0;
    double igst = double.tryParse(_igstController.text) ?? 0;

    if (existing.id != null) {
      final updated = existing.copyWith(
        quantity: existing.quantity + qty,
        hsn: _hsnController.text.trim(),
        packing: _packingController.text.trim(),
        expiry: _expiryController.text.trim(),
        mrp: mrp,
        rate: rate,
        igst: igst,
        amount: (qty * rate),
      );
      await provider.addOrUpdateProduct(updated);
    } else {
      final newProduct = Product(
        hsn: _hsnController.text.trim(),
        productDescription: description,
        packing: _packingController.text.trim(),
        quantity: qty,
        batchNo: batch,
        expiry: _expiryController.text.trim(),
        mrp: mrp,
        rate: rate,
        igst: igst,
        amount: qty * rate,
        createdAt: DateTime.now(),
      );
      await provider.addOrUpdateProduct(newProduct);
    }

    _hsnController.clear();
    _descriptionController.clear();
    _packingController.clear();
    _batchController.clear();
    _expiryController.clear();
    _mrpController.clear();
    _rateController.clear();
    _igstController.clear();
    _quantityController.clear();
  }

  Widget _buildTextField(
      TextEditingController controller,
      String label, {
        bool requiredField = false,
        IconData? icon,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          label: RichText(
            text: TextSpan(
              text: label,
              style: TextStyle(color: Colors.grey[800], fontSize: 16),
              children: requiredField
                  ? [TextSpan(text: ' *', style: TextStyle(color: Colors.red))]
                  : [],
            ),
          ),
          prefixIcon: icon != null ? Icon(icon) : null,
          filled: true,
          fillColor: Colors.grey[100],
          contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.blueAccent, width: 2),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: requiredField
            ? (value) => value == null || value.isEmpty ? '$label is required' : null
            : null,
      ),
    );
  }
}
