import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tracks the app-wide business mode ("sale" or "rental").
///
/// This is set from Settings on the web/admin side and pulled down on
/// login/profile fetch. Screens listen to [AppMode.isRental] (a
/// ValueNotifier) to relabel themselves and switch flows without needing
/// any extra state-management package.
class AppMode {
  AppMode._();

  static const _prefsKey = "business_mode";

  /// true => Rental mode, false => Sale mode (default).
  static final ValueNotifier<bool> isRental = ValueNotifier<bool>(false);

  /// Call once at app startup (before first frame is fine) to restore the
  /// last-known mode from disk so the UI doesn't flash "Sale" before the
  /// network call to /api/profile completes.
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString(_prefsKey) ?? "sale";
    isRental.value = mode == "rental";
  }

  /// Call after login / profile fetch with the "business_mode" string
  /// returned by the backend ("sale" | "rental").
  static Future<void> set(String? mode) async {
    final normalized = (mode ?? "sale").trim().toLowerCase();
    isRental.value = normalized == "rental";
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, normalized == "rental" ? "rental" : "sale");
  }

  static Future<void> clear() async {
    isRental.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }

  // ---- Small label helpers so screens don't repeat this everywhere ----
  static String label({required String sale, required String rental}) =>
      isRental.value ? rental : sale;
}
