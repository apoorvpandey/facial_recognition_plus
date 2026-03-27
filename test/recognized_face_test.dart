import 'dart:ui';

import 'package:facial_recognition_plus/features/attendance/domain/entities/recognized_face.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats similarity as percentage text', () {
    const face = RecognizedFace(
      id: '1',
      boundingBox: Rect.fromLTWH(0, 0, 100, 100),
      isKnown: true,
      label: 'Apoorv',
      similarity: 0.87,
    );

    expect(face.similarityLabel, '87%');
  });
}
