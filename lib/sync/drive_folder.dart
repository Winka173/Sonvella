import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

/// Why a Drive sync could not finish, in terms Settings can explain.
enum DriveFailure { offline, authNeeded, quota, canceled, other }

class DriveException implements Exception {
  const DriveException(this.failure, [this.detail = '']);
  final DriveFailure failure;
  final String detail;
  @override
  String toString() =>
      'DriveException($failure${detail.isEmpty ? '' : ': $detail'})';
}

/// Another device wrote the file after we read it.
class DriveConflict implements Exception {
  const DriveConflict();
}

class RemoteFile {
  const RemoteFile(this.bytes, this.version);
  final Uint8List bytes;
  final String version;
}

/// One file in the private app folder in the listener's own Drive.
abstract interface class AppFolder {
  Future<RemoteFile?> read(String name);

  /// Writes [bytes]; throws [DriveConflict] when the file's version is no
  /// longer [ifMatch] (or it appeared while [ifMatch] was null).
  Future<String> write(String name, Uint8List bytes, {String? ifMatch});
}

/// Access tokens for the private app folder in Google Drive.
abstract interface class DriveAuth {
  bool get supported =>
      // Web needs a Web OAuth client for the site's origin; add it when the
      // web build has a home, then allow kIsWeb here.
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);
  Future<String?> authorize();
  Future<String> token({bool fresh = false});
  Future<void> forget(String token);
  Future<void> revoke();
}

/// Google Sign-In authorization for `drive.appdata` only. Sonvella cannot see
/// any other file in the listener's Drive.
class GoogleDriveAuth implements DriveAuth {
  const GoogleDriveAuth();

  static const scope = 'https://www.googleapis.com/auth/drive.appdata';
  static bool _ready = false;

  @override
  bool get supported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  static Future<void> _init() async {
    if (_ready) return;
    await GoogleSignIn.instance.initialize();
    _ready = true;
  }

  /// Asks for the scope. Google's account chooser names the account, so
  /// Sonvella keeps no email of its own and returns null.
  @override
  Future<String?> authorize() async {
    await _init();
    final client = GoogleSignIn.instance.authorizationClient;
    try {
      await client.authorizeScopes([scope]);
      if (await client.authorizationForScopes([scope]) == null) {
        await client.authorizeScopes([scope]);
      }
      if (await client.authorizationForScopes([scope]) == null) {
        throw const DriveException(DriveFailure.canceled);
      }
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const DriveException(DriveFailure.canceled);
      }
      rethrow;
    }
    return null;
  }

  @override
  Future<void> revoke() async {
    try {
      await _init();
      await GoogleSignIn.instance.disconnect();
    } catch (e) {
      debugPrint('Drive revoke failed: $e');
    }
  }

  @override
  Future<String> token({bool fresh = false}) async {
    try {
      await _init();
      final auth = await GoogleSignIn.instance.authorizationClient
          .authorizationForScopes([scope]);
      if (auth == null) throw const DriveException(DriveFailure.authNeeded);
      return auth.accessToken;
    } on DriveException {
      rethrow;
    } catch (e) {
      throw DriveException(DriveFailure.authNeeded, '$e');
    }
  }

  @override
  Future<void> forget(String token) async {
    try {
      await GoogleSignIn.instance.authorizationClient.clearAuthorizationToken(
        accessToken: token,
      );
    } catch (_) {}
  }
}

/// Google Drive `appDataFolder` over the REST API.
class DriveAppFolder implements AppFolder {
  DriveAppFolder({http.Client? client, this._auth = const GoogleDriveAuth()})
    : _http = client ?? http.Client();

  static const _api = 'https://www.googleapis.com/drive/v3/files';
  static const _upload = 'https://www.googleapis.com/upload/drive/v3/files';

  final http.Client _http;
  final DriveAuth _auth;
  String? _token;

  Future<http.Response> _send(
    Future<http.Response> Function(Map<String, String> headers) call,
  ) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      if (_token == null || attempt > 0) {
        _token = await _auth.token(fresh: attempt > 0);
      }
      final token = _token!;
      final http.Response res;
      try {
        // A request that never answers used to hold the sync forever.
        res = await call({'Authorization': 'Bearer $token'})
            .timeout(const Duration(seconds: 45));
      } on http.ClientException catch (e) {
        throw DriveException(DriveFailure.offline, '$e');
      } on TimeoutException {
        throw const DriveException(DriveFailure.offline, 'timed out');
      }
      if (res.statusCode == 401 && attempt == 0) {
        await _auth.forget(token);
        _token = null;
        continue;
      }
      if (res.statusCode >= 200 && res.statusCode < 300) return res;
      if (res.statusCode == 401) {
        throw const DriveException(DriveFailure.authNeeded);
      }
      if (res.statusCode == 403 && res.body.contains('storageQuotaExceeded')) {
        throw const DriveException(DriveFailure.quota);
      }
      if (res.statusCode >= 500 || res.statusCode == 429) {
        throw DriveException(DriveFailure.offline, 'HTTP ${res.statusCode}');
      }
      throw DriveException(DriveFailure.other, 'HTTP ${res.statusCode}');
    }
    throw const DriveException(DriveFailure.authNeeded);
  }

  Future<({String id, String version})?> _find(String name) async {
    final uri = Uri.parse(_api).replace(
      queryParameters: {
        'spaces': 'appDataFolder',
        'q': "name = '${name.replaceAll("'", r"\'")}' and trashed = false",
        'fields': 'files(id, version)',
        'orderBy': 'modifiedTime desc',
        'pageSize': '1',
      },
    );
    final res = await _send((h) => _http.get(uri, headers: h));
    final files = (jsonDecode(res.body) as Map)['files'] as List? ?? const [];
    if (files.isEmpty) return null;
    final f = files.first as Map;
    return (id: f['id'] as String, version: '${f['version']}');
  }

  @override
  Future<RemoteFile?> read(String name) async {
    final file = await _find(name);
    if (file == null) return null;
    final res = await _send(
      (h) => _http.get(Uri.parse('$_api/${file.id}?alt=media'), headers: h),
    );
    return RemoteFile(res.bodyBytes, file.version);
  }

  @override
  Future<String> write(String name, Uint8List bytes, {String? ifMatch}) async {
    final current = await _find(name);
    if (current?.version != ifMatch) throw const DriveConflict();
    if (current != null) {
      final res = await _send(
        (h) => _http.patch(
          Uri.parse('$_upload/${current.id}?uploadType=media&fields=version'),
          headers: {...h, 'Content-Type': 'application/json'},
          body: bytes,
        ),
      );
      return '${(jsonDecode(res.body) as Map)['version']}';
    }
    const boundary = 'sonvella-sync-boundary';
    final meta = jsonEncode({
      'name': name,
      'parents': ['appDataFolder'],
    });
    final body = BytesBuilder()
      ..add(
        utf8.encode(
          '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n'
          '$meta\r\n'
          '--$boundary\r\n'
          'Content-Type: application/json\r\n\r\n',
        ),
      )
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    final res = await _send(
      (h) => _http.post(
        Uri.parse('$_upload?uploadType=multipart&fields=id,version'),
        headers: {
          ...h,
          'Content-Type': 'multipart/related; boundary=$boundary',
        },
        body: body.takeBytes(),
      ),
    );
    return '${(jsonDecode(res.body) as Map)['version']}';
  }
}
