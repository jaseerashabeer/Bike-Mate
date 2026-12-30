class AppConstants {
  // Use 10.0.2.2 for Android Emulator to point to your machine's localhost
  static const String formobile = "http://10.0.2.2:8000";
  static const String forweb = "http://127.0.0.1:8000";

  // For a REAL physical phone: replace this with your computer's LAN IP
  // (run `ipconfig` on Windows or `ifconfig`/`ip addr` on Mac/Linux to find
  // it — looks like 192.168.x.x). Phone and computer must be on the same
  // Wi-Fi network, and the backend must be running with host="0.0.0.0".
  static const String lanDevice = "http://192.168.1.155:5000";

  static const String baseUrl = lanDevice;

  static const String login = "/api/login";
  static const String profile = "/api/profile";
  static const String vehicles = "/api/vehicles"; 
  static const String dashboard = "/api/dashboard";
  static const String expenses = "/api/expenses";
  static const String sales = "/api/sales";
  static const String rentals = "/api/rentals";
  static const String businessMode = "/api/settings/business-mode";

  // brand color used across screens (matches web sidebar purple)
  static const int brandPurple = 0xFF32005D;
}