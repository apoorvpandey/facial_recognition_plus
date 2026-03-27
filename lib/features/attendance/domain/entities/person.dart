class Person {
  const Person({
    required this.id,
    required this.name,
    required this.embedding,
    required this.createdAt,
  });

  final int id;
  final String name;
  final List<double> embedding;
  final DateTime createdAt;
}
