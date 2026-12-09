import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/location/geo_position.dart';
import 'package:deskbook/core/location/open_in_maps.dart';
import 'package:deskbook/core/widgets/app_map.dart';

void main() {
  const cairo = GeoPosition(30.0444, 31.2357);
  const alexandria = GeoPosition(31.2001, 29.9187);

  test('distance Cairo to Alexandria is about 180 km, the same both ways, 0 to itself', () {
    expect(cairo.distanceKmTo(alexandria), closeTo(180, 3));
    expect(
      alexandria.distanceKmTo(cairo),
      closeTo(cairo.distanceKmTo(alexandria), 0.001),
    );
    expect(cairo.distanceKmTo(cairo), 0);
  });

  test(
    'isValid matches the rules: lat -90..90, lng -180..180, no NaN or infinity',
    () {
      expect(GeoPosition.isValid(0, 0), isTrue);
      expect(GeoPosition.isValid(90, 180), isTrue);
      expect(GeoPosition.isValid(-90, -180), isTrue);
      expect(GeoPosition.isValid(90.0001, 0), isFalse);
      expect(GeoPosition.isValid(0, -180.0001), isFalse);
      expect(GeoPosition.isValid(double.nan, 0), isFalse);
      expect(GeoPosition.isValid(0, double.infinity), isFalse);
    },
  );

  test('formatDistanceKm: metres under 1 km, one decimal under 100 km, whole km after', () {
    expect(formatDistanceKm(0.004), '10 m');
    expect(formatDistanceKm(0.853), '850 m');
    expect(formatDistanceKm(2.34), '2.3 km');
    expect(formatDistanceKm(99.94), '99.9 km');
    expect(formatDistanceKm(180.4), '180 km');
  });

  test('the Google Maps link is the official search link and needs no key', () {
    final uri = googleMapsUri(const GeoPosition(30.0444, 31.2357));
    expect(uri.scheme, 'https');
    expect(uri.host, 'www.google.com');
    expect(uri.path, '/maps/search/');
    expect(uri.queryParameters, {'api': '1', 'query': '30.0444,31.2357'});
    expect(uri.queryParameters.containsKey('key'), isFalse);
  });

  test(
    'the map is limited to Egypt: Cairo is inside, Paris and Riyadh are not',
    () {
      expect(AppMap.isInEgypt(const GeoPosition(30.0444, 31.2357)), isTrue);
      expect(AppMap.isInEgypt(const GeoPosition(48.8566, 2.3522)), isFalse);
      expect(AppMap.isInEgypt(const GeoPosition(24.7136, 46.6753)), isFalse);
    },
  );

  test('the geo link opens a map app directly on the pin', () {
    final uri = geoUri(const GeoPosition(30.0444, 31.2357));
    expect(uri.scheme, 'geo');
    expect(uri.toString(), 'geo:30.0444,31.2357?q=30.0444,31.2357');
  });
}
