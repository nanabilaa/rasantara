import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/food_log.dart';

class FoodLogCard extends StatelessWidget {
  const FoodLogCard({super.key, required this.log});

  final FoodLog log;

  @override
  Widget build(BuildContext context) {
    final token = context.read<ApiClient>().token;
    final initial =
        log.authorName.isNotEmpty ? log.authorName[0].toUpperCase() : '?';

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.field,
                  child: Text(initial,
                      style: const TextStyle(color: AppColors.primary)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(log.authorName,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(
                        '@${log.authorUsername} · ${log.eatenAtLabel}',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (log.photoUrl != null)
            // Foto dilindungi token, jadi header Authorization wajib ikut.
            Image.network(
              log.photoUrl!,
              headers: {if (token != null) 'Authorization': 'Bearer $token'},
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 200,
                color: AppColors.field,
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_outlined,
                    color: AppColors.muted),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.foodName,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
                ),
                if (log.placeName != null && log.placeName!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined,
                          size: 16, color: AppColors.muted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(log.placeName!,
                            style: const TextStyle(color: AppColors.muted)),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                _Stars(rating: log.rating),
                if (log.review != null && log.review!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(log.review!, maxLines: 4, overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star
                : (rating >= i - 0.5 ? Icons.star_half : Icons.star_border),
            size: 18,
            color: Colors.amber,
          ),
        const SizedBox(width: 6),
        Text(rating.toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}