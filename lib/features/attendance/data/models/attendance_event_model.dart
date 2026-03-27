import '../../domain/entities/attendance_event.dart';

class AttendanceEventModel {
  const AttendanceEventModel({
    required this.id,
    required this.personId,
    required this.personName,
    required this.similarity,
    required this.recognizedAt,
  });

  final int id;
  final int personId;
  final String personName;
  final double similarity;
  final DateTime recognizedAt;

  factory AttendanceEventModel.fromMap(Map<String, Object?> map) {
    return AttendanceEventModel(
      id: map['id']! as int,
      personId: map['person_id']! as int,
      personName: map['person_name']! as String,
      similarity: (map['similarity']! as num).toDouble(),
      recognizedAt: DateTime.parse(map['recognized_at']! as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'person_id': personId,
      'person_name': personName,
      'similarity': similarity,
      'recognized_at': recognizedAt.toIso8601String(),
    };
  }

  AttendanceEvent toEntity() {
    return AttendanceEvent(
      id: id,
      personId: personId,
      personName: personName,
      similarity: similarity,
      recognizedAt: recognizedAt,
    );
  }
}
