import '../constants/app_constants.dart';
import '../services/storage_service.dart';
import '../state/app_container.dart';

/// Converts medical-record values between how they are **stored** and how the
/// user chose to **see** them.
///
/// Two metrics have a user-selectable unit, set in Settings:
///  * temperature — stored in Celsius, shown in Fahrenheit (default) or Celsius;
///  * weight      — stored in kilograms, shown in kg (default) or pounds.
///
/// The stored unit never changes: every record saved before these settings
/// existed, and every backup, is in °C / kg, so a stored value keeps its
/// meaning when the user flips a setting. Conversion happens only here, at the
/// edges — [toDisplay] for anything shown, [toStored] for anything typed.
/// Every other metric passes straight through.
class MedicalUnits {
  MedicalUnits._();

  static const double _kgPerLb = 0.45359237;

  // ─── Settings ──────────────────────────────────────────────────────────────
  static bool get _storage => appContainer.exists(storageServiceProvider);

  /// The temperature unit picked in Settings (Fahrenheit by default).
  static String get temperatureUnit => _storage
      ? StorageService.to.temperatureUnit
      : AppConstants.defaultTemperatureUnit;

  /// The weight unit picked in Settings (kilograms by default).
  static String get weightUnit =>
      _storage ? StorageService.to.weightUnit : AppConstants.defaultWeightUnit;

  static bool get _fahrenheit =>
      temperatureUnit == AppConstants.temperatureFahrenheit;

  static bool get _pounds => weightUnit == AppConstants.weightPound;

  // ─── Display ───────────────────────────────────────────────────────────────
  /// Unit label shown next to a value, e.g. `°F`, `lb`, `mmHg`.
  static String unit(String type) {
    switch (type) {
      case AppConstants.recordTemperature:
        return _fahrenheit ? '°F' : '°C';
      case AppConstants.recordWeight:
        return _pounds ? 'lb' : 'kg';
      default:
        return AppConstants.medicalRecordUnits[type] ?? '';
    }
  }

  /// Example value for the result field, in the unit the user will type.
  static String example(String type) {
    switch (type) {
      case AppConstants.recordBloodPressure:
        return '120/80';
      case AppConstants.recordHeartRate:
        return '72';
      case AppConstants.recordOxygenLevel:
        return '98';
      case AppConstants.recordDiabetesLevel:
        return '95';
      case AppConstants.recordTemperature:
        return _fahrenheit ? '98.6' : '36.6';
      case AppConstants.recordWeight:
        return _pounds ? '155.5' : '70.5';
      default:
        return '0';
    }
  }

  /// A stored result as the user should see it. Text that does not parse as
  /// a number is shown exactly as it was saved.
  static String toDisplay(String type, String stored) {
    final convert = _toDisplayFn(type);
    if (convert == null) return stored;
    final v = double.tryParse(stored.trim());
    if (v == null) return stored;
    return formatOneDecimal(convert(v));
  }

  /// What the user typed, converted to the unit it is stored in.
  static String toStored(String type, String input) {
    final convert = _toStoredFn(type);
    if (convert == null) return input;
    final v = double.tryParse(input.trim());
    if (v == null) return input;
    // Two decimals, so a one-decimal reading survives the round trip back to
    // exactly what was typed.
    return _trim(convert(v).toStringAsFixed(2));
  }

  static double Function(double)? _toDisplayFn(String type) {
    if (type == AppConstants.recordTemperature && _fahrenheit) {
      return celsiusToFahrenheit;
    }
    if (type == AppConstants.recordWeight && _pounds) return kgToLb;
    return null;
  }

  static double Function(double)? _toStoredFn(String type) {
    if (type == AppConstants.recordTemperature && _fahrenheit) {
      return fahrenheitToCelsius;
    }
    if (type == AppConstants.recordWeight && _pounds) return lbToKg;
    return null;
  }

  // ─── Conversions ───────────────────────────────────────────────────────────
  static double celsiusToFahrenheit(double c) => c * 9 / 5 + 32;
  static double fahrenheitToCelsius(double f) => (f - 32) * 5 / 9;
  static double kgToLb(double kg) => kg / _kgPerLb;
  static double lbToKg(double lb) => lb * _kgPerLb;

  /// One decimal, without a trailing `.0` — `98.6`, `100`.
  static String formatOneDecimal(double value) =>
      _trim(value.toStringAsFixed(1));

  static String _trim(String s) {
    if (!s.contains('.')) return s;
    s = s.replaceFirst(RegExp(r'0+$'), '');
    return s.endsWith('.') ? s.substring(0, s.length - 1) : s;
  }
}
