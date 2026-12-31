import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:medi_assist/app.dart';
import 'package:medi_assist/core/localization/app_locales.dart';
import 'package:medi_assist/core/localization/app_translations.dart';
import 'package:medi_assist/core/state/app_container.dart';

/// The only file in these tests that knows which library runs the app shell.

/// What `main()` seeds before the first frame.
void seedShell() {
  Get.testMode = false;
  Get.addTranslations(AppTranslations().keys);
  Get.locale = AppLocales.initial.locale;
  Get.fallbackLocale = AppLocales.fallback.locale;
}

Widget rootWidget() => const MediAssistApp();

void disposeShell() {
  Get.reset();
  resetAppContainer();
}

void goTo(String route, {Object? arguments}) =>
    Get.toNamed(route, arguments: arguments);

void goBack() => Get.back();
