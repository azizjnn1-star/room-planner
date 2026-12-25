import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/repository.dart';
import 'presentation/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(
    overrides: [repositoryProvider.overrideWithValue(RoomRepository(prefs))],
    child: MaterialApp(
      title: 'Планировщик комнат',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2563EB),
        scaffoldBackgroundColor: const Color(0xFFF4F2EF),
        chipTheme: const ChipThemeData(shape: StadiumBorder(), side: BorderSide.none,
            backgroundColor: Colors.white, selectedColor: Color(0xFFDFE1FC)),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)))),
        inputDecorationTheme: InputDecorationTheme(filled: true, border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
      ),
      home: const SplashScreen(),
    ),
  ));
}
