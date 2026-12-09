import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/deskbook_loader.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/format/time_format.dart';
import '../../../../core/location/geo_position.dart';
import '../../../../core/location/place_search.dart';
import '../../../offices/domain/office_policy.dart';
import '../../../offices/domain/usecases/delete_listing.dart';
import '../../../rooms/domain/entities/office.dart';
import '../../../rooms/presentation/widgets/room_image.dart';
import '../cubit/office_form_cubit.dart';
import '../widgets/delete_button.dart';
import 'office_map_picker_page.dart';

class OfficeFormPage extends StatelessWidget {
  const OfficeFormPage({super.key, required this.ownerId, this.existing});

  final String ownerId;
  final Office? existing;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OfficeFormCubit>()..start(existing),
      child: _OfficeForm(ownerId: ownerId, existing: existing),
    );
  }
}

class _OfficeForm extends StatefulWidget {
  const _OfficeForm({required this.ownerId, this.existing});

  final String ownerId;
  final Office? existing;

  @override
  State<_OfficeForm> createState() => _OfficeFormState();
}

class _OfficeFormState extends State<_OfficeForm> {
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _city;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _address = TextEditingController(text: widget.existing?.address ?? '');
    _city = TextEditingController(text: widget.existing?.city ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _choosePin(GeoPosition? current) async {
    final cubit = context.read<OfficeFormCubit>();
    final picked = await Navigator.of(context).push<GeoPosition>(
      MaterialPageRoute(builder: (_) => OfficeMapPickerPage(initial: current)),
    );
    if (picked == null) return;
    cubit.setPin(picked);
    await _fillFromPin(picked);
  }

  int _lookupId = 0;

  GeoPosition? _lastPin;

  bool _lookingUp = false;

  String? _lookupNote;

  Future<void> _fillFromPin(GeoPosition pin, {bool clear = true}) async {
    final id = ++_lookupId;
    _lastPin = pin;
    if (clear) {
      _address.clear();
      _city.clear();
    }
    setState(() {
      _lookingUp = true;
      _lookupNote = null;
    });
    final result = await sl<PlaceSearchService>().reverse(pin);
    if (!mounted || id != _lookupId) return;
    const notFound =
        'The pin is set, but its address could not be found. Type the location yourself.';
    String? note;
    result.when<void>(
      onSuccess: (place) {
        if (place == null) {
          note = notFound;
          return;
        }
        if (_address.text.trim().isEmpty) {
          _address.text = _clip(place.name, OfficePolicy.maxAddress);
        }
        final city = place.city;
        if (city != null && _city.text.trim().isEmpty) {
          _city.text = _clip(city, OfficePolicy.maxCity);
        }
      },
      onFailure: (failure) {
        if (kDebugMode) debugPrint('Address lookup failed: ${failure.message}');
        note = '$notFound (${failure.message})';
      },
    );
    setState(() {
      _lookingUp = false;
      _lookupNote = note;
    });
  }

  static String _clip(String text, int max) =>
      text.length <= max ? text : text.substring(0, max).trimRight();

  String _addressToSave(GeoPosition? pin) {
    final typed = _address.text.trim();
    if (typed.isNotEmpty || pin == null) return typed;
    return 'Pin: ${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)}';
  }

  Future<void> _pickTime(int current, void Function(int) onPicked) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) onPicked(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final editing = existing != null;
    final cubit = context.read<OfficeFormCubit>();
    final form = BlocConsumer<OfficeFormCubit, OfficeFormState>(
      listenWhen: (_, current) => current.saved,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) => AppScaffold(
        appBar: AppBar(title: Text(editing ? 'Edit office' : 'Add office')),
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
              textCapitalization: TextCapitalization.words,
              maxLength: OfficePolicy.maxName,
              label: 'Name',
            ),
            const SizedBox(height: 8),
            AppTextField(
              controller: _address,
              textCapitalization: TextCapitalization.sentences,
              maxLength: OfficePolicy.maxAddress,
              label: 'Location',
              decoration: const InputDecoration(
                helperText: 'Type the address, or choose it on the map below',
              ),
            ),
            const SizedBox(height: 8),
            AppTextField(
              controller: _city,
              textCapitalization: TextCapitalization.words,
              maxLength: OfficePolicy.maxCity,
              label: 'City (optional)',
              decoration: const InputDecoration(
                helperText: 'Users can filter rooms by city',
              ),
            ),
            const SizedBox(height: 8),
            _MapPinField(
              pin: state.pin,
              onChoose: () => _choosePin(state.pin),
              onClear: () {
                _lookupId++;
                setState(() {
                  _lookingUp = false;
                  _lookupNote = null;
                });
                cubit.clearPin();
              },
            ),
            if (_lookingUp)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Finding the address of the pin...',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else if (_lookupNote != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ErrorText(_lookupNote!),
                    if (_lastPin != null)
                      TextButton.icon(
                        onPressed: () => _fillFromPin(_lastPin!, clear: false),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _TimeField(
                    label: 'Opens',
                    minutes: state.openingMinutes,
                    onTap: () =>
                        _pickTime(state.openingMinutes, cubit.setOpening),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TimeField(
                    label: 'Closes',
                    minutes: state.closingMinutes,
                    onTap: () =>
                        _pickTime(state.closingMinutes, cubit.setClosing),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Existing bookings are not changed. Times are shown in your device's time.",
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _CoverSection(state: state, cubit: cubit),
            const SizedBox(height: 16),
            if (state.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ErrorText(state.errorMessage!),
                    if (kDebugMode && state.errorMessage == 'Not allowed')
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Debug note: the server refused this save. Your Firebase project '
                          'probably has older Firestore rules than firebase/firestore.rules '
                          '(they must allow city, lat, lng and cover_base64). Deploy them with: '
                          'firebase deploy --only firestore:rules',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
            FilledButton(
              onPressed: state.isSubmitting || state.isPickingCover
                  ? null
                  : () => cubit.submit(
                      existing: widget.existing,
                      ownerId: widget.ownerId,
                      name: _name.text,
                      address: _addressToSave(state.pin),
                      city: _city.text,
                    ),
              child: state.isSubmitting
                  ? const ButtonSpinner()
                  : Text(editing ? 'Save changes' : 'Add office'),
            ),
            if (existing != null)
              DeleteButton(
                label: 'Delete office',
                dialogTitle: 'Delete this office?',
                dialogMessage:
                    'The office and all its rooms will be removed for everyone. '
                    'This cannot be undone.',
                name: existing.name,
                detail: existing.address,
                enabled: !state.isSubmitting && !state.isPickingCover,
              ),
          ],
        ),
      ),
    );
    if (existing == null) return form;
    return DeleteScope(
      onDelete: () => sl<DeleteOffice>()(existing),
      child: form,
    );
  }
}

class _CoverSection extends StatelessWidget {
  const _CoverSection({required this.state, required this.cubit});

  final OfficeFormState state;
  final OfficeFormCubit cubit;

  @override
  Widget build(BuildContext context) {
    final busy = state.isPickingCover || state.isSubmitting;
    final image = state.coverImage;
    final hasImage = image != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Cover picture (optional)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            Text(
              hasImage ? '1 / 1' : '0 / 1',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 160,
          width: double.infinity,
          child: state.isPickingCover
              ? const LoadingView(height: 90)
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    RoomImage(
                      imageBase64: image,
                      width: double.infinity,
                      height: 160,
                    ),
                    if (hasImage)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton.filled(
                          tooltip: 'Remove cover picture',
                          iconSize: 16,
                          visualDensity: VisualDensity.compact,
                          onPressed: busy ? null : cubit.removeCover,
                          icon: const Icon(Icons.close),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: busy ? null : cubit.pickCover,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(hasImage ? 'Change cover picture' : 'Add cover picture'),
        ),
        if (state.coverError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ErrorText(state.coverError!),
          ),
        const SizedBox(height: 4),
        Text(
          'Shown on the office card and the office info. The picture is resized to 600 px wide '
          'and must stay under about 140 KB.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _MapPinField extends StatelessWidget {
  const _MapPinField({
    required this.pin,
    required this.onChoose,
    required this.onClear,
  });

  final GeoPosition? pin;
  final VoidCallback onChoose;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final position = pin;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: onChoose,
          icon: const Icon(Icons.map_outlined),
          label: Text(
            position == null
                ? 'Choose location on map'
                : 'Change location on map',
          ),
        ),
        if (position != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pin: ${position.latitude.toStringAsFixed(5)}, '
                  '${position.longitude.toStringAsFixed(5)}',
                  style: text.bodySmall,
                ),
              ),
              TextButton(onPressed: onClear, child: const Text('Remove pin')),
            ],
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Optional. Pick the point on the map instead of typing the address. With a pin, '
              'users can see the office on a map and find offices near them.',
              style: text.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.minutes,
    required this.onTap,
  });

  final String label;
  final int minutes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: label,
      child: InkWell(
        onTap: onTap,
        child: InputDecorator(
          decoration: const InputDecoration(suffixIcon: Icon(Icons.schedule)),
          child: Text(formatMinutes(minutes)),
        ),
      ),
    );
  }
}
