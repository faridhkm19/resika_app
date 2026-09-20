import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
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
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Widget utama aplikasi
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Resika',
      theme: ThemeData(
        // Tema dasar aplikasi
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Cek status autentikasi pengguna
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Colors.white,
              body: Center(child: CircularProgressIndicator()),
            );
          }
          // Navigasi berdasarkan status login pengguna
          if (snapshot.hasData && snapshot.data != null) {
            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance.collection('users').doc(snapshot.data!.uid).get(),
              builder: (context, userSnapshot) {
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    backgroundColor: Colors.white,
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                
                String role = 'resident';
                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                  final data = userSnapshot.data!.data() as Map<String, dynamic>?;
                  if (data != null && data.containsKey('role')) {
                    role = (data['role'] as String).trim().toLowerCase();
                  }
                }
                
                if (role == 'operator') {
                  return const OperatorNavigationScreen();
                }
                return const MainNavigationScreen();
              },
            );
          }
          return const OnboardingScreen();
        },
      ),
    );
  }
}
