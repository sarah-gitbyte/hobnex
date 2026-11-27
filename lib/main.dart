import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database/hobnex_database.dart';
import 'models/hobnex_models.dart';
import 'screens/auth_screen.dart';
import 'screens/hobnex_home_screen.dart';
import 'theme/hobnex_themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(const HobnexRootApp());
}

class HobnexRootApp extends StatefulWidget {
  const HobnexRootApp({super.key});

  @override
  State<HobnexRootApp> createState() => _HobnexRootAppState();
}

class _HobnexRootAppState extends State<HobnexRootApp> {
  AppUser? _currentUser;
  String _themeKey = 'natural_sage';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await HobnexDatabase.instance
          .getLoggedInUser()
          .timeout(const Duration(seconds: 3));
      if (!mounted) return;
      setState(() {
        _currentUser = user;
        if (user != null) {
          _themeKey = user.themeKey;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _currentUser = null;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeSpec = HobnexThemes.byKey(_themeKey);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HobNex',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: themeSpec.primary,
          primary: themeSpec.primary,
          secondary: themeSpec.secondary,
        ),
        scaffoldBackgroundColor: themeSpec.background,
        useMaterial3: true,
      ),
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _currentUser == null
              ? AuthScreen(
                  currentThemeKey: _themeKey,
                  onThemePreviewChanged: (key) =>
                      setState(() => _themeKey = key),
                  onAuthenticated: (user) => setState(() {
                    _currentUser = user;
                    _themeKey = user.themeKey;
                  }),
                )
              : HobnexHomeScreen(
                  user: _currentUser!,
                  onUserUpdated: (updated) => setState(() {
                    _currentUser = updated;
                    _themeKey = updated.themeKey;
                  }),
                  onLogout: () => setState(() {
                    _currentUser = null;
                  }),
                ),
    );
  }
}
