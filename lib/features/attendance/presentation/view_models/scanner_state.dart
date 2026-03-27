import 'dart:ui';

import 'package:camera/camera.dart';

import '../../domain/entities/attendance_event.dart';
import '../../domain/entities/recognized_face.dart';

enum ScannerStatus { loading, ready, error }

const Object _stateSentinel = Object();

class ScannerState {
  const ScannerState({
    this.status = ScannerStatus.loading,
    this.cameraController,
    this.analysisImageSize,
    this.faces = const [],
    this.attendance = const [],
    this.infoMessage,
    this.errorMessage,
    this.isPaused = false,
    this.activeLens = CameraLensDirection.front,
  });

  final ScannerStatus status;
  final CameraController? cameraController;
  final Size? analysisImageSize;
  final List<RecognizedFace> faces;
  final List<AttendanceEvent> attendance;
  final String? infoMessage;
  final String? errorMessage;
  final bool isPaused;
  final CameraLensDirection activeLens;

  ScannerState copyWith({
    ScannerStatus? status,
    Object? cameraController = _stateSentinel,
    Object? analysisImageSize = _stateSentinel,
    List<RecognizedFace>? faces,
    List<AttendanceEvent>? attendance,
    Object? infoMessage = _stateSentinel,
    Object? errorMessage = _stateSentinel,
    bool? isPaused,
    CameraLensDirection? activeLens,
  }) {
    return ScannerState(
      status: status ?? this.status,
      cameraController: cameraController == _stateSentinel
          ? this.cameraController
          : cameraController as CameraController?,
      analysisImageSize: analysisImageSize == _stateSentinel
          ? this.analysisImageSize
          : analysisImageSize as Size?,
      faces: faces ?? this.faces,
      attendance: attendance ?? this.attendance,
      infoMessage: infoMessage == _stateSentinel
          ? this.infoMessage
          : infoMessage as String?,
      errorMessage: errorMessage == _stateSentinel
          ? this.errorMessage
          : errorMessage as String?,
      isPaused: isPaused ?? this.isPaused,
      activeLens: activeLens ?? this.activeLens,
    );
  }
}
