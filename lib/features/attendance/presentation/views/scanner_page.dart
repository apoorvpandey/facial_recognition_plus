import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/face_bounds_mapper.dart';
import '../../domain/entities/attendance_event.dart';
import '../../domain/entities/recognized_face.dart';
import '../view_models/scanner_state.dart';
import '../view_models/scanner_view_model.dart';
import '../widgets/name_entry_sheet.dart';

class ScannerPage extends StatelessWidget {
  const ScannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<ScannerViewModel, ScannerState>(
      listenWhen: (previous, current) =>
          previous.infoMessage != current.infoMessage ||
          previous.errorMessage != current.errorMessage,
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        final message = state.errorMessage ?? state.infoMessage;

        if (message == null || message.isEmpty) {
          return;
        }

        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              backgroundColor: state.errorMessage != null
                  ? Colors.red.shade400
                  : Colors.teal.shade600,
              content: Text(message),
            ),
          );

        context.read<ScannerViewModel>().clearMessage();
      },
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<ScannerViewModel, ScannerState>(
            builder: (context, state) {
              final controller = state.cameraController;
              if (state.status == ScannerStatus.loading ||
                  controller == null ||
                  !controller.value.isInitialized) {
                return const _LoadingView();
              }

              if (state.status == ScannerStatus.error) {
                return _ErrorView(
                  message: state.errorMessage ?? 'Scanner unavailable',
                );
              }

              return Stack(
                fit: StackFit.expand,
                children: [
                  _PreviewStage(controller: controller, state: state),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.45),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _TopPanel(faceCount: state.faces.length),
                  _BottomPanel(
                    attendance: state.attendance,
                    onSwitchCamera: () =>
                        context.read<ScannerViewModel>().switchCamera(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PreviewStage extends StatelessWidget {
  const _PreviewStage({required this.controller, required this.state});

  final CameraController controller;
  final ScannerState state;

  @override
  Widget build(BuildContext context) {
    final previewSize = controller.value.previewSize;
    final Size stageSize =
        state.analysisImageSize ??
        Size(previewSize?.height ?? 720, previewSize?.width ?? 1280);

    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: stageSize.width,
        height: stageSize.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(controller),
            ...state.faces.map(
              (face) => _FaceOverlay(
                face: face,
                stageSize: stageSize,
                mirror: state.activeLens == CameraLensDirection.front,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaceOverlay extends StatelessWidget {
  const _FaceOverlay({
    required this.face,
    required this.stageSize,
    required this.mirror,
  });

  final RecognizedFace face;
  final Size stageSize;
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    final Rect mappedRect = mirror
        ? FaceBoundsMapper.mirrorHorizontally(face.boundingBox, stageSize)
        : face.boundingBox;
    final Color borderColor = face.isKnown
        ? const Color(0xFF36D29E)
        : const Color(0xFFF6B84A);

    return Positioned.fromRect(
      rect: mappedRect,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: borderColor, width: 3),
              color: borderColor.withValues(alpha: 0.08),
              boxShadow: [
                BoxShadow(
                  color: borderColor.withValues(alpha: 0.28),
                  blurRadius: 24,
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            top: -44,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor.withValues(alpha: 0.7)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    face.isKnown
                        ? Icons.verified_rounded
                        : Icons.face_retouching_natural,
                    size: 18,
                    color: borderColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    face.isKnown
                        ? '${face.label} • ${face.similarityLabel}'
                        : face.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (face.canEnroll)
            Positioned(
              right: -10,
              bottom: -10,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFF6B84A),
                  foregroundColor: const Color(0xFF251500),
                ),
                onPressed: () => _showEnrollSheet(context, face),
                icon: const Icon(Icons.add_rounded),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showEnrollSheet(
    BuildContext context,
    RecognizedFace face,
  ) async {
    final viewModel = context.read<ScannerViewModel>();
    viewModel.pauseScanning();

    final String? name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B1C1F),
      builder: (_) => const NameEntrySheet(),
    );

    if (!context.mounted) {
      return;
    }

    if (name != null && name.trim().isNotEmpty) {
      await viewModel.enrollPerson(name: name, face: face);
    }

    viewModel.resumeScanning();
  }
}

class _TopPanel extends StatelessWidget {
  const _TopPanel({required this.faceCount});

  final int faceCount;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 20,
      right: 20,
      top: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Face Attendance',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.48),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.radar_rounded, size: 18),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    faceCount == 0
                        ? 'Looking for a face'
                        : '$faceCount face${faceCount == 1 ? '' : 's'} in frame',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({required this.attendance, required this.onSwitchCamera});

  final List<AttendanceEvent> attendance;
  final VoidCallback onSwitchCamera;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 20,
      right: 20,
      bottom: 20,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF081417).withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent Attendance',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Switch camera',
                  onPressed: onSwitchCamera,
                  icon: const Icon(Icons.cameraswitch_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (attendance.isEmpty)
              Text(
                'Recognized people will appear here after a successful match.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
              )
            else
              ...attendance
                  .take(4)
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: Color(0xFF36D29E),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              entry.personName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            _formatTime(entry.recognizedAt),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final int hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final String minute = dateTime.minute.toString().padLeft(2, '0');
    final String suffix = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 18),
          Text('Starting camera and recognition engine...'),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}
