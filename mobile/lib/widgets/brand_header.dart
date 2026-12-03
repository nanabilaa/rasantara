import 'package:flutter/material.dart';
import '../core/theme.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/images/logo.png',
          height: 56,
          // Kalau logo belum ditaruh / belum didaftarkan, tampil ikon cadangan.
          errorBuilder: (_, __, ___) => const Icon(
            Icons.restaurant,
            size: 48,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Jurnal Kuliner Nusantara',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }
}