class AttendanceModel {
  final int     id;
  final int     employeeId;
  final String? employeeName;
  final String  date;
  final String? checkIn;
  final String? checkOut;
  final String? photoUrl;
  final double? latitude;
  final double? longitude;
  final String  status;

  AttendanceModel({
    required this.id,
    required this.employeeId,
    this.employeeName,
    required this.date,
    this.checkIn,
    this.checkOut,
    this.photoUrl,
    this.latitude,
    this.longitude,
    required this.status,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) => AttendanceModel(
    id:           (json['id'] as num).toInt(),
    employeeId:   (json['employee_id'] as num).toInt(),
    employeeName: json['employee']?['name'] as String?,
    date:         json['date'] as String,
    checkIn:      json['check_in'] as String?,
    checkOut:     json['check_out'] as String?,
    photoUrl:     json['photo_url'] as String?,
    latitude:     double.tryParse(json['latitude']?.toString() ?? ''),
    longitude:    double.tryParse(json['longitude']?.toString() ?? ''),
    status:       json['status'] as String? ?? 'absent',
  );
}