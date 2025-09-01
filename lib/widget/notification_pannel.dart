import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/inventory_provider.dart';

class NotificationPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InventoryProvider>();
    final notifications = provider.notifications.reversed.toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.5,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Notifications',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: Icon(Icons.clear_all),
                onPressed: () {
                  provider.markAllSeen();
                  Navigator.of(context).pop();
                },
              )
            ],
          ),
          Divider(),
          Expanded(
            child: notifications.isEmpty
                ? Center(child: Text("No notifications"))
                : ListView.builder(
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final note = notifications[index];
                return Card(
                  color: note.seen ? Colors.grey[100] : Colors.yellow[100],
                  child: ListTile(
                    leading: Icon(
                      note.message.contains("sold")
                          ? Icons.cancel
                          : Icons.warning,
                      color: note.message.contains("sold") ? Colors.red : Colors.orange,
                    ),
                    title: Text(note.message),
                    subtitle: Text(
                        "${note.timestamp.hour}:${note.timestamp.minute}, ${note.timestamp.day}/${note.timestamp.month}/${note.timestamp.year}"),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
