import 'package:flutter/foundation.dart';

import 'drive_folder.dart';

/// Stub with the public API of the Drive sync controller. The `drive-sync`
/// branch replaces the body; the settings tile depends only on this surface.
enum DriveSyncPhase { unsupported, off, working, ready, failed }

class DriveSyncController extends ChangeNotifier {
  DriveSyncPhase phase = DriveSyncPhase.unsupported;
  DateTime? lastSync;
  String? account;
  String? error;
  DriveFailure? failure;

  Future<void> start() async {}
  Future<void> connect() async {}
  Future<void> syncNow() async {}
  Future<void> disconnect() async {}
}
