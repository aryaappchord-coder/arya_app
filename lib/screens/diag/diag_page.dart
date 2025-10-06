import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../firebase_options.dart';

class DiagPage extends StatefulWidget {
  const DiagPage({super.key});

  @override
  State<DiagPage> createState() => _DiagPageState();
}

class _DiagPageState extends State<DiagPage> {
  final List<_Row> _rows = [];

  void _add(String label, String result, {bool ok = true}) {
    setState(() => _rows.add(_Row(label, result, ok)));
  }

  Future<void> _run() async {
    setState(() => _rows.clear());
    final app = DefaultFirebaseOptions.currentPlatform;
    _add('Project ID', app.projectId);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _add('Auth', 'Kullanıcı yok (giriş yapmadın)', ok: false);
      return;
    } else {
      _add('Auth', 'UID: ${user.uid}');
    }

    // 1) ensureUserProfile
    try {
      await AuthService().ensureUserProfile();
      _add('ensureUserProfile', 'OK');
    } catch (e) {
      _add('ensureUserProfile', e.toString(), ok: false);
    }

    // 2) /users/{uid} oku
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      _add('/users/{uid}', doc.exists ? 'var (username=${doc.data()?['username']})' : 'yok', ok: doc.exists);
    } catch (e) {
      _add('/users/{uid} read', e.toString(), ok: false);
    }

    // 3) songs'a küçük bir kayıt yazmayı dene
    try {
      await FirebaseFirestore.instance.collection('songs').add({
        'title': 'diag',
        'artist': 'diag',
        'chordPro': '[C]diag',
        'popularitySeed': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _add('songs write', 'OK');
    } catch (e) {
      _add('songs write', e.toString(), ok: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tanı (Diag)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            FilledButton(onPressed: _run, child: const Text('Tanıyı çalıştır')),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: _rows.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, i) {
                  final r = _rows[i];
                  return ListTile(
                    leading: Icon(r.ok ? Icons.check_circle : Icons.error, color: r.ok ? Colors.green : Colors.red),
                    title: Text(r.label),
                    subtitle: SelectableText(r.result),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _Row {
  final String label;
  final String result;
  final bool ok;
  _Row(this.label, this.result, this.ok);
}
