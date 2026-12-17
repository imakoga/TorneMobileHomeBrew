/// Legacy DTCP test helpers and SRM persistence.
library;

import 'dart:typed_data';

import '../errors.dart';
import '../store/registration_store.dart';
import 'ake.dart';
import 'dtcp_crypto.dart';
import 'srm.dart';

/// Credential access used by the retained DTCP test code.
abstract interface class CredentialStore {
  /// The stored pair, or null when nothing has been imported.
  /// Throws a validation error when stored bytes no longer verify
  /// (corrupted vault contents).
  Future<DeviceCredentials?> load();

  /// Validates and stores [certificate] + [privateKey]. An existing
  /// pair is removed first, so a failed import never leaves a
  /// half-written pair behind.
  Future<void> save({
    required List<int> certificate,
    required List<int> privateKey,
  });

  /// Whether [certificate] + [privateKey] would pass the same
  /// validation [save] applies, without storing anything. The
  /// Downloads scan (plan 127) lists only files that can actually
  /// be imported, and routing its check through the store keeps
  /// the listing and the save from ever disagreeing about what a
  /// genuine pair is.
  bool validates({
    required List<int> certificate,
    required List<int> privateKey,
  });

  /// Removes the pair from the vault.
  Future<void> delete();

  Future<bool> get hasCredentials;
}

/// Non-sensitive facts the settings UI may show about the stored
/// pair: identifiers and a fingerprint, never key material.
class CredentialSummary {
  const CredentialSummary({
    required this.deviceIdHex,
    required this.certificateSha1Hex,
  });

  /// 5-byte device ID from the certificate, hex.
  final String deviceIdHex;

  /// SHA-1 fingerprint of the (public) certificate.
  final String certificateSha1Hex;

  static CredentialSummary of(DeviceCredentials credentials) =>
      CredentialSummary(
        deviceIdHex: credentials.deviceId
            .toRadixString(16)
            .padLeft(10, '0')
            .toUpperCase(),
        certificateSha1Hex: bytesToHex(sha1Bytes(credentials.certificate))
            .toUpperCase(),
      );
}

/// Test-only in-memory store (same validation behaviour).
class InMemoryCredentialStore implements CredentialStore {
  InMemoryCredentialStore({this.authorityKeys = const []});

  final List<Uint8List> authorityKeys;
  DeviceCredentials? _credentials;

  @override
  Future<DeviceCredentials?> load() async => _credentials;

  @override
  Future<void> save({
    required List<int> certificate,
    required List<int> privateKey,
  }) async {
    final validated = DeviceCredentials(
      certificate: certificate,
      privateKey: privateKey,
      authorityKeys: authorityKeys,
    );
    _credentials = validated;
  }

  @override
  bool validates({
    required List<int> certificate,
    required List<int> privateKey,
  }) {
    try {
      DeviceCredentials(
        certificate: certificate,
        privateKey: privateKey,
        authorityKeys: authorityKeys,
      );
      return true;
    } on NasneError {
      return false;
    }
  }

  @override
  Future<void> delete() async => _credentials = null;

  @override
  Future<bool> get hasCredentials async => _credentials != null;
}

/// SRM persistence in a key-value store. The SRM is DTLA-signed
/// public data (plan 26.4), unlike the credential pair. Since
/// plan 96 the store behind this is the SRM's own file: the SRM
/// is DTCP protocol state (a revocation list) rewritten during
/// AKE — neither a user setting nor a display cache — so it no
/// longer shares a file with either.
class KeyValueSrmStore implements SrmStore {
  KeyValueSrmStore(this._store);

  final KeyValueStore _store;

  /// The key the SRM is stored under; the split migration
  /// (app/bootstrap.dart, plan 96) moves this key out of the
  /// legacy shared settings file.
  static const String storageKey = 'dtcp_srm';

  @override
  Future<Srm?> load() async {
    final raw = await loadRaw();
    if (raw == null) return null;
    try {
      return Srm.parse(raw);
    } on NasneError {
      return null; // A stored SRM that no longer verifies is dropped.
    }
  }

  @override
  Future<Uint8List?> loadRaw() async {
    final hex = await _store.read(storageKey);
    if (hex == null || hex.isEmpty) return null;
    return hexToBytes(hex);
  }

  @override
  Future<void> save(Uint8List raw, Srm srm) async {
    await _store.write(storageKey, bytesToHex(raw));
  }
}
