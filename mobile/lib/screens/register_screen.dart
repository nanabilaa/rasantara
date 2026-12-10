import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/labeled_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _usernameC = TextEditingController();
  final _emailC = TextEditingController();
  final _passC = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;
  Map<String, List<String>> _serverErrors = {};

  @override
  void dispose() {
    _nameC.dispose();
    _usernameC.dispose();
    _emailC.dispose();
    _passC.dispose();
    super.dispose();
  }

  String? _server(String field) => _serverErrors[field]?.first;

  // Username boleh diketik dengan atau tanpa "@" di depan.
  String get _cleanUsername => _usernameC.text.trim().replaceFirst('@', '');

  Future<void> _submit() async {
    _serverErrors = {};
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthProvider>().register(
            name: _nameC.text.trim(),
            username: _cleanUsername,
            email: _emailC.text.trim(),
            password: _passC.text,
          );
      // Tutup halaman Daftar; AuthGate di bawahnya sudah pindah ke Beranda.
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    } on ApiException catch (e) {
      _serverErrors = e.fieldErrors;
      _error = e.fieldErrors.isEmpty ? e.message : null;
      if (mounted) {
        setState(() {});
        _formKey.currentState?.validate(); // tampilkan error per kolom
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Tombol kembali
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(Icons.arrow_back,
                                size: 20, color: AppColors.primary),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Daftar',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Mulai buat catatan kuliner Nusantara',
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFDAD6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error,
                                size: 16, color: Colors.red.shade700),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.red.shade900),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.05),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LabeledField(
                            label: 'Nama Lengkap',
                            child: TextFormField(
                              controller: _nameC,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                  hintText: 'Nama lengkapmu'),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Nama wajib diisi';
                                }
                                return _server('name');
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          LabeledField(
                            label: 'Username',
                            child: TextFormField(
                              controller: _usernameC,
                              decoration: const InputDecoration(
                                  hintText: '@penjelajah_rasa'),
                              validator: (v) {
                                final value =
                                    (v ?? '').trim().replaceFirst('@', '');
                                if (value.isEmpty) {
                                  return 'Username wajib diisi';
                                }
                                if (value.length > 30) {
                                  return 'Maksimal 30 karakter';
                                }
                                if (!RegExp(r'^[A-Za-z0-9_-]+$')
                                    .hasMatch(value)) {
                                  return 'Hanya huruf, angka, _ dan -';
                                }
                                return _server('username');
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          LabeledField(
                            label: 'Email',
                            child: TextFormField(
                              controller: _emailC,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                  hintText: 'nama@email.com'),
                              validator: (v) {
                                final value = v?.trim() ?? '';
                                if (value.isEmpty) return 'Email wajib diisi';
                                if (!value.contains('@')) {
                                  return 'Format email tidak valid';
                                }
                                return _server('email');
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          LabeledField(
                            label: 'Kata Sandi',
                            child: TextFormField(
                              controller: _passC,
                              obscureText: _obscure,
                              decoration: InputDecoration(
                                hintText: 'Minimal 8 karakter',
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Kata sandi wajib diisi';
                                }
                                if (v.length < 8) return 'Minimal 8 karakter';
                                return _server('password');
                              },
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Daftar'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Sudah punya akun?',
                            style: TextStyle(fontSize: 13)),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Masuk',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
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