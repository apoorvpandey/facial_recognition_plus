import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/attendance_repository.dart';
import '../../data/services/live_face_recognizer.dart';
import '../../domain/entities/recognized_face.dart';
import 'scanner_state.dart';

class ScannerViewModel extends Cubit<ScannerState> {
  ScannerViewModel({
    required AttendanceRepository repository,
    required LiveFaceRecognizer recognizer,
  }) : _repository = repository,
       _recognizer = recognizer,
       super(const ScannerState());

  final AttendanceRepository _repository;
  final LiveFaceRecognizer _recognizer;

  CameraController? _controller;
  CameraDescription? _activeCamera;
  bool _isProcessingFrame = false;
  DateTime _lastFrameAt = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> initialize() async {
    emit(state.copyWith(status: ScannerStatus.loading, errorMessage: null));

    try {
      await _repository.initialize();
      await _recognizer.initialize();
      final recentAttendance = await _repository.recentAttendance();
      await _initializeCamera(CameraLensDirection.front);

      emit(
        state.copyWith(
          status: ScannerStatus.ready,
          attendance: recentAttendance,
          infoMessage: _repository.cachedPeople.isEmpty
              ? 'No faces saved yet. Look at the camera and tap + to enroll.'
              : 'Scanner is ready. Saved faces will match automatically.',
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: ScannerStatus.error,
          errorMessage: 'Failed to start scanner: $error',
        ),
      );
    }
  }

  Future<void> _initializeCamera(CameraLensDirection lensDirection) async {
    final cameras = await availableCameras();
    final camera = cameras.firstWhere(
      (description) => description.lensDirection == lensDirection,
      orElse: () => cameras.first,
    );

    await _controller?.dispose();

    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isIOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.nv21,
    );

    await controller.initialize();

    _controller = controller;
    _activeCamera = camera;

    emit(
      state.copyWith(
        cameraController: controller,
        activeLens: camera.lensDirection,
        analysisImageSize: Size(
          controller.value.previewSize?.height ?? 720,
          controller.value.previewSize?.width ?? 1280,
        ),
        faces: const [],
      ),
    );

    await controller.startImageStream(_handleFrame);
  }

  Future<void> _handleFrame(CameraImage image) async {
    if (_isProcessingFrame || state.isPaused) {
      return;
    }

    final DateTime now = DateTime.now();
    if (now.difference(_lastFrameAt) < const Duration(milliseconds: 450)) {
      return;
    }

    final camera = _activeCamera;
    if (camera == null) {
      return;
    }

    _isProcessingFrame = true;
    _lastFrameAt = now;

    try {
      final frame = await _recognizer.analyze(image: image, camera: camera);

      bool attendanceChanged = false;
      final List<RecognizedFace> recognizedFaces = [];

      for (final sample in frame.faces) {
        if (sample.embedding == null) {
          recognizedFaces.add(
            RecognizedFace(
              id: sample.id,
              boundingBox: sample.boundingBox,
              isKnown: false,
              label: sample.isAligned ? 'Scanning...' : 'Hold still',
              similarity: 0,
            ),
          );
          continue;
        }

        final match = _repository.match(sample.embedding!);
        if (match != null) {
          final marked = await _repository.markAttendanceIfNeeded(
            person: match.person,
            similarity: match.similarity,
          );
          attendanceChanged = attendanceChanged || marked;

          recognizedFaces.add(
            RecognizedFace(
              id: sample.id,
              boundingBox: sample.boundingBox,
              isKnown: true,
              label: match.person.name,
              similarity: match.similarity,
              personId: match.person.id,
              embedding: sample.embedding,
            ),
          );
          continue;
        }

        recognizedFaces.add(
          RecognizedFace(
            id: sample.id,
            boundingBox: sample.boundingBox,
            isKnown: false,
            label: 'New face',
            similarity: 0,
            embedding: sample.embedding,
            canEnroll: true,
          ),
        );
      }

      emit(
        state.copyWith(
          status: ScannerStatus.ready,
          analysisImageSize: frame.imageSize,
          faces: recognizedFaces,
          attendance: attendanceChanged
              ? await _repository.recentAttendance()
              : state.attendance,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: ScannerStatus.ready,
          faces: const [],
          errorMessage: 'Live recognition failed: $error',
        ),
      );
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> enrollPerson({
    required String name,
    required RecognizedFace face,
  }) async {
    final trimmedName = name.trim();
    final embedding = face.embedding;
    if (trimmedName.isEmpty || embedding == null) {
      return;
    }

    try {
      final person = await _repository.savePerson(
        name: trimmedName,
        embedding: embedding,
      );

      emit(
        state.copyWith(infoMessage: '${person.name} enrolled successfully.'),
      );
    } catch (error) {
      emit(state.copyWith(errorMessage: 'Could not save face: $error'));
    }
  }

  Future<void> switchCamera() async {
    final nextLens = state.activeLens == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;

    emit(
      state.copyWith(
        status: ScannerStatus.loading,
        infoMessage: null,
        errorMessage: null,
      ),
    );

    try {
      await _controller?.stopImageStream();
      await _initializeCamera(nextLens);
      emit(
        state.copyWith(
          status: ScannerStatus.ready,
          infoMessage: nextLens == CameraLensDirection.front
              ? 'Front camera active.'
              : 'Rear camera active.',
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: ScannerStatus.error,
          errorMessage: 'Camera switch failed: $error',
        ),
      );
    }
  }

  void pauseScanning() {
    emit(state.copyWith(isPaused: true));
  }

  void resumeScanning() {
    emit(state.copyWith(isPaused: false));
  }

  void clearMessage() {
    emit(state.copyWith(infoMessage: null, errorMessage: null));
  }

  @override
  Future<void> close() async {
    await _controller?.stopImageStream();
    await _controller?.dispose();
    await _recognizer.dispose();
    await _repository.dispose();
    return super.close();
  }
}
