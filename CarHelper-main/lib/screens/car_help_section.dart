import 'package:flutter/material.dart';

class CarHelpSection extends StatelessWidget {
  const CarHelpSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        '  Помощь на дороге',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }
}