import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/location/geo_position.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/location/place_search.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_map.dart';
import '../../../../core/widgets/app_widgets.dart';

class OfficeMapPickerPage extends StatefulWidget {
  const OfficeMapPickerPage({super.key, this.initial});

  final GeoPosition? initial;

  static const GeoPosition defaultCenter = GeoPosition(30.0444, 31.2357);

  @override
  State<OfficeMapPickerPage> createState() => _OfficeMapPickerPageState();
}

class _OfficeMapPickerPageState extends State<OfficeMapPickerPage> {
  final MapController _map = MapController();
  final TextEditingController _query = TextEditingController();
  GeoPosition? _pin;
  Timer? _debounce;

  int _searchId = 0;
  static const _suggestionLimit = 5;
  static const _allLimit = 15;
  bool _locating = false;
  bool _searching = false;
  List<PlaceResult> _results = const [];
  String? _message;

  @override
  void initState() {
    super.initState();
    _pin = widget.initial;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _map.dispose();
    _query.dispose();
    super.dispose();
  }

  void _placePin(GeoPosition position, {double? zoom}) {
    _debounce?.cancel();
    _searchId++;
    setState(() {
      _pin = position;
      _searching = false;
      _message = null;
      _results = const [];
    });
    if (zoom != null) {
      _map.move(LatLng(position.latitude, position.longitude), zoom);
    }
  }

  Future<void> _useMyLocation() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _locating = true;
      _message = null;
      _results = const [];
    });
    final result = await sl<LocationService>().currentPosition();
    if (!mounted) return;
    result.when<void>(
      onSuccess: (position) {
        if (!AppMap.isInEgypt(position)) {
          setState(() {
            _locating = false;
            _message = 'Your location is outside Egypt. Search for a place or tap the map';
          });
          return;
        }
        setState(() => _locating = false);
        _placePin(position, zoom: 16);
      },
      onFailure: (failure) => setState(() {
        _locating = false;
        _message = failure.message;
      }),
    );
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _searchId++;
    final text = value.trim();
    if (text.length < 2) {
      setState(() {
        _searching = false;
        _results = const [];
        _message = null;
      });
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => _runSearch(text, limit: _suggestionLimit),
    );
  }

  Future<void> _submitSearch() async {
    _debounce?.cancel();
    final text = _query.text.trim();
    if (text.isEmpty) return;
    FocusScope.of(context).unfocus();
    await _runSearch(text, limit: _allLimit, explain: true);
  }

  Future<void> _runSearch(
    String text, {
    required int limit,
    bool explain = false,
  }) async {
    final id = ++_searchId;
    setState(() {
      _searching = true;
      _message = null;
    });
    final result = await sl<PlaceSearchService>().search(text, limit: limit);
    if (!mounted || id != _searchId) return;
    result.when<void>(
      onSuccess: (places) => setState(() {
        _searching = false;
        _results = places;
        if (places.isEmpty && explain) {
          _message = 'No place found in Egypt. Try another name or address';
        }
      }),
      onFailure: (failure) => setState(() {
        _searching = false;
        _results = const [];
        _message = failure.message;
      }),
    );
  }

  void _pickPlace(PlaceResult place) {
    FocusScope.of(context).unfocus();
    _query.text = place.name;
    _placePin(place.position, zoom: 16);
  }

  @override
  Widget build(BuildContext context) {
    final pin = _pin;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: AppMap(
                center: pin ?? OfficeMapPickerPage.defaultCenter,
                zoom: pin == null ? 11 : 16,
                pin: pin,
                controller: _map,
                onTap: (position) {
                  FocusScope.of(context).unfocus();
                  if (!AppMap.isInEgypt(position)) {
                    setState(() {
                      _results = const [];
                      _message = 'Choose a place inside Egypt';
                    });
                    return;
                  }
                  _placePin(position);
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _RoundButton(
                          icon: Icons.arrow_back,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SearchBox(
                            controller: _query,
                            searching: _searching,
                            onChanged: _onQueryChanged,
                            onSubmit: _submitSearch,
                          ),
                        ),
                      ],
                    ),
                    if (_results.isNotEmpty)
                      _ResultsList(results: _results, onPick: _pickPlace)
                    else if (_message != null)
                      _MessageCard(message: _message!),
                  ],
                ),
              ),
            ),
            if (pin == null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 28,
                child: IgnorePointer(
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(AppRadius.capsule),
                        border: Border.all(color: AppColors.outline),
                        boxShadow: AppShadows.level1,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Text(
                          'Tap the map to place the pin',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: AppBottomBar(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _locating ? null : _useMyLocation,
                  icon: _locating
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  label: const Text('My location'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: pin == null
                      ? null
                      : () => Navigator.of(context).pop(pin),
                  child: const Text('Use this location'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.level1,
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon),
        onPressed: onPressed,
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({
    required this.controller,
    required this.searching,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool searching;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    const noBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.capsule)),
      borderSide: BorderSide.none,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.capsule),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.level1,
      ),
      child: AppTextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        onSubmitted: (_) => onSubmit(),
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          filled: false,
          hintText: 'Search a place or address',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: searching
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: onSubmit,
                ),
          border: noBorder,
          enabledBorder: noBorder,
          focusedBorder: noBorder,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.results, required this.onPick});

  final List<PlaceResult> results;
  final ValueChanged<PlaceResult> onPick;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.core),
          border: Border.all(color: AppColors.outline),
          boxShadow: AppShadows.level1,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.core),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: results.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) => InkWell(
                onTap: () => onPick(results[index]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Icon(Icons.place_outlined, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          results[index].name,
                          textDirection: detectTextDirection(results[index].name),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.core),
          border: Border.all(color: AppColors.outline),
          boxShadow: AppShadows.level1,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ErrorText(message),
        ),
      ),
    );
  }
}
