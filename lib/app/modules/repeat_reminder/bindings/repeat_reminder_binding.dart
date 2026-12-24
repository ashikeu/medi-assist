import 'package:get/get.dart';

import '../controllers/repeat_reminder_controller.dart';

class RepeatReminderBinding extends Bindings {
  @override
  void dependencies() {
    // fenix: a notification tap can open the list on top of an add/edit
    // screen, and popping either must not leave the other with a disposed
    // controller.
    Get.lazyPut<RepeatReminderController>(
      () => RepeatReminderController(),
      fenix: true,
    );
  }
}
