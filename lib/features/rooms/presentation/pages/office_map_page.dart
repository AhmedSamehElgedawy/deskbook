import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_map.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../domain/entities/office.dart';
import '../open_office_in_maps.dart';

class OfficeMapPage extends StatelessWidget {
  const OfficeMapPage({super.key, required this.office});

  final Office office;

  @override
  Widget build(BuildContext context) {
    final position = office.position;
    if (position == null) {
      return AppScaffold(
        appBar: AppBar(title: Text(office.name)),
        body: Center(
          child: Text(
            'This office has no location yet',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }
    final text = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: AppMap(center: position, zoom: 16, pin: position),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.outline),
                        boxShadow: AppShadows.level1,
                      ),
                      child: IconButton(
                        tooltip: 'Back',
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(AppRadius.core),
                          border: Border.all(color: AppColors.outline),
                          boxShadow: AppShadows.level1,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                office.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleMedium,
                              ),
                              if (office.address.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  office.address,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppBottomBar(
          child: FilledButton.icon(
            onPressed: () => openOfficeInGoogleMaps(context, position),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Open in Google Maps'),
          ),
        ),
      ),
    );
  }
}
