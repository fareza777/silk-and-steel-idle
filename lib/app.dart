import 'package:flutter/material.dart';

/// Root widget. Screens are wired in later milestones.
class SilkAndSteelApp extends StatelessWidget {
  const SilkAndSteelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Silk & Steel',
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Center(child: Text('Silk & Steel'))),
    );
  }
}
