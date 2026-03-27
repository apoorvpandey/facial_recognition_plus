import 'dart:math';

import '../../domain/entities/attendance_event.dart';
import '../../domain/entities/person.dart';
import '../datasources/local_database.dart';

class AttendanceRepository {
  AttendanceRepository({required LocalDatabase localDatabase})
    : _localDatabase = localDatabase;

  final LocalDatabase _localDatabase;
  final Map<int, DateTime> _attendanceCooldown = <int, DateTime>{};
  List<Person> _people = const [];

  Future<void> initialize() async {
    _people = await loadPeople();
  }

  Future<List<Person>> loadPeople() async {
    final people = (await _localDatabase.fetchPeople())
        .map((model) => model.toEntity())
        .toList();

    _people = people;
    return people;
  }

  List<Person> get cachedPeople => _people;

  Future<Person> savePerson({
    required String name,
    required List<double> embedding,
  }) async {
    final model = await _localDatabase.insertPerson(
      name: name,
      embedding: embedding,
    );

    final person = model.toEntity();
    _people = [person, ..._people];
    return person;
  }

  MatchResult? match(List<double> embedding, {double threshold = 0.82}) {
    MatchResult? bestMatch;

    for (final person in _people) {
      final similarity = _cosineSimilarity(embedding, person.embedding);
      if (bestMatch == null || similarity > bestMatch.similarity) {
        bestMatch = MatchResult(person: person, similarity: similarity);
      }
    }

    if (bestMatch == null || bestMatch.similarity < threshold) {
      return null;
    }

    return bestMatch;
  }

  Future<bool> markAttendanceIfNeeded({
    required Person person,
    required double similarity,
    Duration cooldown = const Duration(seconds: 12),
  }) async {
    final now = DateTime.now();
    final DateTime? lastSeen = _attendanceCooldown[person.id];

    if (lastSeen != null && now.difference(lastSeen) < cooldown) {
      return false;
    }

    _attendanceCooldown[person.id] = now;

    await _localDatabase.insertAttendance(
      personId: person.id,
      personName: person.name,
      similarity: similarity,
    );

    return true;
  }

  Future<List<AttendanceEvent>> recentAttendance({int limit = 8}) async {
    return (await _localDatabase.fetchRecentAttendance(
      limit: limit,
    )).map((model) => model.toEntity()).toList();
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    double dot = 0;
    double normA = 0;
    double normB = 0;

    final int maxIndex = min(a.length, b.length);
    for (int index = 0; index < maxIndex; index++) {
      dot += a[index] * b[index];
      normA += a[index] * a[index];
      normB += b[index] * b[index];
    }

    if (normA == 0 || normB == 0) {
      return 0;
    }

    return dot / (sqrt(normA) * sqrt(normB));
  }

  Future<void> dispose() async {
    await _localDatabase.close();
  }
}

class MatchResult {
  const MatchResult({required this.person, required this.similarity});

  final Person person;
  final double similarity;
}
