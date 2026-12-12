import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../database/hobnex_firebase_service.dart';
import '../l10n/app_localizations.dart';
import '../models/hobnex_models.dart';
import '../theme/hobnex_themes.dart';

class AuthScreen extends StatefulWidget {
  final String currentThemeKey;
  final String locale;
  final AppLocalizations localizations;
  final ValueChanged<String> onLocaleChanged;
  final ValueChanged<String> onThemePreviewChanged;
  final ValueChanged<AppUser> onAuthenticated;

  const AuthScreen({
    super.key,
    required this.currentThemeKey,
    required this.locale,
    required this.localizations,
    required this.onLocaleChanged,
    required this.onThemePreviewChanged,
    required this.onAuthenticated,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegisterMode = false;
  bool _isSubmitting = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _ageCtrl = TextEditingController(text: '16');
  String? _errorMsg;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = widget.localizations;
    setState(() {
      _errorMsg = null;
      _isSubmitting = true;
    });
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();

    if (email.isEmpty || pass.isEmpty) {
      setState(() {
        _errorMsg = l.fillEmailPassword;
        _isSubmitting = false;
      });
      return;
    }

    try {
      if (_isRegisterMode) {
        if (_nameCtrl.text.trim().isEmpty) {
          setState(() {
            _errorMsg = l.enterName;
            _isSubmitting = false;
          });
          return;
        }
        final activeKey = HobnexThemes.all.containsKey(widget.currentThemeKey)
            ? widget.currentThemeKey
            : 'floral_pink';

        final user = await HobnexFirebaseService.instance.registerUser(
          name: _nameCtrl.text.trim(),
          email: email,
          password: pass,
          age: int.tryParse(_ageCtrl.text.trim()) ?? 16,
          themeKey: activeKey,
        );
        if (user != null) {
          widget.onAuthenticated(user);
        }
      } else {
        final user = await HobnexFirebaseService.instance.loginUser(
          email: email,
          password: pass,
        );
        if (user == null) {
          setState(() => _errorMsg = l.invalidLogin);
        } else {
          widget.onAuthenticated(user);
        }
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        setState(() => _errorMsg = l.emailRegistered);
      } else if (e.code == 'invalid-credential' ||
          e.code == 'wrong-password' ||
          e.code == 'user-not-found') {
        setState(() => _errorMsg = l.invalidLogin);
      } else {
        setState(() => _errorMsg = e.message ?? l.invalidLogin);
      }
    } catch (e) {
      setState(() => _errorMsg = 'Ralat sambungan: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = HobnexThemes.byKey(widget.currentThemeKey);
    final l = widget.localizations;

    return Scaffold(
      backgroundColor: theme.surfaceTint,
      body: Container(
        decoration: BoxDecoration(
          color: theme.surfaceTint,
          image: DecorationImage(
            image: AssetImage(theme.backgroundImage),
            fit: BoxFit.cover,
            opacity: 0.24,
            onError: (exception, stackTrace) {},
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: theme.cardTint, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: theme.primary.withValues(alpha: 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Suis Bahasa Kapsul (BM / EN)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: theme.cardTint.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _langMiniPill('BM', 'ms', theme),
                            _langMiniPill('EN', 'en', theme),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Logo Rasmi HobNex
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.cardTint, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: theme.primary.withValues(alpha: 0.16),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Image.asset(
                          'assets/images/hobnex_logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [theme.secondary, theme.primary],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(theme.icon,
                                size: 38, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'HobNex',
                      style: theme.headingStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: theme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isRegisterMode ? l.createAccount : l.loginAccount,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: theme.inkColor.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Medan Input
                    if (_isRegisterMode) ...[
                      _softInput(
                        controller: _nameCtrl,
                        label: l.tr('Nama Panggilan', 'Nickname'),
                        icon: Icons.person_outline_rounded,
                        theme: theme,
                      ),
                      const SizedBox(height: 12),
                      _softInput(
                        controller: _ageCtrl,
                        label: l.age,
                        icon: Icons.cake_outlined,
                        theme: theme,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l.chooseTheme,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: theme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: HobnexThemes.all.values.map((t) {
                          final selected = theme.key == t.key;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => widget.onThemePreviewChanged(t.key),
                              child: Container(
                                margin: EdgeInsets.only(
                                  right: t.key == 'floral_pink' ? 5 : 0,
                                  left: t.key == 'stars_blue' ? 5 : 0,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? t.cardTint.withValues(alpha: 0.85)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: selected
                                        ? t.primary
                                        : Colors.grey.shade200,
                                    width: selected ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(t.icon, size: 18, color: t.primary),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        t.label,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: selected
                                              ? FontWeight.w800
                                              : FontWeight.w500,
                                          color: selected
                                              ? t.primary
                                              : theme.inkColor,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _softInput(
                      controller: _emailCtrl,
                      label: l.tr('Emel', 'Email'),
                      icon: Icons.email_outlined,
                      theme: theme,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    _softInput(
                      controller: _passCtrl,
                      label: l.tr('Kata Laluan (min 6 aksara)',
                          'Password (min 6 chars)'),
                      icon: Icons.lock_outline_rounded,
                      theme: theme,
                      obscureText: true,
                    ),

                    if (_errorMsg != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMsg!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Butang Utama Kapsul
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.primary,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        onPressed: _isSubmitting ? null : _submit,
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _isRegisterMode ? l.registerAndLogin : l.login,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Tukar Mode Login / Register
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isRegisterMode = !_isRegisterMode;
                          _errorMsg = null;
                        });
                      },
                      child: Text(
                        _isRegisterMode ? l.alreadyAccount : l.newUser,
                        style: TextStyle(
                          color: theme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _langMiniPill(String label, String code, HobnexThemeSpec theme) {
    final active = widget.locale == code;
    return GestureDetector(
      onTap: () => widget.onLocaleChanged(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active
                ? theme.primary
                : theme.inkColor.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }

  Widget _softInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required HobnexThemeSpec theme,
    TextInputType? keyboardType,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: theme.inkColor,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: theme.primary, size: 20),
        filled: true,
        fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: theme.cardTint, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: theme.primary, width: 1.8),
        ),
      ),
    );
  }
}