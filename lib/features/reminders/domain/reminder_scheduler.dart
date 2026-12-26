import '../../milestones/domain/models.dart';

abstract interface class ReminderScheduler {
  bool get isSupported;
  String get deliveryNote;

  Future<bool> requestPermission();
  Future<void> sync(AppSnapshot snapshot);
  void dispose();
}
