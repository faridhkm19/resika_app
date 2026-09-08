import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:resika_app/screens/main_navigation_screen.dart';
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
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Widget root dari aplikasi.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Resika',
      theme: ThemeData(
        // Tema utama aplikasi.
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Menunggu inisialisasi status autentikasi.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Colors.white,
              body: Center(child: CircularProgressIndicator()),
            );
          }
          // Arahkan ke layar utama jika ada user login, sebaliknya onboarding.
          if (snapshot.hasData && snapshot.data != null) {
            return const MainNavigationScreen();
          }
          return const OnboardingScreen();
        },
      ),
    );
  }
}
