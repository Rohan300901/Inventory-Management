import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/adapters.dart';
import '../services/app_notifications.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final box = Hive.box<AppNotification>('notifications');

    return Scaffold(
      backgroundColor: Colors.black.withOpacity(0.3),
      body: Center(
        child: Container(
          height: 400,
          width: 300,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              // Top Row with Close and Delete icons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Text(
                    'Notifications',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () async {
                      await box.clear();
                    },
                  ),
                ],
              ),
              const Divider(),
              // Notifications List
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: box.listenable(),
                  builder: (context, Box<AppNotification> box, _) {
                    final items = box.values.toList().reversed.toList();
                    if (items.isEmpty) {
                      return const Center(child: Text("No notifications"));
                    }
                    return ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final n = items[i];
                        return Card(
                          color: n.seen ? Colors.grey[100] : Colors.yellow[100],
                          child: ListTile(
                            title: Text(n.message),
                            subtitle: Text(
                                "${n.timestamp.hour}:${n.timestamp.minute}, ${n.timestamp.day}/${n.timestamp.month}/${n.timestamp.year}"),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
