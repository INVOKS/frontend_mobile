import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../inventory/models/inventory_item.dart';
import 'rank_badge.dart';

class FavoriteItemCard extends StatelessWidget {
  const FavoriteItemCard({
    super.key,
    required this.item,
    this.rank,
  });

  final InventoryItem item;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final img = item.effectiveImage;
    final categoryName = item.category?.name ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (rank != null) ...[
            RankBadge(rank: rank!),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Container(
              height: 78,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24000000),
                    blurRadius: 9,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: img.isEmpty
                        ? const _ItemImagePlaceholder()
                        : item.isNetworkImage
                            ? Image.network(
                                img,
                                width: 64,
                                height: 58,
                                fit: BoxFit.cover,
                                semanticLabel: item.name,
                                errorBuilder: (context, error, stackTrace) =>
                                    const _ItemImagePlaceholder(),
                              )
                            : Image.asset(
                                img,
                                width: 64,
                                height: 58,
                                fit: BoxFit.cover,
                                semanticLabel: item.name,
                                errorBuilder: (context, error, stackTrace) =>
                                    const _ItemImagePlaceholder(),
                              ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: categoryName.isNotEmpty ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (categoryName.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemImagePlaceholder extends StatelessWidget {
  const _ItemImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 58,
      color: AppColors.imagePlaceholder,
      alignment: Alignment.center,
      child: const Icon(
        Icons.inventory_2_outlined,
        color: AppColors.primary,
        size: 25,
      ),
    );
  }
}
