import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class FaceEmbeddingService {
  Interpreter? _interpreter;

  Future<void> initialize() async {
    if (_interpreter != null) {
      return;
    }

    _interpreter = await Interpreter.fromAsset('assets/facenet.tflite');
    _interpreter!.allocateTensors();
  }

  Future<List<double>> extractEmbedding(img.Image faceImage) async {
    final interpreter = _interpreter;
    if (interpreter == null) {
      return const [];
    }

    final resizedImage = img.copyResize(faceImage, width: 112, height: 112);
    final Float32List inputBuffer = _imageToFloat32List(resizedImage);
    final input = inputBuffer.reshape([1, 112, 112, 3]);
    final output = List.filled(128, 0.0).reshape([1, 128]);

    interpreter.run(input, output);

    final embedding = List<double>.from(output.first);
    return _normalize(embedding);
  }

  Float32List _imageToFloat32List(img.Image image) {
    final Float32List convertedBytes = Float32List(112 * 112 * 3);
    int pixelIndex = 0;

    for (int y = 0; y < 112; y++) {
      for (int x = 0; x < 112; x++) {
        final pixel = image.getPixel(x, y);

        convertedBytes[pixelIndex++] = (pixel.r.toDouble() - 127.5) / 128.0;
        convertedBytes[pixelIndex++] = (pixel.g.toDouble() - 127.5) / 128.0;
        convertedBytes[pixelIndex++] = (pixel.b.toDouble() - 127.5) / 128.0;
      }
    }

    return convertedBytes;
  }

  List<double> _normalize(List<double> embedding) {
    final double magnitude = sqrt(
      embedding.fold<double>(0, (sum, value) => sum + value * value),
    );

    if (magnitude == 0) {
      return embedding;
    }

    return embedding.map((value) => value / magnitude).toList();
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
