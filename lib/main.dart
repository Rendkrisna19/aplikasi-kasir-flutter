import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // File ini otomatis ada setelah 'flutterfire configure'
import 'login_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'POS Caffe System',
      // --- TEMA GLOBAL (BIRU PUTIH & KOTAK/SHARP) ---
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D47A1), // Biru Tua Profesional
          primary: const Color(0xFF0D47A1),
          background: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
        
        // Atur Input Form jadi Kotak Tajam
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFFF5F5F5), // Putih abu dikit biar kontras
          border: OutlineInputBorder(
            borderRadius: BorderRadius.zero, // TAJAM (No Rounded)
            borderSide: BorderSide(color: Colors.grey),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: Colors.grey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: Color(0xFF0D47A1), width: 2),
          ),
        ),

        // Atur Tombol jadi Kotak Tajam
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0D47A1), // Tombol Biru
            foregroundColor: Colors.white, // Teks Putih
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero, // TAJAM (No Rounded)
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
      home: const LoginPage(),
    );
  }
}