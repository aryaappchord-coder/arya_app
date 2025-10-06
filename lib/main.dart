// lib/main.dart  — PROD Firestore (emülatör YOK)
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'router.dart';

Future<void> _prepareFirebase() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Web'de oturum kalıcı olsun
  if (kIsWeb) {
    try {
      await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
    } catch (_) {}
  }

  // Ağ açık ve kalıcı cache aktif olsun (offline takılmasın)
  try {
    await FirebaseFirestore.instance.enableNetwork();
  } catch (_) {}
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
}

void main() async {
  await _prepareFirebase();
  runApp(const AryaApp());
}

class AryaApp extends StatelessWidget {
  const AryaApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Basit global error listener: Firestore/Auth hatalarını Snackbar'a taşımak için
    FlutterError.onError = (details) {
      // Konsola da düşsün
      // (Release'de sessiz geçer; debug'da faydalı)
      // ignore: avoid_print
      print(details.exceptionAsString());
    };

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Arya Chord',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueGrey,
      ),
      routerConfig: buildRouter(),
    );
  }
}
