import 'dart:convert';

import '../../domain/entities/person.dart';

class PersonModel {
  const PersonModel({
    required this.id,
    required this.name,
    required this.embedding,
    required this.createdAt,
  });

  final int id;
  final String name;
  final List<double> embedding;
  final DateTime createdAt;

  factory PersonModel.fromMap(Map<String, Object?> map) {
    final List<dynamic> decoded =
        jsonDecode(map['embedding']! as String) as List<dynamic>;

    return PersonModel(
      id: map['id']! as int,
      name: map['name']! as String,
      embedding: decoded.map((value) => (value as num).toDouble()).toList(),
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'embedding': jsonEncode(embedding),
      'created_at': createdAt.toIso8601String(),
    };
  }

  Person toEntity() {
    return Person(
      id: id,
      name: name,
      embedding: embedding,
      createdAt: createdAt,
    );
  }
}
