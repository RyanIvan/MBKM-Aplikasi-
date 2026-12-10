import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/konfig.dart';
import '../core/notif.dart';
import '../core/sesi.dart';
import '../core/tema.dart';
import '../core/ui.dart';
import '../data/model/pengguna.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isPasswordObscured = true;
  bool _loading = false;
  String? _errorEmail;
  String? _errorPassword;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // login ke web lewat POST /api/v1/token, token disimpan buat request berikutnya
  Future<void> _masuk() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    setState(() {
      _errorEmail = email.isEmpty ? 'Email wajib diisi' : null;
      _errorPassword = password.isEmpty ? 'Password wajib diisi' : null;
    });
    if (_errorEmail != null || _errorPassword != null) return;

    setState(() => _loading = true);
    try {
      final j = await Api.i.post('/token', {'email': email, 'password': password, 'perangkat': 'Aplikasi MIKRONET'});
      final data = j['data'] as Map<String, dynamic>;
      await Sesi.i.simpan(data['token'] as String, Pengguna.dariJson(Map<String, dynamic>.from(data['pengguna'] as Map)));
      // profil lengkap (kelas siswa) ada di /saya
      try {
        final saya = await Api.i.get('/saya');
        await Sesi.i.perbaruiPengguna(Pengguna.dariJson(Map<String, dynamic>.from(saya['data'] as Map)));
      } catch (_) {}
      await Notif.mintaIzin();
      await Notif.mulaiLatar();
      await Notif.cekSekarang();
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardScreen()));
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.kode == 422) {
        setState(() {
          _errorEmail = e.galat['email'] != null ? 'Email wajib diisi' : null;
          _errorPassword = e.galat['password'] != null ? 'Password wajib diisi' : null;
        });
      } else {
        pesan(context, e.pesan, galat: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // alamat server bisa diganti, buat demo pakai laptop (php -S) atau emulator (10.0.2.2)
  Future<void> _aturServer() async {
    final c = TextEditingController(text: await Konfig.url());
    if (!mounted) return;
    final hasil = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alamat server'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: c, keyboardType: TextInputType.url, decoration: const InputDecoration(hintText: Konfig.urlBawaan)),
          const SizedBox(height: 8),
          const Text('Kosongkan untuk kembali ke server sekolah.', style: TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Simpan')),
        ],
      ),
    );
    if (hasil != null) {
      await Konfig.simpanUrl(hasil);
      final url = await Konfig.url();
      if (mounted) pesan(context, 'Server: $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Warna.hero,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header Biru
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              width: double.infinity,
              decoration: const BoxDecoration(gradient: Warna.gradasiHero),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Image.asset('assets/logo.png'),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'MIKRONET',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'MBKM SMKN 1 Sawit',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            // Form Putih
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selamat datang',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Warna.tinta,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Masuk pakai akun web MIKRONET kamu untuk\nbelajar dan mengumpulkan tugas praktikum.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Email
                      _buildInputLabel('Email'),
                      const SizedBox(height: 6),
                      TextField(
                        key: const Key('email'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: _buildInputDecoration(
                          hintText: 'nama@sekolah.sch.id',
                          prefixIcon: Icons.mail_outline_rounded,
                          errorText: _errorEmail,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Password
                      _buildInputLabel('Password'),
                      const SizedBox(height: 6),
                      TextField(
                        key: const Key('password'),
                        controller: _passwordController,
                        obscureText: _isPasswordObscured,
                        onSubmitted: (_) => _masuk(),
                        decoration: _buildInputDecoration(
                          hintText: 'Masukkan password',
                          prefixIcon: Icons.lock_outline_rounded,
                          errorText: _errorPassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordObscured
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: Colors.grey,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() {
                                _isPasswordObscured = !_isPasswordObscured;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () => pesan(context, 'Minta guru atau admin mereset sandimu lewat web MIKRONET.'),
                          child: const Text(
                            'Lupa password?',
                            style: TextStyle(
                              color: Warna.primer,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Tombol Masuk
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          key: const Key('masuk'),
                          onPressed: _loading ? null : _masuk,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Warna.primer,
                            elevation: 2,
                            shadowColor: Warna.primer.withValues(alpha: 0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _loading
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Masuk',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      Center(
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                              height: 1.4,
                            ),
                            children: [
                              TextSpan(text: 'Belum punya akun? Daftar di web dengan '),
                              TextSpan(
                                text: 'kode kelas\n',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Warna.tinta,
                                ),
                              ),
                              TextSpan(text: 'dari guru pengampu.'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: _aturServer,
                          icon: const Icon(Icons.dns_outlined, size: 16),
                          label: const Text('Server', style: TextStyle(fontSize: 12)),
                        ),
                      ),

                      const Center(
                        child: Text(
                          '© 2026 MIKRONET · MBKM UNS',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: Warna.tinta,
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
    String? errorText,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
      prefixIcon: Icon(prefixIcon, color: Colors.grey, size: 20),
      suffixIcon: suffixIcon,
      errorText: errorText,
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Warna.primer),
      ),
    );
  }
}
