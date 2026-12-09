import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';

import '../../../../core/di/injection_container.dart';
import '../../../rooms/domain/entities/office.dart';
import '../../../rooms/domain/entities/room.dart';
import '../../../rooms/domain/room_image_policy.dart';
import '../../../offices/domain/usecases/delete_listing.dart';
import '../../../rooms/domain/room_price.dart';
import '../../../rooms/presentation/room_type_label.dart';
import '../../../rooms/presentation/widgets/room_image.dart';
import '../../../rooms/presentation/widgets/room_image_gallery.dart';
import '../cubit/room_form_cubit.dart';
import '../widgets/add_office_first_view.dart';
import '../widgets/delete_button.dart';

class RoomFormPage extends StatelessWidget {
  const RoomFormPage({
    super.key,
    required this.offices,
    required this.ownerId,
    this.existing,
  });

  final List<Office> offices;
  final String ownerId;
  final Room? existing;

  @override
  Widget build(BuildContext context) {
    if (offices.isEmpty) {
      return AppScaffold(
        appBar: AppBar(title: const Text('Add room')),
        body: AddOfficeFirstView(
          ownerId: ownerId,
          onAdded: () => Navigator.of(context).pop(true),
        ),
      );
    }
    return BlocProvider(
      create: (_) => sl<RoomFormCubit>()..start(existing?.images ?? const []),
      child: _RoomForm(offices: offices, existing: existing),
    );
  }
}

class _RoomForm extends StatefulWidget {
  const _RoomForm({required this.offices, this.existing});

  final List<Office> offices;
  final Room? existing;

  @override
  State<_RoomForm> createState() => _RoomFormState();
}

class _RoomFormState extends State<_RoomForm> {
  late final TextEditingController _name;
  late final TextEditingController _capacity;
  late final TextEditingController _amenities;
  late final TextEditingController _price;
  late RoomType _type;
  late bool _isActive;
  late String _officeId;

  @override
  void initState() {
    super.initState();
    final room = widget.existing;
    _name = TextEditingController(text: room?.name ?? '');
    _capacity = TextEditingController(
      text: room == null ? '1' : '${room.capacity}',
    );
    _amenities = TextEditingController(text: room?.amenities.join(', ') ?? '');
    _price = TextEditingController(text: room?.pricePerHour?.toString() ?? '');
    _type = room?.type ?? RoomType.desk;
    _isActive = room?.isActive ?? true;
    _officeId = room?.officeId ?? widget.offices.first.id;
  }

  @override
  void dispose() {
    _name.dispose();
    _capacity.dispose();
    _amenities.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final editing = existing != null;
    final form = BlocConsumer<RoomFormCubit, RoomFormState>(
      listenWhen: (_, current) => current.saved,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) => AppScaffold(
        appBar: AppBar(title: Text(editing ? 'Edit room' : 'Add room')),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            AppTextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              label: 'Room name',
            ),
            const SizedBox(height: 16),
            SegmentedButton<RoomType>(
              segments: const [
                ButtonSegment(value: RoomType.desk, label: Text('Desk')),
                ButtonSegment(
                  value: RoomType.meetingRoom,
                  label: Text('Meeting room'),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              label: 'Capacity',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _amenities,
              label: 'Amenities (comma separated)',
              decoration: const InputDecoration(
                hintText: 'wifi, monitor, projector',
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _price,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              label: 'Price per hour (${RoomPrice.currency})',
              decoration: const InputDecoration(
                helperText:
                    'Whole numbers, ${RoomPrice.minPerHour} to ${RoomPrice.maxPerHour}.',
              ),
            ),
            const SizedBox(height: 16),
            const _ImageSection(),
            const SizedBox(height: 16),
            if (editing)
              Text(
                'Office: ${widget.offices.where((o) => o.id == _officeId).map((o) => o.name).firstOrNull ?? _officeId}',
              )
            else
              LabeledField(
                label: 'Office',
                child: InputDecorator(
                  decoration: const InputDecoration(),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _officeId,
                      isExpanded: true,
                      isDense: true,
                      items: [
                        for (final office in widget.offices)
                          DropdownMenuItem(
                            value: office.id,
                            child: Text(office.name),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _officeId = value);
                      },
                    ),
                  ),
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active (can be booked)'),
              value: _isActive,
              onChanged: (value) => setState(() => _isActive = value),
            ),
            if (state.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ErrorText(state.errorMessage!),
              ),
            FilledButton(
              onPressed: state.isSubmitting || state.isPickingImage
                  ? null
                  : () => context.read<RoomFormCubit>().submit(
                      existing: widget.existing,
                      officeId: _officeId,
                      name: _name.text,
                      type: _type,
                      capacityText: _capacity.text,
                      amenitiesText: _amenities.text,
                      priceText: _price.text,
                      isActive: _isActive,
                    ),
              child: state.isSubmitting
                  ? const ButtonSpinner()
                  : Text(editing ? 'Save changes' : 'Add room'),
            ),
            if (existing != null)
              DeleteButton(
                label: 'Delete room',
                dialogTitle: 'Delete this room?',
                dialogMessage: 'The room will be removed for everyone. This cannot be undone.',
                name: existing.name,
                detail: [
                  roomTypeLabel(existing.type),
                  widget.offices
                      .where((o) => o.id == existing.officeId)
                      .map((o) => o.name)
                      .firstOrNull,
                ].whereType<String>().join(' · '),
                enabled: !state.isSubmitting && !state.isPickingImage,
              ),
          ],
        ),
      ),
    );
    if (existing == null) return form;
    return DeleteScope(onDelete: () => sl<DeleteRoom>()(existing), child: form);
  }
}

class _ImageSection extends StatelessWidget {
  const _ImageSection();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RoomFormCubit>();
    return BlocBuilder<RoomFormCubit, RoomFormState>(
      builder: (context, state) {
        final busy = state.isPickingImage || state.isSubmitting;
        final images = state.images;
        final free = RoomImagePolicy.maxImages - images.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pictures (optional)',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text(
                  '${images.length} / ${RoomImagePolicy.maxImages}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 160,
              width: double.infinity,
              child: state.isPickingImage
                  ? const LoadingView(height: 90)
                  : RoomImageGallery(images: images, height: 160),
            ),
            if (images.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ReorderableListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  onReorderItem: busy
                      ? (oldIndex, newIndex) {}
                      : cubit.reorderImage,
                  itemBuilder: (context, index) => _Thumbnail(
                    key: ObjectKey(images[index]),
                    image: images[index],
                    index: index,
                    enabled: !busy,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: busy || free <= 0 ? null : cubit.pickImages,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                free <= 0
                    ? 'Maximum of ${RoomImagePolicy.maxImages} pictures'
                    : images.isEmpty
                    ? 'Add pictures'
                    : 'Add more pictures ($free left)',
              ),
            ),
            if (state.imageError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ErrorText(state.imageError!),
              ),
            const SizedBox(height: 4),
            Text(
              'You can choose several pictures at once. Each is resized to 600 px wide and must '
              'stay under about 140 KB; all pictures together must stay under about 900 KB. '
              'The first picture is the cover: long-press a picture and drag it to change the order.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    super.key,
    required this.image,
    required this.index,
    required this.enabled,
  });

  final String image;
  final int index;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RoomFormCubit>();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SizedBox(
        width: 96,
        height: 96,
        child: Stack(
          children: [
            RoomImage(
              imageBase64: image,
              width: 96,
              height: 96,
              cacheWidth: 288,
            ),
            if (index == 0)
              Positioned(
                left: 4,
                bottom: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      'Cover',
                      style: TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton.filled(
                tooltip: 'Remove picture',
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                onPressed: enabled ? () => cubit.removeImageAt(index) : null,
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
