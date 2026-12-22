import 'package:flutter/material.dart';

void main() {
  runApp(const TatluApp());
}

class TatluApp extends StatelessWidget {
  const TatluApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تَتْلُو',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF10545A),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: TatluHomePage(),
      ),
    );
  }
}

class TatluHomePage extends StatelessWidget {
  const TatluHomePage({super.key});

  static const Color deepTeal = Color(0xFF092C35);
  static const Color gold = Color(0xFFD5B77C);
  static const Color ivory = Color(0xFFFAF7EF);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: deepTeal,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text(
              'تَتْلُو',
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w800,
                color: gold,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'فَيَطْمَئِنُّ قَلْبُكَ',
              style: TextStyle(
                fontSize: 20,
                color: ivory,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
