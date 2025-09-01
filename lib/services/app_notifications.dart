import 'package:hive/hive.dart';

part 'app_notifications.g.dart'; // this line MUST match the file name

@HiveType(typeId: 0)
class AppNotification extends HiveObject {
  @HiveField(0)
  String message;

  @HiveField(1)
  bool seen;

  @HiveField(2)
  DateTime timestamp;

  AppNotification({required this.message, this.seen = false, DateTime? timestamp})
      : this.timestamp = timestamp ?? DateTime.now();
}
