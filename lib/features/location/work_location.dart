/// A named work place (branch, site, client's place). HR creates them and assigns employees.
/// Employees without one are compared with the company location from Settings.
class WorkLocation {
  const WorkLocation({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.radiusM,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final int radiusM;

  factory WorkLocation.fromJson(Map<String, dynamic> json) => WorkLocation(
    id: json['id'] as String,
    name: json['name'] as String,
    // numeric columns can arrive as int or double
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    radiusM: json['radius_m'] as int,
  );
}
