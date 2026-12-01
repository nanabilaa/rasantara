import 'package:flutter/material.dart';
import '../core/theme.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          // Ganti dengan logo asli: Image.asset('assets/logo.png')
          child: const Icon(Icons.restaurant, size: 38, color: AppColors.primary),
        ),
        const SizedBox(height: 12),
        const Text(
          'Rasantara',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const Text(
          'Arsip Rasa Nusantara',
          style: TextStyle(color: AppColors.muted),
        ),
      ],
    );
  }
}