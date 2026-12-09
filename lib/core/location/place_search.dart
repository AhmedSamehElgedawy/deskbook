import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:geocoding/geocoding.dart' as geo;

import '../error/failures.dart';
import '../result/result.dart';
import 'geo_position.dart';

class PlaceResult extends Equatable {
  const PlaceResult({required this.name, required this.position, this.city});

  final String name;
  final GeoPosition position;

  final String? city;

  @override
  List<Object?> get props => [name, position, city];
}

abstract class PlaceSearchService {
  Future<Result<List<PlaceResult>>> search(String query, {int limit = 5});
  Future<Result<PlaceResult?>> reverse(GeoPosition position);
}

class PhotonPlaceSearch implements PlaceSearchService {
  PhotonPlaceSearch({HttpClient Function()? clientFactory})
    : _clientFactory = clientFactory ?? HttpClient.new;

  final HttpClient Function() _clientFactory;

  static const _host = 'photon.komoot.io';
  static const _userAgent = 'DeskBook/1.0 (com.example.deskbook)';
  static const _timeout = Duration(seconds: 10);
  final Map<String, List<PlaceResult>> _searchCache = {};

  @override
  Future<Result<List<PlaceResult>>> search(
    String query, {
    int limit = 5,
  }) async {
    final text = _cleanQuery(query);
    if (text.isEmpty) return const Success<List<PlaceResult>>([]);
    final key = '$limit:${text.toLowerCase()}';
    final cached = _searchCache[key];
    if (cached != null) return Success<List<PlaceResult>>(cached);

    Result<List<PlaceResult>>? result;
    var first = true;
    for (final variant in _variants(text)) {
      final variantResult = await _firstWithPlaces([
        _photonSearch(variant, limit, _hasArabic(variant)),
        _nominatimSearch(variant, limit, _hasArabic(variant)),
        if (first)
          Future<void>.delayed(
            const Duration(seconds: 2),
          ).then((_) => _nativeSearch(variant, limit)),
      ]);
      first = false;
      result ??= variantResult;
      if (variantResult is Success<List<PlaceResult>> &&
          variantResult.value.isNotEmpty) {
        result = variantResult;
        break;
      }
    }
    result ??= const Success<List<PlaceResult>>([]);
    if (result is Success<List<PlaceResult>> && result.value.isNotEmpty) {
      _searchCache[key] = result.value;
      if (_searchCache.length > 40) {
        _searchCache.remove(_searchCache.keys.first);
      }
    }
    return result;
  }

  static List<String> _variants(String text) {
    final variants = <String>[text];
    void add(String value) {
      final clean = value.trim();
      if (clean.isNotEmpty && !variants.contains(clean)) variants.add(clean);
    }

    if (!_hasArabic(text)) {
      final lower = text
          .toLowerCase()
          .replaceAll(RegExp('[.,\'\u2019-]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      for (final entry in _arabicAreas.entries) {
        if (entry.key.any(lower.contains)) add(entry.value);
      }
      add(
        lower
            .split(' ')
            .where((word) => !_fillerWords.contains(word))
            .join(' '),
      );
    }
    return variants;
  }

  static const Set<String> _fillerWords = {
    'the',
    'district',
    'area',
    'city',
    'neighborhood',
    'neighbourhood',
    'compound',
    'in',
    'of',
    'egypt',
  };

  static const Map<List<String>, String> _arabicAreas = {
    ['5th settlement', 'fifth settlement', '5th district', 'fifth district']:
        '\u0627\u0644\u062a\u062c\u0645\u0639 \u0627\u0644\u062e\u0627\u0645\u0633',
    ['new cairo']:
        '\u0627\u0644\u0642\u0627\u0647\u0631\u0629 \u0627\u0644\u062c\u062f\u064a\u062f\u0629',
    ['maadi']: '\u0627\u0644\u0645\u0639\u0627\u062f\u064a',
    ['zamalek']: '\u0627\u0644\u0632\u0645\u0627\u0644\u0643',
    ['nasr city']: '\u0645\u062f\u064a\u0646\u0629 \u0646\u0635\u0631',
    ['heliopolis', 'masr el gedida', 'misr el gedida']:
        '\u0645\u0635\u0631 \u0627\u0644\u062c\u062f\u064a\u062f\u0629',
    ['dokki', 'duqqa']: '\u0627\u0644\u062f\u0642\u064a',
    ['mohandessin', 'mohandseen', 'mohandiseen']:
        '\u0627\u0644\u0645\u0647\u0646\u062f\u0633\u064a\u0646',
    ['agouza']: '\u0627\u0644\u0639\u062c\u0648\u0632\u0629',
    ['6th of october', 'sixth of october', '6 october', '6th october']:
        '\u0645\u062f\u064a\u0646\u0629 \u0627\u0644\u0633\u0627\u062f\u0633 \u0645\u0646 \u0623\u0643\u062a\u0648\u0628\u0631',
    ['sheikh zayed', 'sheikh zaid']:
        '\u0627\u0644\u0634\u064a\u062e \u0632\u0627\u064a\u062f',
    ['downtown', 'down town', 'wust el balad', 'wasat el balad']:
        '\u0648\u0633\u0637 \u0627\u0644\u0628\u0644\u062f',
    ['shubra']: '\u0634\u0628\u0631\u0627',
    ['rehab', 'el rehab']: '\u0627\u0644\u0631\u062d\u0627\u0628',
    ['madinaty']: '\u0645\u062f\u064a\u0646\u062a\u064a',
    ['obour', 'el obour']:
        '\u0645\u062f\u064a\u0646\u0629 \u0627\u0644\u0639\u0628\u0648\u0631',
    ['giza']: '\u0627\u0644\u062c\u064a\u0632\u0629',
    ['alexandria']:
        '\u0627\u0644\u0625\u0633\u0643\u0646\u062f\u0631\u064a\u0629',
    ['hurghada']: '\u0627\u0644\u063a\u0631\u062f\u0642\u0629',
    ['sharm el sheikh', 'sharm']:
        '\u0634\u0631\u0645 \u0627\u0644\u0634\u064a\u062e',
    ['mansoura']: '\u0627\u0644\u0645\u0646\u0635\u0648\u0631\u0629',
    ['tanta']: '\u0637\u0646\u0637\u0627',
    ['aswan']: '\u0623\u0633\u0648\u0627\u0646',
    ['luxor']: '\u0627\u0644\u0623\u0642\u0635\u0631',
  };

  Future<Result<List<PlaceResult>>> _firstWithPlaces(
    List<Future<Result<List<PlaceResult>>>> lookups,
  ) {
    final done = Completer<Result<List<PlaceResult>>>();
    var pending = lookups.length;
    var answeredEmpty = false;
    Result<List<PlaceResult>>? firstFailure;
    for (final lookup in lookups) {
      lookup.then((result) {
        if (done.isCompleted) return;
        if (result is Success<List<PlaceResult>>) {
          if (result.value.isNotEmpty) {
            done.complete(result);
            return;
          }
          answeredEmpty = true;
        } else {
          firstFailure ??= result;
        }
        if (--pending == 0) {
          done.complete(
            answeredEmpty || firstFailure == null
                ? const Success<List<PlaceResult>>([])
                : firstFailure,
          );
        }
      });
    }
    return done.future;
  }

  Future<Result<List<PlaceResult>>> _photonSearch(
    String text,
    int limit,
    bool arabic,
  ) async {
    try {
      final json = await _get(
        Uri.https(_host, '/api', {
          'q': text,
          'limit': '${limit * 2}',
          'lang': arabic ? 'default' : 'en',
          'bbox': '24.5,21.5,37.5,32.0',
        }),
        language: arabic ? 'ar,en;q=0.8' : 'en',
      ).timeout(_timeout);
      final features = json is Map<String, dynamic> ? json['features'] : null;
      if (features is! List) return const Success<List<PlaceResult>>([]);
      return Success<List<PlaceResult>>([
        for (final feature in features)
          if (feature is Map<String, dynamic> && _isEgypt(feature))
            ?_place(feature),
      ].take(limit).toList());
    } on SocketException {
      return const Fail<List<PlaceResult>>(
        NetworkFailure('Search needs an internet connection'),
      );
    } on TimeoutException {
      return const Fail<List<PlaceResult>>(
        NetworkFailure('Search is taking too long. Try a more specific place'),
      );
    } catch (_) {
      return const Fail<List<PlaceResult>>(
        UnknownFailure('Place search is unavailable right now'),
      );
    }
  }

  Future<Result<List<PlaceResult>>> _nominatimSearch(
    String text,
    int limit,
    bool arabic,
  ) async {
    try {
      final json = await _get(
        Uri.https('nominatim.openstreetmap.org', '/search', {
          'q': text,
          'format': 'jsonv2',
          'limit': '$limit',
          'countrycodes': 'eg',
          'addressdetails': '1',
          'accept-language': arabic ? 'ar,en' : 'en',
        }),
        language: arabic ? 'ar,en;q=0.8' : 'en',
      ).timeout(_timeout);
      if (json is! List) return const Success<List<PlaceResult>>([]);
      final places = <PlaceResult>[];
      for (final item in json) {
        if (item is! Map<String, dynamic>) continue;
        final place = _nominatimPlace(item);
        if (place != null) places.add(place);
      }
      return Success<List<PlaceResult>>(places.take(limit).toList());
    } on SocketException {
      return const Fail<List<PlaceResult>>(
        NetworkFailure('Search needs an internet connection'),
      );
    } on TimeoutException {
      return const Fail<List<PlaceResult>>(
        NetworkFailure('Search is taking too long. Try a more specific place'),
      );
    } catch (_) {
      return const Fail<List<PlaceResult>>(
        UnknownFailure('Place search is unavailable right now'),
      );
    }
  }

  static Future<T> _guardedNative<T>(Future<T> Function() call) {
    final completer = Completer<T>();
    runZonedGuarded(() {
      call().then((value) {
        if (!completer.isCompleted) completer.complete(value);
      }, onError: (Object error, StackTrace stack) {
        if (!completer.isCompleted) completer.completeError(error, stack);
      });
    }, (error, stack) {
      if (!completer.isCompleted) completer.completeError(error, stack);
    });
    return completer.future;
  }

  Future<Result<List<PlaceResult>>> _nativeSearch(
    String text,
    int limit,
  ) async {
    try {
      final locations = await _guardedNative(
        () => geo.Geocoding().locationFromAddress(text),
      ).timeout(_timeout);
      final places = <PlaceResult>[];
      for (final location in locations) {
        final lat = location.latitude;
        final lng = location.longitude;
        if (!GeoPosition.isValid(lat, lng) || !_inEgyptBox(lat, lng)) continue;
        places.add(PlaceResult(name: text, position: GeoPosition(lat, lng)));
        if (places.length >= 3) break;
      }
      return Success<List<PlaceResult>>(places.take(limit).toList());
    } on TimeoutException {
      return const Fail<List<PlaceResult>>(
        NetworkFailure('Search is taking too long. Try a more specific place'),
      );
    } catch (_) {
      return const Fail<List<PlaceResult>>(
        UnknownFailure('Place search is unavailable right now'),
      );
    }
  }

  static PlaceResult? _nominatimPlace(Map<String, dynamic> item) {
    final lat = double.tryParse('${item['lat']}');
    final lng = double.tryParse('${item['lon']}');
    if (lat == null || lng == null || !GeoPosition.isValid(lat, lng)) {
      return null;
    }
    final address = item['address'];
    final properties = address is Map ? address : const <String, Object?>{};
    final parts = <String>[];
    void add(Object? value) {
      if (value is String && value.trim().isNotEmpty) {
        final clean = value.trim();
        if (!parts.any((part) => part.toLowerCase() == clean.toLowerCase())) {
          parts.add(clean);
        }
      }
    }

    add(item['name']);
    add(properties['road']);
    add(properties['suburb'] ?? properties['neighbourhood']);
    final city = _city(properties);
    add(city);
    add(properties['state']);
    add(properties['country']);
    final name = parts.isEmpty
        ? ('${item['display_name'] ?? ''}').trim()
        : parts.take(5).join(', ');
    if (name.isEmpty) return null;
    return PlaceResult(
      name: name,
      position: GeoPosition(lat, lng),
      city: city,
    );
  }

  static String _cleanQuery(String query) => query
      .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static final RegExp _arabicLetters = RegExp(
    '[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
  );

  static bool _hasArabic(String text) => _arabicLetters.hasMatch(text);

  static bool _inEgyptBox(double lat, double lng) =>
      lat >= 21.5 && lat <= 32.0 && lng >= 24.5 && lng <= 37.5;

  @override
  Future<Result<PlaceResult?>> reverse(GeoPosition position) {
    final lookups = <Future<Result<PlaceResult?>>>[
      _nativeReverse(position),
      _photonReverse(position),
      _nominatimReverse(position),
      _bigDataReverse(position),
    ];
    final done = Completer<Result<PlaceResult?>>();
    var pending = lookups.length;
    Result<PlaceResult?>? fallback;
    for (final lookup in lookups) {
      lookup.then((result) {
        if (done.isCompleted) return;
        if (result is Success<PlaceResult?> && result.value != null) {
          done.complete(result);
          return;
        }
        fallback = result;
        if (--pending == 0) done.complete(fallback);
      });
    }
    return done.future;
  }

  Future<Result<PlaceResult?>> _nativeReverse(GeoPosition position) async {
    try {
      final marks = await _guardedNative(
        () => geo.Geocoding().placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        ),
      ).timeout(_timeout);
      if (marks.isEmpty) return const Success<PlaceResult?>(null);
      final mark = marks.first;
      if ((mark.isoCountryCode ?? '').toUpperCase() != 'EG') {
        return const Success<PlaceResult?>(null);
      }
      final parts = <String>[];
      void add(String? value) {
        final clean = value?.trim() ?? '';
        if (clean.isNotEmpty &&
            !parts.any((p) => p.toLowerCase() == clean.toLowerCase())) {
          parts.add(clean);
        }
      }

      add(mark.name);
      add(mark.street);
      add(mark.subLocality);
      add(mark.locality);
      add(mark.administrativeArea);
      add(mark.country);
      if (parts.isEmpty) return const Success<PlaceResult?>(null);
      final city = (mark.locality?.trim().isNotEmpty ?? false)
          ? mark.locality!.trim()
          : mark.administrativeArea?.trim();
      return Success<PlaceResult?>(
        PlaceResult(
          name: parts.take(5).join(', '),
          position: position,
          city: city,
        ),
      );
    } on TimeoutException {
      return const Fail<PlaceResult?>(
        NetworkFailure('Address lookup took too long'),
      );
    } catch (_) {
      return const Fail<PlaceResult?>(
        UnknownFailure('Could not find the address'),
      );
    }
  }

  Future<Result<PlaceResult?>> _photonReverse(GeoPosition position) async {
    try {
      final json = await _get(
        Uri.https(_host, '/reverse', {
          'lat': position.latitude.toString(),
          'lon': position.longitude.toString(),
          'lang': 'en',
        }),
      ).timeout(_timeout);
      if (json is! Map<String, dynamic>) {
        return const Success<PlaceResult?>(null);
      }
      final features = json['features'];
      if (features is! List ||
          features.isEmpty ||
          features.first is! Map<String, dynamic> ||
          !_isEgypt(features.first as Map<String, dynamic>)) {
        return const Success<PlaceResult?>(null);
      }
      return Success<PlaceResult?>(
        _place(features.first as Map<String, dynamic>, fallback: position),
      );
    } on SocketException {
      return const Fail<PlaceResult?>(NetworkFailure('No connection'));
    } on TimeoutException {
      return const Fail<PlaceResult?>(
        NetworkFailure('Address lookup took too long'),
      );
    } catch (_) {
      return const Fail<PlaceResult?>(
        UnknownFailure('Could not find the address'),
      );
    }
  }

  Future<Result<PlaceResult?>> _bigDataReverse(GeoPosition position) async {
    try {
      final json = await _get(
        Uri.https('api.bigdatacloud.net', '/data/reverse-geocode-client', {
          'latitude': position.latitude.toString(),
          'longitude': position.longitude.toString(),
          'localityLanguage': 'en',
        }),
      ).timeout(_timeout);
      if (json is! Map<String, dynamic>) {
        return const Success<PlaceResult?>(null);
      }
      if (('${json['countryCode']}').toUpperCase() != 'EG') {
        return const Success<PlaceResult?>(null);
      }
      final parts = <String>[];
      void add(Object? value) {
        if (value is String && value.trim().isNotEmpty) {
          final clean = value.trim();
          if (!parts.any((part) => part.toLowerCase() == clean.toLowerCase())) {
            parts.add(clean);
          }
        }
      }

      add(json['locality']);
      add(json['city']);
      add(json['principalSubdivision']);
      add(json['countryName']);
      if (parts.isEmpty) return const Success<PlaceResult?>(null);
      final cityValue = json['city'];
      final localityValue = json['locality'];
      final city = cityValue is String && cityValue.trim().isNotEmpty
          ? cityValue.trim()
          : (localityValue is String && localityValue.trim().isNotEmpty
                ? localityValue.trim()
                : null);
      return Success<PlaceResult?>(
        PlaceResult(
          name: parts.take(5).join(', '),
          position: position,
          city: city,
        ),
      );
    } on SocketException {
      return const Fail<PlaceResult?>(NetworkFailure('No connection'));
    } on TimeoutException {
      return const Fail<PlaceResult?>(
        NetworkFailure('Address lookup took too long'),
      );
    } catch (_) {
      return const Fail<PlaceResult?>(
        UnknownFailure('Could not find the address'),
      );
    }
  }

  Future<Result<PlaceResult?>> _nominatimReverse(GeoPosition position) async {
    try {
      final json = await _get(
        Uri.https('nominatim.openstreetmap.org', '/reverse', {
          'format': 'jsonv2',
          'lat': position.latitude.toString(),
          'lon': position.longitude.toString(),
          'accept-language': 'en,ar',
          'zoom': '18',
          'addressdetails': '1',
        }),
      ).timeout(_timeout);
      if (json is! Map<String, dynamic>) return const Success<PlaceResult?>(null);
      final address = json['address'];
      if (address is! Map ||
          (address['country_code'] as Object?)?.toString().toLowerCase() != 'eg') {
        return const Success<PlaceResult?>(null);
      }
      final parts = <String>[];
      void add(Object? value) {
        if (value is String && value.trim().isNotEmpty) {
          final clean = value.trim();
          if (!parts.any((part) => part.toLowerCase() == clean.toLowerCase())) {
            parts.add(clean);
          }
        }
      }

      add(json['name']);
      final road = address['road'];
      final house = address['house_number'];
      if (road is String && road.trim().isNotEmpty) {
        add(house is String && house.trim().isNotEmpty ? '$road $house' : road);
      }
      add(address['suburb'] ?? address['neighbourhood']);
      final city = _city(address);
      add(city);
      add(address['state']);
      add(address['country']);
      final name = parts.isEmpty
          ? (json['display_name'] as String? ?? '').trim()
          : parts.take(5).join(', ');
      if (name.isEmpty) return const Success<PlaceResult?>(null);
      return Success<PlaceResult?>(
        PlaceResult(name: name, position: position, city: city),
      );
    } on SocketException {
      return const Fail<PlaceResult?>(NetworkFailure('No connection'));
    } on TimeoutException {
      return const Fail<PlaceResult?>(
        NetworkFailure('Address lookup took too long'),
      );
    } catch (_) {
      return const Fail<PlaceResult?>(
        UnknownFailure('Could not find the address'),
      );
    }
  }

  Future<Object?> _get(Uri uri, {String language = 'en'}) async {
    final client = _clientFactory()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(uri).timeout(_timeout);
      request.headers
        ..set(HttpHeaders.userAgentHeader, _userAgent)
        ..set(HttpHeaders.acceptLanguageHeader, language);
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('${uri.host} answered ${response.statusCode}');
      }
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_timeout);
      return jsonDecode(body);
    } finally {
      client.close(force: true);
    }
  }

  static PlaceResult? _place(
    Map<String, dynamic> feature, {
    GeoPosition? fallback,
  }) {
    final geometry = feature['geometry'];
    final coordinates = geometry is Map ? geometry['coordinates'] : null;
    GeoPosition? position;
    if (coordinates is List && coordinates.length >= 2) {
      final lng = (coordinates[0] as num?)?.toDouble();
      final lat = (coordinates[1] as num?)?.toDouble();
      if (lat != null && lng != null && GeoPosition.isValid(lat, lng)) {
        position = GeoPosition(lat, lng);
      }
    }
    position ??= fallback;
    final properties = feature['properties'];
    if (position == null || properties is! Map) return null;

    final name = _displayName(properties);
    if (name.isEmpty) return null;
    return PlaceResult(name: name, position: position, city: _city(properties));
  }

  static bool _isEgypt(Map<String, dynamic> feature) {
    final properties = feature['properties'];
    if (properties is! Map) return false;
    final code = properties['countrycode'];
    if (code is String && code.trim().toUpperCase() == 'EG') return true;
    final country = properties['country'];
    if (country is! String) return false;
    final name = country.trim().toLowerCase();
    return name == 'egypt' || name == '\u0645\u0635\u0631';
  }

  static String _displayName(Map properties) {
    final parts = <String>[];
    void add(Object? value) {
      if (value is String && value.trim().isNotEmpty) {
        final clean = value.trim();
        if (!parts.any((part) => part.toLowerCase() == clean.toLowerCase())) {
          parts.add(clean);
        }
      }
    }

    add(properties['name']);
    final street = properties['street'];
    final house = properties['housenumber'];
    if (street is String && street.trim().isNotEmpty) {
      add(
        house is String && house.trim().isNotEmpty ? '$street $house' : street,
      );
    }
    add(properties['district']);
    add(properties['city'] ?? properties['town'] ?? properties['village']);
    add(properties['state']);
    add(properties['country']);
    return parts.take(5).join(', ');
  }

  static String? _city(Map properties) {
    for (final key in const [
      'city',
      'town',
      'village',
      'municipality',
      'county',
      'state',
    ]) {
      final value = properties[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}
