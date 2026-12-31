import 'package:flutter/widgets.dart';
import 'package:medi_assist/app.dart';
import 'package:medi_assist/core/localization/app_locales.dart';
import 'package:medi_assist/core/localization/translator.dart';
import 'package:medi_assist/core/navigation/app_navigator.dart';
import 'package:medi_assist/core/state/app_container.dart';
import 'package:medi_assist/core/widgets/app_snackbar.dart';

/// The only file in these tests that knows how the app shell is built.

/// What `main()` seeds before the first frame.
void seedShell() {
  Translator.locale = AppLocales.initial.locale;
  Translator.fallbackLocale = AppLocales.fallback.locale;
}

Widget rootWidget() => const MediAssistApp();

void disposeShell() {
  AppSnackbar.reset();
  AppNavigator.reset();
  resetAppContainer();
}

void goTo(String route, {Object? arguments}) =>
    AppNavigator.toNamed(route, arguments: arguments);

void goBack() => AppNavigator.back();
