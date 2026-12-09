import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/location/geo_position.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../favourites/presentation/cubit/favourites_cubit.dart';
import '../../../favourites/presentation/cubit/favourites_state.dart';
import '../../domain/entities/room.dart';
import '../../domain/room_price.dart';
import '../room_type_label.dart';
import 'room_cover.dart';

class RoomCard extends StatelessWidget {
  const RoomCard({super.key, required this.room, this.onTap, this.distanceKm});

  final Room room;

  final double? distanceKm;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final details = [
      roomTypeLabel(room.type),
      'up to ${room.capacity}',
      if (room.amenities.isNotEmpty) room.amenities.join(', '),
    ].join(' · ');
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          RoomCover(images: room.images, size: 64, cacheWidth: 192),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge?.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 2),
                Text(
                  details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    room.isActive
                        ? const StatusPill('Available')
                        : const StatusPill(
                            'Unavailable',
                            kind: PillKind.danger,
                          ),
                    if (room.pricePerHour != null)
                      Text(
                        RoomPrice.hourLabel(room.pricePerHour!),
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    if (distanceKm != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.near_me,
                            size: 14,
                            color: AppColors.tertiary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            formatDistanceKm(distanceKm!),
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          BlocBuilder<FavouritesCubit, FavouritesState>(
            builder: (context, state) {
              final isFavourite = state.isFavourite(room.id);
              return IconButton(
                tooltip: isFavourite
                    ? 'Remove from favourites'
                    : 'Add to favourites',
                icon: Icon(
                  isFavourite ? Icons.favorite : Icons.favorite_border,
                  color: isFavourite
                      ? AppColors.primaryBright
                      : AppColors.tertiary,
                ),
                onPressed: () =>
                    context.read<FavouritesCubit>().toggle(room.id),
              );
            },
          ),
        ],
      ),
    );
  }
}
