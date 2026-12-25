import 'package:flutter/material.dart';
import 'panels.dart';
import 'start_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    c.forward().then((_) {
      if (!mounted) return;
      Navigator.pushReplacement(context, PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const StartScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a,
            child: ScaleTransition(scale: Tween(begin: 1.08, end: 1.0).animate(a), child: child)),
      ));
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = CurvedAnimation(parent: c, curve: const Interval(0, .6, curve: Curves.elasticOut));
    final text = CurvedAnimation(parent: c, curve: const Interval(.35, .7, curve: Curves.easeOut));
    return Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ScaleTransition(scale: icon, child: RotationTransition(
        turns: Tween(begin: -.25, end: 0.0).animate(icon),
        child: Container(
          width: 110, height: 110,
          decoration: BoxDecoration(color: blue, borderRadius: BorderRadius.circular(32),
              boxShadow: const [BoxShadow(color: Color(0x552F3BE0), blurRadius: 30, offset: Offset(0, 12))]),
          child: const Icon(Icons.view_in_ar, color: Colors.white, size: 60),
        ),
      )),
      const SizedBox(height: 24),
      FadeTransition(opacity: text, child: SlideTransition(
        position: Tween(begin: const Offset(0, .5), end: Offset.zero).animate(text),
        child: const Column(children: [
          Text('Уют', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800)),
          Text('Ваша комната в 3D', style: TextStyle(color: Colors.black45)),
        ]),
      )),
    ])));
  }
}
