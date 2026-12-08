import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Persists Light/Dark theme preference (defaults to Light Mode) and
/// onboarding completion state in Hive.
class AppSettingsController {
  AppSettingsController._();

  static const String _boxName = 'appSettings';
  static const String _themeKey = 'isDarkMode';
  static const String _onboardingKey = 'onboardingDone';

  static final ValueNotifier<ThemeMode> themeMode =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  static Future<void> init() async {
    final box = await Hive.openBox(_boxName);
    final isDark = box.get(_themeKey, defaultValue: false) as bool;
    themeMode.value = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  static bool get isDark => themeMode.value == ThemeMode.dark;

  static Future<void> toggleTheme() async {
    final nextDark = !isDark;
    themeMode.value = nextDark ? ThemeMode.dark : ThemeMode.light;
    if (Hive.isBoxOpen(_boxName)) {
      await Hive.box(_boxName).put(_themeKey, nextDark);
    }
  }

  static bool get isOnboardingDone {
    if (!Hive.isBoxOpen(_boxName)) return true;
    return Hive.box(_boxName).get(_onboardingKey, defaultValue: false) as bool;
  }

  static Future<void> completeOnboarding() async {
    if (Hive.isBoxOpen(_boxName)) {
      await Hive.box(_boxName).put(_onboardingKey, true);
    }
  }

  static const String _businessProfileKey = 'defaultBusinessProfile';

  static Map<String, String> getDefaultBusinessProfile() {
    if (!Hive.isBoxOpen(_boxName)) return {};
    final raw = Hive.box(_boxName).get(_businessProfileKey);
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), (v ?? '').toString()));
    }
    return {};
  }

  static Future<void> saveDefaultBusinessProfile(
    Map<String, String> profile,
  ) async {
    if (Hive.isBoxOpen(_boxName)) {
      await Hive.box(_boxName).put(_businessProfileKey, profile);
    }
  }

  static const String _signaturesKey = 'savedSignatures';
  static const String _stampsKey = 'savedStamps';

  static List<String> getSavedSignatures() => _getPathList(_signaturesKey);
  static List<String> getSavedStamps() => _getPathList(_stampsKey);

  static Future<void> addSavedSignature(String path) =>
      _addPath(_signaturesKey, path);
  static Future<void> removeSavedSignature(String path) =>
      _removePath(_signaturesKey, path);

  static Future<void> addSavedStamp(String path) => _addPath(_stampsKey, path);
  static Future<void> removeSavedStamp(String path) =>
      _removePath(_stampsKey, path);

  static List<String> _getPathList(String key) {
    if (!Hive.isBoxOpen(_boxName)) return [];
    final raw = Hive.box(_boxName).get(key);
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return [];
  }

  static Future<void> _addPath(String key, String path) async {
    if (!Hive.isBoxOpen(_boxName) || path.trim().isEmpty) return;
    final list = _getPathList(key);
    if (!list.contains(path)) {
      list.insert(0, path);
      await Hive.box(_boxName).put(key, list);
    }
  }

  static Future<void> _removePath(String key, String path) async {
    if (!Hive.isBoxOpen(_boxName)) return;
    final list = _getPathList(key)..remove(path);
    await Hive.box(_boxName).put(key, list);
  }

  // Invoice Paid / Unpaid status map (invoiceKey -> 'paid' | 'unpaid')
  static const String _statusesKey = 'invoiceStatuses';

  static bool isInvoicePaid(String invoiceKey) {
    if (!Hive.isBoxOpen(_boxName)) return false;
    final raw = Hive.box(_boxName).get(_statusesKey);
    if (raw is Map) {
      return raw[invoiceKey] == 'paid';
    }
    return false;
  }

  static Future<void> toggleInvoicePaid(String invoiceKey) async {
    if (!Hive.isBoxOpen(_boxName)) return;
    final raw = Hive.box(_boxName).get(_statusesKey);
    final map = <String, String>{};
    if (raw is Map) {
      raw.forEach((k, v) => map[k.toString()] = v.toString());
    }
    map[invoiceKey] = map[invoiceKey] == 'paid' ? 'unpaid' : 'paid';
    await Hive.box(_boxName).put(_statusesKey, map);
  }

  static const String _clientPhonesKey = 'invoiceClientPhones';

  static String getClientPhone(String invoiceKey) {
    if (!Hive.isBoxOpen(_boxName) || invoiceKey.isEmpty) return '';
    final raw = Hive.box(_boxName).get(_clientPhonesKey);
    if (raw is Map) {
      return raw[invoiceKey]?.toString() ?? '';
    }
    return '';
  }

  static Future<void> setClientPhone(String invoiceKey, String phone) async {
    if (!Hive.isBoxOpen(_boxName) || invoiceKey.isEmpty) return;
    final raw = Hive.box(_boxName).get(_clientPhonesKey);
    final map = <String, String>{};
    if (raw is Map) {
      raw.forEach((k, v) => map[k.toString()] = v.toString());
    }
    final cleaned = phone.trim();
    if (cleaned.isEmpty) {
      map.remove(invoiceKey);
    } else {
      map[invoiceKey] = cleaned;
    }
    await Hive.box(_boxName).put(_clientPhonesKey, map);
  }

  // Saved Item / Service Catalog
  static const String _catalogItemsKey = 'savedCatalogItems';

  static List<Map<String, dynamic>> getCatalogItems() {
    if (!Hive.isBoxOpen(_boxName)) return [];
    final raw = Hive.box(_boxName).get(_catalogItemsKey);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    }
    return [];
  }

  static Future<void> saveCatalogItem(String name, double price) async {
    if (!Hive.isBoxOpen(_boxName) || name.trim().isEmpty) return;
    final items = getCatalogItems()
      ..removeWhere(
        (m) => m['name'].toString().toLowerCase() == name.trim().toLowerCase(),
      );
    items.insert(0, {'name': name.trim(), 'price': price});
    await Hive.box(_boxName).put(_catalogItemsKey, items);
  }

  static Future<void> removeCatalogItem(String name) async {
    if (!Hive.isBoxOpen(_boxName)) return;
    final items = getCatalogItems()
      ..removeWhere((m) => m['name'].toString() == name);
    await Hive.box(_boxName).put(_catalogItemsKey, items);
  }

  static const String _billTemplatesKey = 'savedBillTemplates';

  static List<Map<String, dynamic>> getBillTemplates() {
    if (!Hive.isBoxOpen(_boxName)) return [];
    final raw = Hive.box(_boxName).get(_billTemplatesKey);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    }
    return [];
  }

  static Future<void> saveBillTemplate({
    required String name,
    required double taxPercentage,
    required List<Map<String, dynamic>> items,
  }) async {
    if (!Hive.isBoxOpen(_boxName) || name.trim().isEmpty || items.isEmpty) {
      return;
    }
    final templates = getBillTemplates()
      ..removeWhere(
        (t) => t['name'].toString().toLowerCase() == name.trim().toLowerCase(),
      );
    templates.insert(0, {
      'name': name.trim(),
      'taxPercentage': taxPercentage,
      'items': items,
    });
    await Hive.box(_boxName).put(_billTemplatesKey, templates.take(10).toList());
  }
}
