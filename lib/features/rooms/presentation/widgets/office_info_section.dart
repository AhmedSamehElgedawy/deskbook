import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../cubit/office_info_cubit.dart';
import '../open_office_in_maps.dart';
import '../pages/office_map_page.dart';
import 'room_image.dart';

class OfficeInfoSection extends StatelessWidget {
  const OfficeInfoSection({
    super.key,
    this.showHours = true,
    this.showMapActions = true,
    this.showCover = true,
  });

  final bool showHours;

  final bool showMapActions;

  final bool showCover;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BlocBuilder<OfficeInfoCubit, OfficeInfoState>(
      builder: (context, state) {
        switch (state.status) {
          case OfficeInfoStatus.loading:
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          case OfficeInfoStatus.failure:
            return Row(
              children: [
                Expanded(
                  child: Text(
                    state.errorMessage ?? 'Office details unavailable',
                  ),
                ),
                TextButton(
                  onPressed: context.read<OfficeInfoCubit>().retry,
                  child: const Text('Retry'),
                ),
              ],
            );
          case OfficeInfoStatus.success:
            final office = state.office!;
            final muted = text.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showCover && office.coverImage != null) ...[
                  RoomImage(
                    imageBase64: office.coverImage,
                    width: double.infinity,
                    height: 140,
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  office.name,
                  style: text.titleLarge?.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 2),
                Text(office.address, style: muted),
                if (showHours) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Open ${formatMinutes(office.openingMinutes)} - '
                    '${formatMinutes(office.closingMinutes)} (your device\'s time)',
                    style: text.bodySmall?.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
                if (showMapActions && office.hasLocation) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => OfficeMapPage(office: office),
                          ),
                        ),
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('View on map'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            openOfficeInGoogleMaps(context, office.position!),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Google Maps'),
                      ),
                    ],
                  ),
                ],
              ],
            );
        }
      },
    );
  }
}
