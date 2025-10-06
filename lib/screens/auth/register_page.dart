// lib/screens/auth/register_page.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> _onRegister() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final username = _usernameCtrl.text.trim();

    if (email.isEmpty || pass.length < 6 || username.isEmpty) {
      _show('Lütfen e-posta, en az 6 haneli şifre ve kullanıcı adını girin.');
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthService.instance.register(
        email: email,
        password: pass,
        username: username,
      );

      if (mounted) {
        _show('Kayıt başarıyla oluşturuldu.');
        context.go('/songs');
      }
    } on Exception catch (e) {
      _show('Kayıt sırasında hata: ${_readMessage(e)}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _readMessage(Exception e) {
    // FirebaseAuthException & FirebaseException mesajlarını okunur hale getir
    final s = e.toString();
    final idx = s.indexOf('message: ');
    if (idx > -1) {
      final msg = s.substring(idx + 9);
      return msg.replaceAll(RegExp(r'\]\.$'), '').trim();
    }
    return s;
    // Gerekirse print(e); ile konsola daha detay düşebilirsin
  }

  void _show(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kayıt Ol')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'E-posta'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              decoration: const InputDecoration(labelText: 'Şifre (min 6)'),
              obscureText: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _usernameCtrl,
              decoration: const InputDecoration(labelText: 'Kullanıcı adı'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _loading ? null : _onRegister,
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add),
                label: const Text('Kayıt Ol'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
