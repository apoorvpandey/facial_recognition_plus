import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

class CameraInputConverter {
  CameraInputConverter._();

  static InputImage? toInputImage({
    required CameraImage image,
    required CameraDescription camera,
  }) {
    final rotation = InputImageRotationValue.fromRawValue(
      camera.sensorOrientation,
    );

    if (rotation == null) {
      return null;
    }

    final format =
        InputImageFormatValue.fromRawValue(image.format.raw) ??
        (Platform.isIOS ? InputImageFormat.bgra8888 : InputImageFormat.nv21);
    final bytes = format == InputImageFormat.nv21 && image.planes.isNotEmpty
        ? image.planes.first.bytes
        : _concatenatePlanes(image.planes);

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  static Uint8List _concatenatePlanes(List<Plane> planes) {
    final WriteBuffer buffer = WriteBuffer();
    for (final Plane plane in planes) {
      buffer.putUint8List(plane.bytes);
    }
    return buffer.done().buffer.asUint8List();
  }

  static Size orientedSize({
    required CameraImage image,
    required CameraDescription camera,
  }) {
    final bool swapsAxes =
        camera.sensorOrientation == 90 || camera.sensorOrientation == 270;

    return swapsAxes
        ? Size(image.height.toDouble(), image.width.toDouble())
        : Size(image.width.toDouble(), image.height.toDouble());
  }

  static img.Image? toUprightImage({
    required CameraImage image,
    required CameraDescription camera,
  }) {
    final img.Image? rawImage = switch (image.format.group) {
      ImageFormatGroup.bgra8888 => _fromBgra8888(image),
      ImageFormatGroup.nv21 => _fromNv21(image),
      ImageFormatGroup.yuv420 => _fromYuv420(image),
      _ => null,
    };

    if (rawImage == null) {
      return null;
    }

    return switch (camera.sensorOrientation) {
      90 => img.copyRotate(rawImage, angle: 90),
      180 => img.copyRotate(rawImage, angle: 180),
      270 => img.copyRotate(rawImage, angle: -90),
      _ => rawImage,
    };
  }

  static img.Image _fromBgra8888(CameraImage image) {
    final Uint8List bytes = image.planes.first.bytes;
    return img.Image.fromBytes(
      width: image.width,
      height: image.height,
      bytes: bytes.buffer,
      order: img.ChannelOrder.bgra,
    );
  }

  static img.Image _fromYuv420(CameraImage image) {
    if (image.planes.length < 3) {
      throw ArgumentError(
        'Expected 3 planes for yuv420, got ${image.planes.length}',
      );
    }

    final img.Image rgbImage = img.Image(
      width: image.width,
      height: image.height,
    );

    final Plane yPlane = image.planes[0];
    final Plane uPlane = image.planes[1];
    final Plane vPlane = image.planes[2];

    final int uvRowStride = uPlane.bytesPerRow;
    final int? uvPixelStride = uPlane.bytesPerPixel;

    for (int y = 0; y < image.height; y++) {
      final int yRowOffset = y * yPlane.bytesPerRow;
      final int uvRowOffset = (y >> 1) * uvRowStride;

      for (int x = 0; x < image.width; x++) {
        final int yValue = yPlane.bytes[yRowOffset + x];
        final int uvOffset = uvRowOffset + (x >> 1) * (uvPixelStride ?? 1);
        final int uValue = uPlane.bytes[uvOffset];
        final int vValue = vPlane.bytes[uvOffset];

        final int r = (yValue + 1.402 * (vValue - 128)).round();
        final int g =
            (yValue - 0.344136 * (uValue - 128) - 0.714136 * (vValue - 128))
                .round();
        final int b = (yValue + 1.772 * (uValue - 128)).round();

        rgbImage.setPixelRgb(
          x,
          y,
          r.clamp(0, 255),
          g.clamp(0, 255),
          b.clamp(0, 255),
        );
      }
    }

    return rgbImage;
  }

  static img.Image? _fromNv21(CameraImage image) {
    if (image.planes.isEmpty) {
      return null;
    }

    final Uint8List bytes = image.planes.first.bytes;
    final int width = image.width;
    final int height = image.height;
    final int frameSize = width * height;

    if (bytes.length < frameSize) {
      return null;
    }

    final img.Image rgbImage = img.Image(width: width, height: height);

    for (int y = 0; y < height; y++) {
      final int uvRow = frameSize + (y >> 1) * width;
      for (int x = 0; x < width; x++) {
        final int yIndex = y * width + x;
        final int uvIndex = uvRow + (x & ~1);

        if (uvIndex + 1 >= bytes.length) {
          continue;
        }

        final int yValue = bytes[yIndex] & 0xFF;
        final int vValue = bytes[uvIndex] & 0xFF;
        final int uValue = bytes[uvIndex + 1] & 0xFF;

        final int c = yValue - 16;
        final int d = uValue - 128;
        final int e = vValue - 128;

        final int r = ((298 * c + 409 * e + 128) >> 8).clamp(0, 255);
        final int g = ((298 * c - 100 * d - 208 * e + 128) >> 8).clamp(0, 255);
        final int b = ((298 * c + 516 * d + 128) >> 8).clamp(0, 255);

        rgbImage.setPixelRgb(x, y, r, g, b);
      }
    }

    return rgbImage;
  }
}
