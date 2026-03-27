import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'features/attendance/data/datasources/local_database.dart';
import 'features/attendance/data/repositories/attendance_repository.dart';
import 'features/attendance/data/services/face_embedding_service.dart';
import 'features/attendance/data/services/live_face_recognizer.dart';
import 'features/attendance/presentation/view_models/scanner_view_model.dart';
import 'features/attendance/presentation/views/scanner_page.dart';

class FacialRecognitionApp extends StatelessWidget {
  const FacialRecognitionApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!(Platform.isAndroid || Platform.isIOS)) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Face Attendance',
        theme: AppTheme.build(),
        home: const _UnsupportedPlatformPage(),
      );
    }

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(
          create: (_) => AttendanceRepository(localDatabase: LocalDatabase()),
        ),
        RepositoryProvider(
          create: (_) =>
              LiveFaceRecognizer(embeddingService: FaceEmbeddingService()),
        ),
      ],
      child: Builder(
        builder: (context) {
          return BlocProvider(
            create: (_) => ScannerViewModel(
              repository: context.read<AttendanceRepository>(),
              recognizer: context.read<LiveFaceRecognizer>(),
            )..initialize(),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'Face Attendance',
              theme: AppTheme.build(),
              home: const ScannerPage(),
            ),
          );
        },
      ),
    );
  }
}

class _UnsupportedPlatformPage extends StatelessWidget {
  const _UnsupportedPlatformPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'This app is intended to run on Android and iOS only.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
