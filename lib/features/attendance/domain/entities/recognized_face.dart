import 'dart:ui';

class RecognizedFace {
  const RecognizedFace({
    required this.id,
    required this.boundingBox,
    required this.isKnown,
    required this.label,
    required this.similarity,
    this.personId,
    this.embedding,
    this.canEnroll = false,
  });

  final String id;
  final Rect boundingBox;
  final bool isKnown;
  final String label;
  final double similarity;
  final int? personId;
  final List<double>? embedding;
  final bool canEnroll;

  String get similarityLabel => '${(similarity * 100).round()}%';
}
