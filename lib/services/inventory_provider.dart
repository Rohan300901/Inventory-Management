// services/inventory_provider.dart
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:hive/hive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../dao/db_helper.dart';
import '../model/product.dart';
import 'app_notifications.dart';

class InventoryProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<AppNotification> _notifications = [];
  late Box<AppNotification> _box;
  List<Product> _products = [];
  bool _isLoading = false;
  String _message = '';

  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  String get message => _message;






  List<Product> get lowStockProducts =>
      _products.where((p) => p.quantity > 0 && p.quantity < 5).toList();

  List<Product> get soldOutProducts =>
      _products.where((p) => p.quantity == 0).toList();

  InventoryProvider() {
    _box = Hive.box<AppNotification>('notifications');
  }
  List<AppNotification> get notifications => _box.values.toList();

  int get unseenCount => _box.values.where((n) => !n.seen).length;

  void addNotification(String message) {
    _box.add(AppNotification(message: message));
    print("adding notifications : $message");
    notifyListeners();
  }

  void markAllAsSeen() {
    for (var n in _box.values) {
      if (!n.seen) {
        n.seen = true;
        n.save();
      }
    }
    notifyListeners();
  }

  Future<void> markAllSeen() async {
    for (var note in _notifications) {
      if (!note.seen) {
        note.seen = true;
        await note.save();
      }
    }
    _notifications = _box!.values.toList();
    notifyListeners();
  }


  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();

    try {
      _products = await _dbHelper.getAllProducts();
      _message = 'Products loaded successfully';
    } catch (e) {
      _message = 'Error loading products: $e';
    }

    _isLoading = false;
    notifyListeners();
  }
  Future<void> deleteAllProducts() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Delete all products from the database
      await _dbHelper.deleteAllProducts();

      // Clear the local list
      _products.clear();

      _message = "All products deleted successfully";
    } catch (e) {
      _message = "Error deleting products: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> processPdfInvoice(String filePath, bool isBuy) async {
    _isLoading = true;
    _message = 'Processing PDF...';
    notifyListeners();

    try {
      // Load the PDF document
      final File file = File(filePath);
      final List<int> bytes = await file.readAsBytes();
      final PdfDocument document = PdfDocument(inputBytes: bytes);

      // Extract text from all pages
      String fullText = '';
      final PdfTextExtractor extractor = PdfTextExtractor(document);
      print("now the entered text is : $extractor");

      for (int i = 0; i < document.pages.count; i++) {
        final String pageText = extractor.extractText(startPageIndex: i, endPageIndex: i);
        fullText += pageText + '\n';
        print("Page Text : $pageText");
      }

      // Dispose the document
      document.dispose();

      List<Product> extractedProducts = _parseInvoiceText(fullText);

      for (Product product in extractedProducts) {
        await _processProduct(product, isBuy);
      }

      await loadProducts();
      _message = 'PDF processed successfully! ${extractedProducts.length} products processed.';
    } catch (e) {
      _message = 'Error processing PDF: $e';
    }

    _isLoading = false;
    notifyListeners();
  }
  Future<void> updateProductQuantity(Product product) async {
    await _dbHelper.updateProduct(product);
    await loadProducts();
    if (product.quantity == 0) {
      addNotification("${product.productDescription} is SOLD OUT!");
    } else if (product.quantity > 0 && product.quantity < 5) {
      addNotification("${product.productDescription} is running LOW (Qty: ${product.quantity})");
    }
  }


  Future<void> _processProduct(Product product, bool isBuy) async {
    // Check if a product with the same description AND batch already exists
    final existingList = await _dbHelper.getProductsByDescriptionAndBatch(
      product.productDescription,
      product.batchNo,
    );

    if (existingList.isNotEmpty) {
      // Update the existing batch
      Product existing = existingList.first;

      int newQuantity = isBuy
          ? existing.quantity + product.quantity
          : existing.quantity - product.quantity;

      if (newQuantity < 0) newQuantity = 0;

      Product updatedProduct = existing.copyWith(
        quantity: newQuantity,
        rate: product.rate,
        mrp: product.mrp,
        expiry: product.expiry,
      );

      await _dbHelper.updateProduct(updatedProduct);

      if (newQuantity == 0) {
        addNotification("${updatedProduct.productDescription} is SOLD OUT!");
      } else if (newQuantity > 0 && newQuantity < 5) {
        addNotification("${updatedProduct.productDescription} is running LOW (Qty: $newQuantity)");
      }
    } else {
      // Insert new batch as a separate row
      int quantity = isBuy ? product.quantity : 0;
      Product newProduct = product.copyWith(quantity: quantity);
      await _dbHelper.insertProduct(newProduct);
      if (quantity == 0) {
        addNotification("${newProduct.productDescription} is SOLD OUT!");
      } else if (quantity < 5) {
        addNotification("${newProduct.productDescription} is running LOW (Qty: $quantity)");
      }
    }
  }

  List<Product> _parseInvoiceText(String text) {
    List<Product> products = [];
    List<String> lines = text.split('\n').map((l) => l.trim()).toList();

    for (int i = 0; i < lines.length; i++) {
      if (RegExp(r'^\d+\.$').hasMatch(lines[i])) {
        try {
          String hsn = (i + 1 < lines.length) ? lines[i + 1] : "";
          String description = (i + 2 < lines.length) ? lines[i + 2] : "";
          String packing = (i + 3 < lines.length) ? lines[i + 3] : "";

          // Combine next 2-3 lines to find numeric fields
          String combined = "";
          for (int j = i + 4; j < lines.length && j <= i + 6; j++) {
            combined += lines[j] + " ";
          }

          // Extract numbers using regex
          RegExp numberRegex = RegExp(r'(\d+(\.\d+)?)');
          Iterable<Match> matches = numberRegex.allMatches(combined);
          List<String> numbers = matches.map((m) => m.group(0) ?? "0").toList();

          // Assign numbers safely
          int quantity = numbers.isNotEmpty ? int.tryParse(numbers[0]) ?? 0 : 0;
          double mrp = numbers.length > 1 ? double.tryParse(numbers[1]) ?? 0.0 : 0.0;
          double rate = numbers.length > 2 ? double.tryParse(numbers[2]) ?? 0.0 : 0.0;
          double igst = numbers.length > 3 ? double.tryParse(numbers[3]) ?? 0.0 : 0.0;
          double amount = numbers.length > 4 ? double.tryParse(numbers[4]) ?? 0.0 : 0.0;

          // Extract batch and expiry using simple regex
          RegExp batchRegex = RegExp(r'\b[A-Z0-9]{3,}\b');
          RegExp expiryRegex = RegExp(r'\b\d{2}/\d{2}\b'); // MM/YY
          String batch = batchRegex.firstMatch(combined)?.group(0) ?? "";
          String expiry = expiryRegex.firstMatch(combined)?.group(0) ?? "";

          products.add(Product(
            hsn: hsn,
            productDescription: description,
            packing: packing,
            quantity: quantity,
            batchNo: batch,
            expiry: expiry,
            mrp: mrp,
            rate: rate,
            igst: igst,
            amount: amount,
            createdAt: DateTime.now(),
          ));
        } catch (e) {
          print("Skipping product at line $i due to error: $e");
        }
      }
    }

    return products;
  }





  Product? _parseProductLine(String line) {
    try {
      // Split by whitespace and filter empty strings
      List<String> parts = line.split(RegExp(r'\s+'))
          .where((part) => part.isNotEmpty)
          .toList();

      if (parts.length < 10) return null;

      // Parse the line based on invoice format
      // Format: S.N HSN Product Description Packing Quantity Free Batch No. Mfr. Exp. M.R.P Rate Dis IGST Value Amount

      String hsn = parts[1]; // HSN code

      // Find product description (usually spans multiple parts until packing)
      String productDescription = '';
      int packingIndex = -1;

      // Look for packing format (like "10*15", "20*10", etc.)
      for (int i = 2; i < parts.length; i++) {
        if (parts[i].contains('*') && parts[i].split('*').length == 2) {
          packingIndex = i;
          break;
        }
      }

      if (packingIndex == -1) return null;

      // Product description is everything between HSN and packing
      productDescription = parts.sublist(2, packingIndex).join(' ');
      String packing = parts[packingIndex];

      // Parse remaining fields
      int quantityIndex = packingIndex + 1;
      if (quantityIndex >= parts.length) return null;

      int quantity = int.tryParse(parts[quantityIndex]) ?? 0;

      // Skip "Free" column and find batch number
      int batchIndex = quantityIndex + 2;
      if (batchIndex >= parts.length) return null;

      String batchNo = parts[batchIndex];

      // Find expiry (format like "1/27", "4/27")
      String expiry = '';
      int expiryIndex = batchIndex + 1;
      if (expiryIndex < parts.length && parts[expiryIndex].contains('/')) {
        expiry = parts[expiryIndex];
      }

      // Parse MRP, Rate, IGST, Amount from the end of the line
      double mrp = 0.0, rate = 0.0, igst = 0.0, amount = 0.0;

      // Look for numeric values from the end
      for (int i = parts.length - 1; i >= 0; i--) {
        double? value = double.tryParse(parts[i]);
        if (value != null) {
          if (amount == 0.0) amount = value;
          else if (igst == 0.0) igst = value;
          else if (rate == 0.0) rate = value;
          else if (mrp == 0.0) {
            mrp = value;
            break;
          }
        }
      }

      return Product(
        hsn: hsn,
        productDescription: productDescription,
        packing: packing,
        quantity: quantity,
        batchNo: batchNo,
        expiry: expiry,
        mrp: mrp,
        rate: rate,
        igst: igst,
        amount: amount,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      print('Error parsing product line: $e');
      return null;
    }
  }
  Future<void> addOrUpdateProduct(Product newProduct) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Look for existing product with same description + batch (case-insensitive)
      Product? existing;
      try {
        existing = _products.firstWhere(
              (p) =>
          p.productDescription.toLowerCase() ==
              newProduct.productDescription.toLowerCase() &&
              p.batchNo.toLowerCase() == newProduct.batchNo.toLowerCase(),
        );
      } catch (e) {
        existing = null; // Not found
      }

      if (existing != null) {
        // Update existing quantity and other fields
        Product updated = existing.copyWith(
          quantity: existing.quantity + newProduct.quantity,
          mrp: newProduct.mrp,
          rate: newProduct.rate,
          igst: newProduct.igst,
          amount: newProduct.amount,
        );
        await _dbHelper.updateProduct(updated);
        if (updated.quantity == 0) {
          addNotification("${updated.productDescription} is SOLD OUT!");
        } else if (updated.quantity > 0 && updated.quantity < 5) {
          addNotification("${updated.productDescription} is running LOW (Qty: ${updated.quantity})");
        }
      } else {
        // Insert new product
        await _dbHelper.insertProduct(newProduct);
        if (newProduct.quantity == 0) {
          addNotification("${newProduct.productDescription} is SOLD OUT!");
        } else if (newProduct.quantity < 5) {
          addNotification("${newProduct.productDescription} is running LOW (Qty: ${newProduct.quantity})");
        }
      }

      // Reload products list
      _products = await _dbHelper.getAllProducts();
      _message = "Product added/updated successfully";
    } catch (e) {
      _message = "Error adding/updating product: $e";
    }

    _isLoading = false;
    notifyListeners();
  }
}