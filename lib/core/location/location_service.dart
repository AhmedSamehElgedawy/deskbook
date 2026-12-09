import '../result/result.dart';
import 'geo_position.dart';

abstract class LocationService {
  Future<Result<GeoPosition>> currentPosition();
}
