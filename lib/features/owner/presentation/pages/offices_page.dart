import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format/time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';
import '../../../rooms/domain/entities/office.dart';
import '../../../rooms/presentation/widgets/message_view.dart';
import '../../../rooms/presentation/widgets/room_image.dart';
import '../cubit/owner_offices_cubit.dart';
import '../reload_owner_data.dart';
import 'office_form_page.dart';

class OfficesPage extends StatelessWidget {
  const OfficesPage({super.key});

  Future<void> _openForm(BuildContext context, {Office? existing}) async {
    final ownerId = context.read<OwnerOfficesCubit>().ownerId;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OfficeFormPage(ownerId: ownerId, existing: existing),
      ),
    );
    if (saved == true && context.mounted) reloadOwnerData(context);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OwnerOfficesCubit>();
    final text = Theme.of(context).textTheme;
    return BlocBuilder<OwnerOfficesCubit, OwnerOfficesState>(
      builder: (context, state) {
        switch (state.status) {
          case OwnerOfficesStatus.loading:
            return const LoadingView(message: 'Loading your offices');
          case OwnerOfficesStatus.failure:
            return MessageView(
              icon: Icons.cloud_off,
              message: state.errorMessage ?? 'Something went wrong',
              actionLabel: 'Retry',
              onAction: cubit.load,
            );
          case OwnerOfficesStatus.success:
            if (state.offices.isEmpty) {
              return MessageView(
                icon: Icons.apartment,
                message: 'Add your first office',
                actionLabel: 'Add office',
                onAction: () => _openForm(context),
              );
            }
            return Stack(
              children: [
                RefreshIndicator(
                  onRefresh: () => cubit.load(forceServer: true),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 88),
                    itemCount: state.offices.length,
                    itemBuilder: (context, index) {
                      final office = state.offices[index];
                      return AppCard(
                        onTap: () => _openForm(context, existing: office),
                        child: Row(
                          children: [
                            if (office.coverImage != null)
                              RoomImage(
                                imageBase64: office.coverImage,
                                width: 72,
                                height: 72,
                                cacheWidth: 216,
                              )
                            else
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.core,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.apartment,
                                  color: AppColors.onPrimaryContainer,
                                ),
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    office.name,
                                    style: text.titleLarge?.copyWith(
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    office.address,
                                    style: text.bodyMedium?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${formatMinutes(office.openingMinutes)} - '
                                    '${formatMinutes(office.closingMinutes)}',
                                    style: text.bodySmall?.copyWith(
                                      color: AppColors.tertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.edit_outlined,
                              color: AppColors.tertiary,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: FloatingActionButton.extended(
                    heroTag: null,
                    onPressed: () => _openForm(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add office'),
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}
