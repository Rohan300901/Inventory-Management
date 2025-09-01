import 'package:flutter/material.dart';
import '../model/product.dart';

class ProductTile extends StatelessWidget {
  final Product product;
  final bool isSelected;
  final Function(bool?)? onSelected;
  final bool isCheckbox; // <-- new parameter

  const ProductTile({
    Key? key,
    required this.product,
    this.isSelected = false,
    this.onSelected,
    this.isCheckbox = true, // default true for backward compatibility
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: isCheckbox
          ? Checkbox(
        value: isSelected,
        onChanged: onSelected,
      )
          : null, // no checkbox if isCheckbox is false
      title: Text(
        product.productDescription,
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('HSN: ${product.hsn} | Packing: ${product.packing}'),
          Text('Batch: ${product.batchNo} | Exp: ${product.expiry}'),
          Text('MRP: ₹${product.mrp.toStringAsFixed(2)} | Rate: ₹${product.rate.toStringAsFixed(2)}'),
        ],
      ),
      trailing: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: product.quantity > 0 ? Colors.green : Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          product.quantity.toString(),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      onTap: () {
        _showProductDetails(context, product);
      },
    );
  }

  void _showProductDetails(BuildContext context, Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Product Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Product', product.productDescription),
              _buildDetailRow('HSN', product.hsn),
              _buildDetailRow('Packing', product.packing),
              _buildDetailRow('Quantity', product.quantity.toString()),
              _buildDetailRow('Batch No', product.batchNo),
              _buildDetailRow('Expiry', product.expiry),
              _buildDetailRow('MRP', '₹${product.mrp.toStringAsFixed(2)}'),
              _buildDetailRow('Rate', '₹${product.rate.toStringAsFixed(2)}'),
              _buildDetailRow('IGST', '${product.igst}%'),
              _buildDetailRow('Amount', '₹${product.amount.toStringAsFixed(2)}'),
              _buildDetailRow('Added On', product.createdAt.toString().split('.')[0]),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
