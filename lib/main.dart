import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:resika_app/screens/main_navigation_screen.dart';
import 'package:resika_app/screens/operator_navigation_screen.dart';
import 'package:resika_app/screens/onboarding_screen.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ),
    Supabase.initialize(
      url: 'https://eznrvkkfldeeipsdlkoh.supabase.co',
      publishableKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImV6bnJ2a2tmbGRlZWlwc2Rsa29oIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODM4Njc5MzMsImV4cCI6MjA5OTQ0MzkzM30.DsdhY9gExRoCK-NyXD2TstABdH1n95xFqvsp9StgjV8',
    ),
  ]);

  // Aktifkan cache offline Firestore agar data tetap bisa dibaca saat koneksi terputus
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Resika',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Colors.white,
              body: Center(child: CircularProgressIndicator()),
            );
          }
          // Arahkan tampilan sesuai status login dan role pengguna (operator atau resident)
          if (snapshot.hasData && snapshot.data != null) {
            final uid = snapshot.data!.uid;

            // StreamBuilder (bukan FutureBuilder) agar:
            // 1. Re-login selalu mendapat dokumen user terbaru dari Firestore
            // 2. ValueKey berbasis UID memastikan widget tree & semua Riverpod
            //    StreamProvider di-rebuild fresh saat user berganti akun.
            return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .snapshots(),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    backgroundColor: Colors.white,
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                String role = 'resident';
                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                  final data =
                      userSnapshot.data!.data() as Map<String, dynamic>?;
                  if (data != null && data.containsKey('role')) {
                    role = (data['role'] as String).trim().toLowerCase();
                  }
                }

                if (role == 'operator') {
                  return OperatorNavigationScreen(
                      key: ValueKey('operator_$uid'));
                }
                return MainNavigationScreen(key: ValueKey('resident_$uid'));
              },
            );
          }
          return const OnboardingScreen();
        },
      ),
    );
  }
}
