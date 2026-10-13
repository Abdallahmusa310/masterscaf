class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.workDate,
    required this.checkIn,
    required this.status,
    required this.deductionFlag,
    this.checkOut,
    this.checkInLat,
    this.checkInLng,
    this.checkOutLat,
    this.checkOutLng,
    this.source = 'mobile',
    this.editedBy,
    this.employeeName,
    this.employeeCode,
  });

  final String id;
  final String workDate; // yyyy-MM-dd (server date, Cairo)
  final DateTime checkIn;
  final DateTime? checkOut;
  final String status; // 'present' | 'late'
  final bool deductionFlag;
  final double? checkInLat;
  final double? checkInLng;
  final double? checkOutLat;
  final double? checkOutLng;
  final String source;

  /// Set when HR edited the record.
  final String? editedBy;

  /// Only filled by queries that embed the employee (HR / manager views).
  final String? employeeName;
  final String? employeeCode;

  bool get isCompleted => checkOut != null;
  bool get wasEdited => editedBy != null;

  Duration? get worked => checkOut?.difference(checkIn);

  static double? _num(Object? v) => v == null ? null : double.tryParse('$v');

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    final out = json['check_out'] as String?;
    final employee = json['employee'] as Map?;
    return AttendanceRecord(
      id: json['id'] as String,
      workDate: json['work_date'] as String,
      checkIn: DateTime.parse(json['check_in'] as String).toLocal(),
      checkOut: out == null ? null : DateTime.parse(out).toLocal(),
      status: json['status'] as String,
      deductionFlag: (json['deduction_flag'] as bool?) ?? false,
      checkInLat: _num(json['check_in_lat']),
      checkInLng: _num(json['check_in_lng']),
      checkOutLat: _num(json['check_out_lat']),
      checkOutLng: _num(json['check_out_lng']),
      source: (json['source'] as String?) ?? 'mobile',
      editedBy: json['edited_by'] as String?,
      employeeName: employee?['name'] as String?,
      employeeCode: employee?['employee_code'] as String?,
    );
  }
}
