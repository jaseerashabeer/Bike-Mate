import 'package:flutter/material.dart';

import 'auth_storage.dart';
import 'app_mode.dart';
import 'route_observer.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<bool> _isLoggedIn() async {
    await AppMode.load();
    return await AuthStorage.isLoggedIn();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Bike ERP",
      theme: AppTheme.theme,
      navigatorObservers: [appRouteObserver],

      home: FutureBuilder<bool>(
        future: _isLoggedIn(),
        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (snapshot.data!) {
            return const DashboardScreen();
          }

          return const LoginScreen();
        },
      ),
    );
  }
}