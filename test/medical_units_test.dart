import 'package:flutter_test/flutter_test.dart';
import 'package:medi_assist/core/constants/app_constants.dart';
import 'package:medi_assist/core/utils/medical_units.dart';

/// No StorageService is registered in these tests, so `MedicalUnits` uses the
/// default units: Fahrenheit for temperature, kilograms for weight. The
/// non-default directions are exercised through the conversion functions and
/// the stored-precision round trip that `toStored` relies on.
void main() {
  // ─── Temperature ───────────────────────────────────────────────────────────
  const temp = AppConstants.recordTemperature;

  test('Fahrenheit is the default display unit', () {
    expect(AppConstants.defaultTemperatureUnit,
        AppConstants.temperatureFahrenheit);
    expect(MedicalUnits.unit(temp), '°F');
    expect(MedicalUnits.example(temp), '98.6');
  });

  test('stored Celsius is shown in Fahrenheit', () {
    expect(MedicalUnits.toDisplay(temp, '37'), '98.6');
    expect(MedicalUnits.toDisplay(temp, '36.6'), '97.9');
    expect(MedicalUnits.toDisplay(temp, '100'), '212');
  });

  test('typed Fahrenheit is stored as Celsius', () {
    expect(MedicalUnits.toStored(temp, '98.6'), '37');
    expect(MedicalUnits.toStored(temp, '212'), '100');
  });

  test('a typed Fahrenheit value survives the round trip', () {
    for (var tenths = 900; tenths <= 1100; tenths++) {
      final typed = MedicalUnits.formatOneDecimal(tenths / 10);
      final stored = MedicalUnits.toStored(temp, typed);
      expect(MedicalUnits.toDisplay(temp, stored), typed, reason: typed);
    }
  });

  test('non-numeric and other metrics pass through unchanged', () {
    expect(MedicalUnits.toDisplay(temp, 'n/a'), 'n/a');
    expect(MedicalUnits.toStored(temp, 'n/a'), 'n/a');
    expect(MedicalUnits.toDisplay(AppConstants.recordHeartRate, '72'), '72');
    expect(
        MedicalUnits.toStored(AppConstants.recordBloodPressure, '120/80'),
        '120/80');
    expect(MedicalUnits.unit(AppConstants.recordHeartRate), 'bpm');
  });

  // ─── Weight ────────────────────────────────────────────────────────────────
  const weight = AppConstants.recordWeight;

  test('kilograms are the default weight unit and pass through', () {
    expect(AppConstants.defaultWeightUnit, AppConstants.weightKilogram);
    expect(MedicalUnits.unit(weight), 'kg');
    expect(MedicalUnits.example(weight), '70.5');
    expect(MedicalUnits.toDisplay(weight, '70.5'), '70.5');
    expect(MedicalUnits.toStored(weight, '70.5'), '70.5');
  });

  test('kg <-> lb conversion', () {
    expect(MedicalUnits.formatOneDecimal(MedicalUnits.kgToLb(70)), '154.3');
    expect(MedicalUnits.formatOneDecimal(MedicalUnits.lbToKg(220.5)), '100');
  });

  test('a typed pound value survives storage at two decimals of kg', () {
    for (var tenths = 200; tenths <= 6000; tenths++) {
      final typed = MedicalUnits.formatOneDecimal(tenths / 10);
      // What toStored writes when the unit is pounds.
      final storedKg =
          double.parse(MedicalUnits.lbToKg(tenths / 10).toStringAsFixed(2));
      expect(MedicalUnits.formatOneDecimal(MedicalUnits.kgToLb(storedKg)),
          typed,
          reason: typed);
    }
  });
}
