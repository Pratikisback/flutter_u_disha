// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

// Screens
import 'Screens/login_screen.dart';
import 'Screens/home_screen.dart';
import 'Screens/udyam_form.dart';

// Services
import 'Services/accounting_service.dart';
import 'Services/inventory_service.dart';

// 🔹 Global palette (same as AccountingDashboard)
const Color kBgColor = Color(0xFF050816);
const Color kCardColor = Color(0xFF111827);
const Color kAccentColor = Color(0xFF6366F1);
const Color kMutedColor = Color(0xFF9CA3AF);

Future<void> main() async {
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
    return MultiProvider(
      providers: [
        Provider<AccountingService>(
          create: (_) => AccountingService(),
        ),
        Provider<InventoryService>(
          create: (_) => InventoryService(),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'U Disha',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: kBgColor,
          primaryColor: kAccentColor,
          colorScheme: const ColorScheme.dark(
            primary: kAccentColor,
            secondary: kAccentColor,
            background: kBgColor,
            surface: kCardColor,
          ),

          // 🔹 AppBar style (dark, minimal)
          appBarTheme: const AppBarTheme(
            backgroundColor: kBgColor,
            elevation: 0,
            centerTitle: true,
            foregroundColor: Colors.white,
            titleTextStyle: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),

          // 🔹 Cards look (for dashboards, tiles, etc.)
          cardTheme: CardThemeData(
            color: kCardColor,
            elevation: 2,
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),

          // 🔹 Buttons (accent pill style)
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: kAccentColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.white.withOpacity(0.18)),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // 🔹 TextFields (dark, clean)
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF020617),
            hintStyle: const TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 13,
            ),
            labelStyle: const TextStyle(
              color: kMutedColor,
              fontSize: 13,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF1F2937)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: kAccentColor, width: 1.4),
            ),
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),

          // 🔹 Typography similar vibe to AccountingDashboard
          textTheme: const TextTheme(
            headlineSmall: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            titleLarge: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            titleMedium: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            bodyMedium: TextStyle(
              fontSize: 14,
              color: kMutedColor,
            ),
            bodySmall: TextStyle(
              fontSize: 12,
              color: kMutedColor,
            ),
          ),

          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: kAccentColor,
            foregroundColor: Colors.white,
          ),

          useMaterial3: false,
        ),
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Not logged in
        if (!authSnap.hasData || authSnap.data == null) {
          return const LoginScreen();
        }

        final user = authSnap.data!;
        final entStream = FirebaseFirestore.instance
            .collection('enterprises')
            .doc(user.uid)
            .snapshots();

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: entStream,
          builder: (context, entSnap) {
            if (entSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            // No enterprise profile → show Udyam form
            if (!entSnap.hasData || !entSnap.data!.exists) {
              return const UdyamForm();
            }

            // Everything ready → go home
            return const HomeScreen();
          },
        );
      },
    );
  }
}
