import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../bookings/presentation/pages/book_room_page.dart';
import '../../domain/entities/room.dart';
import '../../domain/room_price.dart';
import '../cubit/office_info_cubit.dart';
import '../room_type_label.dart';
import '../widgets/office_info_section.dart';
import '../widgets/room_image_gallery.dart';
import '../widgets/room_image_viewer.dart';

class RoomDetailsPage extends StatelessWidget {
  const RoomDetailsPage({super.key, required this.room});

  final Room room;

  Future<void> _book(BuildContext context) async {
    final booked = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => BookRoomPage(room: room)));
    if (booked == true && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BlocProvider(
      create: (_) => sl<OfficeInfoCubit>()..load(room.officeId),
      child: AppScaffold(
        appBar: AppBar(title: Text(room.name)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            RoomImageFrame(
              child: RoomImageGallery(
                images: room.images,
                height: 200,
                cacheWidth: 1080,
                onTap: (index) => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RoomImageViewer(
                      images: room.images,
                      initialIndex: index,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    room.name,
                    style: text.headlineMedium?.copyWith(
                      fontSize: 28,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: room.isActive
                      ? const StatusPill('Available')
                      : const StatusPill('Unavailable', kind: PillKind.danger),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${roomTypeLabel(room.type)} · up to ${room.capacity} people',
              style: text.bodyLarge?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            if (room.pricePerHour != null) ...[
              const SizedBox(height: 8),
              _PriceLine(pricePerHour: room.pricePerHour!),
            ],
            const SizedBox(height: 24),
            const SectionLabel('Amenities'),
            const SizedBox(height: 10),
            if (room.amenities.isEmpty)
              Text(
                'No amenities listed',
                style: text.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final a in room.amenities) _AmenityChip(a)],
              ),
            const SizedBox(height: 20),
            AppCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OFFICE',
                    style: text.labelMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const OfficeInfoSection(),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppBottomBar(
          child: Builder(
            builder: (context) => FilledButton(
              onPressed: () => _book(context),
              child: const Text('Book this room'),
            ),
          ),
        ),
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  const _PriceLine({required this.pricePerHour});

  final int pricePerHour;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final big = text.headlineSmall?.copyWith(
      color: AppColors.primary,
      fontSize: 24,
      fontWeight: FontWeight.w700,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$pricePerHour ${RoomPrice.currency}', style: big),
          TextSpan(
            text: ' / hour',
            style: text.titleSmall?.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _AmenityChip extends StatelessWidget {
  const _AmenityChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.core - 4),
        border: Border.all(color: AppColors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: AppColors.onSurfaceVariant),
        ),
      ),
    );
  }
}
