import 'package:geolocator/geolocator.dart';

enum LocationProblem { servicesOff, denied, deniedForever, failed }

class LocationFetchException implements Exception {
  const LocationFetchException(this.problem);

  final LocationProblem problem;

  @override
  String toString() => 'LocationFetchException($problem)';
}

/// Reads the phone's current position and asks for the permission if needed.
/// Throws [LocationFetchException]. Used by the HR screens that fill a location from the phone.
Future<Position> fetchCurrentPosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationFetchException(LocationProblem.servicesOff);
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw const LocationFetchException(LocationProblem.denied);
  }
  if (permission == LocationPermission.deniedForever) {
    throw const LocationFetchException(LocationProblem.deniedForever);
  }
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  } catch (_) {
    throw const LocationFetchException(LocationProblem.failed);
  }
}
