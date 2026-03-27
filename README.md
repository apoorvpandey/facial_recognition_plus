# Facial Recognition Plus

Mobile Flutter attendance app that uses on-device face detection and face embeddings to recognize enrolled people in real time. The app opens directly into a live scanner, checks detected faces against a local database, shows the saved name for matches, and lets you enroll unknown faces with a `+` button.

## Features

- real-time face detection from the device camera
- local face recognition using `facenet.tflite`
- SQLite storage for enrolled people and attendance logs
- scanner-first UI with live name overlays
- quick enrollment flow for unknown faces
- `flutter_bloc` with an MVVM-style presentation layer
- Android and iOS support only

## Attendance Flow

1. Open the app and the scanner starts immediately.
2. When a face is detected, the app extracts an embedding on-device.
3. If the embedding matches a saved person, the overlay shows that person’s name.
4. If the face is unknown, a `+` button appears on the face box.
5. Tap `+`, enter the person’s name, and the face is stored locally for future recognition.
6. Matched recognitions are written to a local attendance log with a cooldown to avoid duplicate entries every frame.

## Tech Stack

- Flutter
- `camera`
- `google_mlkit_face_detection`
- `tflite_flutter`
- `sqflite`
- `flutter_bloc`

## Project Structure

```text
lib/
  app.dart
  core/
  features/attendance/
    data/
    domain/
    presentation/
```

## Supported Platforms

- Android
- iOS

Desktop and web are intentionally out of scope for this project.

## Setup

```bash
flutter pub get
flutter run
```

## Open Source Note

The application code in this repository is licensed under MIT.

Before publishing publicly, verify that you have redistribution rights for every bundled third-party asset, especially [`assets/facenet.tflite`](assets/facenet.tflite). If the model came from another project, review that project’s license and attribution requirements or replace the model with one you are explicitly allowed to redistribute.

## Security Note

This app uses local face detection plus embedding comparison. It is useful for attendance and demo scenarios, but it is not equivalent to Apple Face ID or Android secure face unlock, which rely on hardware-backed biometric systems.

## License

Licensed under the MIT License. See [LICENSE](LICENSE).
