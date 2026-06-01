class LocationModel {
  final int       id;
  final int       employeeId;
  final String?   employeeName;
  final double    latitude;
  final double    longitude;
  final DateTime? timestamp;

  LocationModel({
    required this.id,
    required this.employeeId,
    this.employeeName,
    required this.latitude,
    required this.longitude,
    this.timestamp,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) => LocationModel(
    id:           (json['id'] as num).toInt(),
    employeeId:   (json['employee_id'] as num).toInt(),
    employeeName: json['employee']?['name'] as String?,
    latitude:     double.parse(json['latitude'].toString()),
    longitude:    double.parse(json['longitude'].toString()),
    timestamp:    json['timestamp'] != null
        ? DateTime.tryParse(json['timestamp'] as String)
        : null,
  );
}