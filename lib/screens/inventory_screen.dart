import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../model/product.dart';
import '../services/inventory_provider.dart';
import '../widget/product_tile.dart';
import 'add_product_screen.dart';
import 'lookup_productlist_screen.dart';
import 'notification_screen.dart';

class InventoryScreen extends StatefulWidget {
  @override
  _InventoryScreenState createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  bool _isBuy = true;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventoryProvider>().loadProducts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();

    final tabs = [
      _pdfUploadTab(provider),
      AddProductScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Narayan Medicine'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          Consumer<InventoryProvider>(
            builder: (context, provider, _) {
              final count = provider.unseenCount;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications),
                    onPressed: () {
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          opaque: false,
                          pageBuilder: (_, __, ___) => NotificationsScreen(),
                        ),
                      );
                      provider.markAllAsSeen();
                    },
                  ),
                  if (count > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundColor: Colors.red,
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.upload_file),
            label: 'Upload PDF',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add),
            label: 'Add Product',
          ),
        ],
        onTap: (index) {
          setState(() => _currentIndex = index);
        },
      ),
    );
  }

  Widget _pdfUploadTab(InventoryProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Buy/Sell Radio Buttons
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transaction Type',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Radio<bool>(
                        value: true,
                        groupValue: _isBuy,
                        onChanged: (value) {
                          setState(() {
                            _isBuy = value!;
                          });
                        },
                      ),
                      Text('Buy'),
                      SizedBox(width: 20),
                      Radio<bool>(
                        value: false,
                        groupValue: _isBuy,
                        onChanged: (value) {
                          setState(() {
                            _isBuy = value!;
                          });
                        },
                      ),
                      Text('Sell'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 16),

          // PDF Upload Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Invoice PDF',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: provider.isLoading ? null : _pickPdfFile,
                      icon: Icon(Icons.file_upload),
                      label: Text('Select PDF File'),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  if (provider.message.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        provider.message,
                        style: TextStyle(
                          color: provider.message.contains('Error')
                              ? Colors.red
                              : Colors.green,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          SizedBox(height: 16),

          // Inventory Header with Search & Delete Icon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Inventory (${provider.products.length} items)',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.search),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LookupScreen(),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.delete),
                    onPressed: () async {
                      // Show confirmation dialog
                      bool confirm = await showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text('Delete All Products'),
                          content: Text(
                            'Are you sure you want to delete all products from the inventory? This cannot be undone.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ) ?? false;

                      if (confirm) {
                        await provider.deleteAllProducts();
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 8),

          // Inventory List (Scrollable Card, without selection checkboxes)
          Expanded(
            child: Card(
              child: provider.products.isEmpty
                  ? Center(
                child: Text(
                  'No products in inventory\nUpload a PDF invoice to get started',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              )
                  : Scrollbar(
                child: ListView.builder(
                  padding: EdgeInsets.all(8),
                  itemCount: provider.products.length,
                  itemBuilder: (context, index) {
                    final product = provider.products[index];
                    return ProductTile(
                      product: product,
                      isCheckbox: false,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickPdfFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        String filePath = result.files.single.path!;

        // Show confirmation dialog before processing
        bool proceed = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Confirm PDF Upload'),
            content: Text(
              'You have selected a PDF invoice. Do you want to process it now?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text('Proceed'),
              ),
            ],
          ),
        ) ??
            false;

        if (proceed) {
          // Process the PDF only if user confirms
          context.read<InventoryProvider>().processPdfInvoice(filePath, _isBuy);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking file: $e')),
      );
    }
  }
}
