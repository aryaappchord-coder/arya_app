import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../utils/chord_transposer.dart';

class SongDetailPage extends StatefulWidget {
  const SongDetailPage({super.key, required this.songId});
  final String songId;

  @override
  State<SongDetailPage> createState() => _SongDetailPageState();
}

class _SongDetailPageState extends State<SongDetailPage> {
  int _semi = 0;
  final _scroll = ScrollController();
  Timer? _timer;
  double _speed = 24; // px/s
  bool _auto = false;

  @override
  void initState() {
    super.initState();
    _registerView();
  }

  Future<void> _registerView() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

    await FirebaseFirestore.instance.runTransaction((txn) async {
      final snap = await txn.get(userRef);
      final data = snap.data() ?? {};

      // güvenli tip dönüşümü
      List<String> recent = [];
      final r = data['recentSongIds'];
      if (r is List) {
        recent = r.map((e) => e?.toString() ?? '').where((s) => s.isNotEmpty).cast<String>().toList();
      }
      Map<String, dynamic> views = {};
      final v = data['songViews'];
      if (v is Map) {
        views = Map<String, dynamic>.from(v);
      }

      recent.remove(widget.songId);
      recent.insert(0, widget.songId);
      if (recent.length > 20) {
        recent.removeRange(20, recent.length);
      }
      final prev = (views[widget.songId] as int?) ?? 0;
      views[widget.songId] = prev + 1;

      txn.update(userRef, {
        'recentSongIds': recent,
        'songViews': views,
      });
    });
  }

  void _toggleAuto() {
    setState(() => _auto = !_auto);
    _timer?.cancel();
    if (_auto) {
      _timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
        if (!_scroll.hasClients) return;
        final next = _scroll.offset + _speed / 60;
        _scroll.jumpTo(next.clamp(0, _scroll.position.maxScrollExtent));
        if (_scroll.offset >= _scroll.position.maxScrollExtent) {
          _timer?.cancel();
          setState(() => _auto = false);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doc = FirebaseFirestore.instance.collection('songs').doc(widget.songId);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: doc.snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final data = snap.data!.data();
        if (data == null) return const Scaffold(body: Center(child: Text('Şarkı bulunamadı')));
        final title = data['title']?.toString() ?? '';
        final artist = data['artist']?.toString() ?? '';
        final chordPro = data['chordPro']?.toString() ?? '';
        final transposed = ChordTransposer.transposeChordPro(chordPro, _semi);

        return Scaffold(
          appBar: AppBar(title: Text('$title • $artist')),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    const Text('Transpoze:'),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: '- yarım ses',
                      onPressed: () => setState(() => _semi--),
                      icon: const Icon(Icons.remove),
                    ),
                    Text(_semi.toString()),
                    IconButton(
                      tooltip: '+ yarım ses',
                      onPressed: () => setState(() => _semi++),
                      icon: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: () => setState(() => _semi = 0),
                      child: const Text('Sıfırla'),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: _auto ? 'Oto kaydırmayı durdur' : 'Oto kaydır',
                      onPressed: _toggleAuto,
                      icon: Icon(_auto ? Icons.pause : Icons.play_arrow),
                    ),
                    SizedBox(
                      width: 140,
                      child: Row(
                        children: [
                          const Text('Hız'),
                          Expanded(
                            child: Slider(
                              value: _speed,
                              min: 8,
                              max: 80,
                              onChanged: (v) => setState(() => _speed = v),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(
                    transposed,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
