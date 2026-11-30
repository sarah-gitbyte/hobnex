import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database/hobnex_firebase_service.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'models/hobnex_models.dart';
import 'screens/auth_screen.dart';
import 'screens/hobnex_home_screen.dart';
import 'theme/hobnex_themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const HobnexRootApp());
}

class HobnexRootApp extends StatefulWidget {
  const HobnexRootApp({super.key});

  @override
  State<HobnexRootApp> createState() => _HobnexRootAppState();
}

class _HobnexRootAppState extends State<HobnexRootApp> {
  AppUser? _currentUser;
  String _themeKey = 'floral_pink'; // Lalai ditukar daripada natural_sage
  String _locale = 'ms';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  String _sanitizeThemeKey(String? key) {
    if (key != null && HobnexThemes.all.containsKey(key)) {
      return key;
    }
    return 'floral_pink';
  }

  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLocale = prefs.getString('app_locale') ?? 'ms';
      final firebaseUser = FirebaseAuth.instance.currentUser;

      AppUser? user;
      if (firebaseUser != null) {
        user = await HobnexFirebaseService.instance
            .getUserProfile(firebaseUser.uid)
            .timeout(const Duration(seconds: 5));
      }

      if (!mounted) return;
      setState(() {
        _locale = savedLocale;
        _currentUser = user;
        if (user != null) {
          _themeKey = _sanitizeThemeKey(user.themeKey);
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
    final localizations = AppLocalizations(_locale);

    Future<void> changeLocale(String locale) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_locale', locale);
      if (!mounted) return;
      setState(() => _locale = locale);
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HobNex',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: themeSpec.primary,
          primary: themeSpec.primary,
          secondary: themeSpec.secondary,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: _loading
          ? Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: themeSpec.primary),
              ),
            )
          : _currentUser == null
              ? AuthScreen(
                  currentThemeKey: _themeKey,
                  locale: _locale,
                  localizations: localizations,
                  onLocaleChanged: changeLocale,
                  onThemePreviewChanged: (key) =>
                      setState(() => _themeKey = _sanitizeThemeKey(key)),
                  onAuthenticated: (user) => setState(() {
                    _currentUser = user;
                    _themeKey = _sanitizeThemeKey(user.themeKey);
                  }),
                )
              : HobnexHomeScreen(
                  user: _currentUser!,
                  locale: _locale,
                  localizations: localizations,
                  onLocaleChanged: changeLocale,
                  onUserUpdated: (updated) => setState(() {
                    _currentUser = updated;
                    _themeKey = _sanitizeThemeKey(updated.themeKey);
                  }),
                  onLogout: () => setState(() {
                    _currentUser = null;
                    _themeKey = 'floral_pink';
                  }),
                ),
    );
  }
}