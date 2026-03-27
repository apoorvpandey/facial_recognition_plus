class AttendanceEvent {
  const AttendanceEvent({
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
}
