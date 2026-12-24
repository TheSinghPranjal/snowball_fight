import 'dart:convert';

import 'package:hive_ce/hive.dart';

/// Where save snapshots live. Swappable for tests.
abstract interface class SaveStore {
  /// The newest readable snapshot, or null on first launch.
  Map<String, dynamic>? read();
  Future<void> write(Map<String, dynamic> data);
  Future<void> clear();
}

/// Hive-backed store that keeps the previous snapshot as a backup.
///
/// Hive appends and checksums each record, so an app kill mid-write leaves the
/// last complete snapshot in place.
class HiveSaveStore implements SaveStore {
  HiveSaveStore(this._box);

  static const String boxName = 'snowball_save';
  static const String _main = 'main';
  static const String _backup = 'backup';

  final Box<String> _box;

  static Future<HiveSaveStore> open(String directory) async {
    Hive.init(directory);
    return HiveSaveStore(await Hive.openBox<String>(boxName));
  }

  @override
  Map<String, dynamic>? read() => _decode(_box.get(_main)) ?? _decode(_box.get(_backup));

  static Map<String, dynamic>? _decode(String? source) {
    if (source == null) return null;
    try {
      final value = jsonDecode(source);
      return value is Map<String, dynamic> ? value : null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    final previous = _box.get(_main);
    await _box.putAll({
      _main: jsonEncode(data),
      if (_decode(previous) != null) _backup: previous!,
    });
    await _box.flush();
  }

  @override
  Future<void> clear() async {
    await _box.clear();
    await _box.flush();
  }
}

class MemorySaveStore implements SaveStore {
  MemorySaveStore([this.data]);

  Map<String, dynamic>? data;
  int writes = 0;

  @override
  Map<String, dynamic>? read() => data;

  @override
  Future<void> write(Map<String, dynamic> value) async {
    writes++;
    // Round-trip through JSON so tests catch values that cannot be stored.
    data = jsonDecode(jsonEncode(value)) as Map<String, dynamic>;
  }

  @override
  Future<void> clear() async => data = null;
}
