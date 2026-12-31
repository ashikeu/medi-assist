import 'package:get/get.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/alarm_service.dart';
import '../services/permission_service.dart';
import '../services/alarm_sound_service.dart';
import '../services/backup_service.dart';
import '../services/device_location_service.dart';
import '../services/prayer_service.dart';
import '../state/app_container.dart';

/// Creates every app-wide service up front, once, in this order. None of them
/// auto-dispose, so they live as long as the app does.
void createServices() {
  appContainer.read(storageServiceProvider);
  appContainer.read(notificationServiceProvider);
  appContainer.read(alarmServiceProvider);
  appContainer.read(permissionServiceProvider);
  appContainer.read(alarmSoundServiceProvider);
  appContainer.read(backupServiceProvider);
  // After StorageService — PrayerService reads the saved location and
  // calculation settings when it is created.
  appContainer.read(prayerServiceProvider);
  appContainer.read(deviceLocationServiceProvider);
}

class InitialBinding extends Bindings {
  @override
  void dependencies() => createServices();
}
