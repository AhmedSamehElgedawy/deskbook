import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../../rooms/domain/room_price.dart';
import '../../../rooms/presentation/room_type_label.dart';
import '../../../rooms/presentation/widgets/message_view.dart';
import '../../../rooms/presentation/widgets/room_cover.dart';
import '../cubit/owner_rooms_cubit.dart';
import '../cubit/owner_rooms_state.dart';
import '../reload_owner_data.dart';
import '../widgets/add_office_first_view.dart';
import 'room_form_page.dart';

class OwnerRoomsPage extends StatelessWidget {
  const OwnerRoomsPage({super.key});

  Future<void> _openForm(BuildContext context, {Room? existing}) async {
    final cubit = context.read<OwnerRoomsCubit>();
    final offices = cubit.state.offices;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RoomFormPage(
          offices: offices,
          ownerId: cubit.ownerId,
          existing: existing,
        ),
      ),
    );
    if (saved == true) cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OwnerRoomsCubit>();
    final text = Theme.of(context).textTheme;
    return BlocConsumer<OwnerRoomsCubit, OwnerRoomsState>(
      listenWhen: (_, current) => current.actionError != null,
      listener: (context, state) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.actionError!))),
      builder: (context, state) {
        switch (state.status) {
          case OwnerRoomsStatus.loading:
            return const LoadingView(message: 'Loading your rooms');
          case OwnerRoomsStatus.failure:
            return MessageView(
              icon: Icons.cloud_off,
              message: state.errorMessage ?? 'Something went wrong',
              actionLabel: 'Retry',
              onAction: cubit.load,
            );
          case OwnerRoomsStatus.success:
            if (state.offices.isEmpty) {
              return AddOfficeFirstView(
                ownerId: cubit.ownerId,
                onAdded: () => reloadOwnerData(context),
              );
            }
            return Stack(
              children: [
                state.rooms.isEmpty
                    ? const MessageView(
                        icon: Icons.door_front_door_outlined,
                        message: 'No rooms yet. Tap "Add room" to create one.',
                      )
                    : RefreshIndicator(
                        onRefresh: () => cubit.load(forceServer: true),
                        child: ListView.builder(
                          padding: const EdgeInsets.only(top: 4, bottom: 88),
                          itemCount: state.rooms.length,
                          itemBuilder: (context, index) {
                            final room = state.rooms[index];
                            return AppCard(
                              onTap: () => _openForm(context, existing: room),
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  RoomCover(
                                    images: room.images,
                                    size: 64,
                                    cacheWidth: 192,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          room.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.titleLarge?.copyWith(
                                            fontSize: 18,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          [
                                            '${roomTypeLabel(room.type)} · up to ${room.capacity}',
                                            cubit.officeName(room.officeId),
                                            if (room.pricePerHour != null)
                                              RoomPrice.hourLabel(
                                                room.pricePerHour!,
                                              ),
                                          ].join(' · '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.bodyMedium?.copyWith(
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        room.isActive
                                            ? const StatusPill('Active')
                                            : const StatusPill(
                                                'Inactive',
                                                kind: PillKind.neutral,
                                              ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: room.isActive,
                                    onChanged: (value) =>
                                        cubit.setActive(room, value),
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
                    label: const Text('Add room'),
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}
