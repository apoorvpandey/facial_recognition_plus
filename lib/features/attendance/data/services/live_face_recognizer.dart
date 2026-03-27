import 'dart:math';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

import '../../../../core/utils/camera_input_converter.dart';
import 'face_embedding_service.dart';

class LiveFaceRecognizer {
  LiveFaceRecognizer({required FaceEmbeddingService embeddingService})
    : _embeddingService = embeddingService;

  final FaceEmbeddingService _embeddingService;
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.fast,
      enableTracking: true,
      minFaceSize: 0.15,
    ),
  );

  Future<void> initialize() async {
    await _embeddingService.initialize();
  }

  Future<RecognitionFrame> analyze({
    required CameraImage image,
    required CameraDescription camera,
  }) async {
    final InputImage? inputImage = CameraInputConverter.toInputImage(
      image: image,
      camera: camera,
    );

    final Size imageSize = CameraInputConverter.orientedSize(
      image: image,
      camera: camera,
    );

    if (inputImage == null) {
      return RecognitionFrame(imageSize: imageSize, faces: const []);
    }

    final List<Face> faces = await _faceDetector.processImage(inputImage);
    if (faces.isEmpty) {
      return RecognitionFrame(imageSize: imageSize, faces: const []);
    }

    final img.Image? uprightImage = CameraInputConverter.toUprightImage(
      image: image,
      camera: camera,
    );

    if (uprightImage == null) {
      return RecognitionFrame(imageSize: imageSize, faces: const []);
    }

    final List<DetectedFaceSample> samples = [];

    for (final Face face
        in faces..sort((a, b) {
          return (b.boundingBox.width * b.boundingBox.height).compareTo(
            a.boundingBox.width * a.boundingBox.height,
          );
        })) {
      final bool isAligned = _isFaceAligned(face, imageSize);
      List<double>? embedding;

      if (isAligned) {
        final img.Image? cropped = _cropFace(
          uprightImage,
          _clampRect(face.boundingBox, imageSize),
        );

        if (cropped != null) {
          final extracted = await _embeddingService.extractEmbedding(cropped);
          if (extracted.isNotEmpty) {
            embedding = extracted;
          }
        }
      }

      samples.add(
        DetectedFaceSample(
          id: _faceId(face),
          boundingBox: _clampRect(face.boundingBox, imageSize),
          embedding: embedding,
          isAligned: isAligned,
        ),
      );
    }

    return RecognitionFrame(imageSize: imageSize, faces: samples);
  }

  bool _isFaceAligned(Face face, Size imageSize) {
    final Rect box = face.boundingBox;
    final double yaw = (face.headEulerAngleY ?? 0).abs();
    final double roll = (face.headEulerAngleZ ?? 0).abs();

    return box.width >= imageSize.width * 0.18 &&
        box.height >= imageSize.height * 0.18 &&
        yaw <= 18 &&
        roll <= 18;
  }

  Rect _clampRect(Rect rect, Size imageSize) {
    return Rect.fromLTRB(
      rect.left.clamp(0.0, imageSize.width - 1),
      rect.top.clamp(0.0, imageSize.height - 1),
      rect.right.clamp(1.0, imageSize.width),
      rect.bottom.clamp(1.0, imageSize.height),
    );
  }

  img.Image? _cropFace(img.Image image, Rect box) {
    final double padding = max(box.width, box.height) * 0.24;
    final Rect padded = Rect.fromLTRB(
      max(0, (box.left - padding).round()).toDouble(),
      max(0, (box.top - padding).round()).toDouble(),
      min(image.width, (box.right + padding).round()).toDouble(),
      min(image.height, (box.bottom + padding).round()).toDouble(),
    );

    final int cropWidth = padded.width.round();
    final int cropHeight = padded.height.round();

    if (cropWidth < 40 || cropHeight < 40) {
      return null;
    }

    return img.copyCrop(
      image,
      x: padded.left.round(),
      y: padded.top.round(),
      width: cropWidth,
      height: cropHeight,
    );
  }

  String _faceId(Face face) {
    return face.trackingId?.toString() ??
        '${face.boundingBox.left.round()}_${face.boundingBox.top.round()}';
  }

  Future<void> dispose() async {
    await _faceDetector.close();
    _embeddingService.dispose();
  }
}

class RecognitionFrame {
  const RecognitionFrame({required this.imageSize, required this.faces});

  final Size imageSize;
  final List<DetectedFaceSample> faces;
}

class DetectedFaceSample {
  const DetectedFaceSample({
    required this.id,
    required this.boundingBox,
    required this.embedding,
    required this.isAligned,
  });

  final String id;
  final Rect boundingBox;
  final List<double>? embedding;
  final bool isAligned;
}
