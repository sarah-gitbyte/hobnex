import 'package:flutter/material.dart';
import '../database/hobnex_database.dart';
import '../models/hobnex_models.dart';
import '../theme/hobnex_themes.dart';

class AuthScreen extends StatefulWidget {
  final String currentThemeKey;
  final ValueChanged<String> onThemePreviewChanged;
  final ValueChanged<AppUser> onAuthenticated;

  const AuthScreen({
    super.key,
    required this.currentThemeKey,
    required this.onThemePreviewChanged,
    required this.onAuthenticated,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegisterMode = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _ageCtrl = TextEditingController(text: '16');
  String? _errorMsg;

  Future<void> _submit() async {
    setState(() => _errorMsg = null);
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();

    if (email.isEmpty || pass.isEmpty) {
      setState(() => _errorMsg = 'Sila isi emel dan kata laluan.');
      return;
    }

    if (_isRegisterMode) {
      if (_nameCtrl.text.trim().isEmpty) {
        setState(() => _errorMsg = 'Sila masukkan nama anda.');
        return;
      }
      try {
        final user = await HobnexDatabase.instance.registerUser(
          name: _nameCtrl.text.trim(),
          email: email,
          password: pass,
          age: int.tryParse(_ageCtrl.text.trim()) ?? 16,
          themeKey: widget.currentThemeKey,
        );
        if (user != null) {
          widget.onAuthenticated(user);
        }
      } catch (e) {
        setState(
            () => _errorMsg = 'Emel ini telah didaftarkan. Sila log masuk.');
      }
    } else {
      final user = await HobnexDatabase.instance.loginUser(
        email: email,
        password: pass,
      );
      if (user == null) {
        setState(() => _errorMsg = 'Emel atau kata laluan tidak sepadan.');
      } else {
        widget.onAuthenticated(user);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = HobnexThemes.byKey(widget.currentThemeKey);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(theme.icon, size: 48, color: theme.primary),
                    const SizedBox(height: 8),
                    Text(
                      'HobNex',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.primary,
                      ),
                    ),
                    Text(
                      _isRegisterMode
                          ? 'Cipta Akaun & Pilih Tema Anda'
                          : 'Log Masuk ke Akaun Anda',
                    ),
                    const SizedBox(height: 16),
                    if (_isRegisterMode) ...[
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Panggilan',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Umur',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Pilih Tema Pilihan:',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: theme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: HobnexThemes.all.values.map((t) {
                          return ChoiceChip(
                            label: Text(t.label),
                            selected: widget.currentThemeKey == t.key,
                            onSelected: (_) =>
                                widget.onThemePreviewChanged(t.key),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Emel',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Kata Laluan',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _errorMsg!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.primary,
                        ),
                        onPressed: _submit,
                        child: Text(
                          _isRegisterMode ? 'Daftar & Masuk' : 'Log Masuk',
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isRegisterMode = !_isRegisterMode;
                          _errorMsg = null;
                        });
                      },
                      child: Text(
                        _isRegisterMode
                            ? 'Sudah ada akaun? Log Masuk'
                            : 'Pengguna baharu? Cipta Akaun',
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
}
