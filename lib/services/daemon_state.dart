import 'dart:convert';
import 'dart:io';

/// Runtime discovery shared by the UI process and the background daemon.
class SolasDaemonState {
  SolasDaemonState._();

  static String get _dataHome {
    final xdg = Platform.environment['XDG_DATA_HOME'];
    if (xdg != null && xdg.isNotEmpty) return xdg;
    final home = Platform.environment['HOME'];
    if (home != null && home.isNotEmpty) return '$home/.local/share';
    return Directory.systemTemp.path;
  }

  static String get pidFilePath =>
      '$_dataHome/solasflow_runtime/daemon.pid';

  static int? readPid() {
    try {
      final file = File(pidFilePath);
      if (!file.existsSync()) return null;
      final raw = file.readAsStringSync().trim();
      final pid = int.tryParse(raw);
      return pid != null && pid > 0 ? pid : null;
    } catch (_) {
      return null;
    }
  }

  static bool isProcessAlive(int pid) {
    if (pid <= 0) return false;
    if (Platform.isLinux) {
      final cmdline = File('/proc/$pid/cmdline');
      if (!cmdline.existsSync()) return false;
      try {
        final raw = cmdline.readAsStringSync().toLowerCase();
        return raw.contains('solasflow');
      } catch (_) {
        return false;
      }
    }
    try {
      final result = Process.runSync('kill', ['-0', '$pid']);
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  /// True while the headless executor daemon owns this user session.
  static bool get isDaemonRunning {
    final pid = readPid();
    return pid != null && pid != pidSelf && isProcessAlive(pid);
  }

  static int get pidSelf => pid;

  static Future<void> writePid() async {
    final file = File(pidFilePath);
    await file.parent.create(recursive: true);
    await file.writeAsString('$pid\n', flush: true);
  }

  static Future<void> clearPid() async {
    try {
      final file = File(pidFilePath);
      final current = readPid();
      if (current == pid && await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
  static String get _appDataRoot => '$_dataHome/com.atherpulse.solasflow';

  /// UI and daemon both use the normal desktop application ID, so their
  /// shared_preferences document lives in the same support directory.
  static String get preferencesFilePath {
    final exact = '$_appDataRoot/shared_preferences.json';
    if (File(exact).existsSync()) return exact;
    final root = Directory(_dataHome);
    if (root.existsSync()) {
      Directory? best;
      DateTime? bestTime;
      try {
        for (final entry in root.listSync(followLinks: false)) {
          if (entry is! Directory) continue;
          final name = entry.path.split(Platform.pathSeparator).last;
          if (!name.startsWith('com.atherpulse.solasflow')) continue;
          final file = File('${entry.path}/shared_preferences.json');
          if (!file.existsSync()) continue;
          final modified = file.lastModifiedSync();
          if (bestTime == null || modified.isAfter(bestTime)) {
            bestTime = modified;
            best = entry;
          }
        }
      } catch (_) {}
      if (best != null) return '${best.path}/shared_preferences.json';
    }
    return '$_appDataRoot/shared_preferences.json';
  }

  static Map<String, dynamic> readPreferencesRaw() {
    try {
      final file = File(preferencesFilePath);
      if (!file.existsSync()) return <String, dynamic>{};
      final text = file.readAsStringSync();
      if (text.trim().isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(text);
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  static Future<void> updatePreferences(Map<String, Object?> updates) async {
    final file = File(preferencesFilePath);
    final raw = readPreferencesRaw();
    var changed = false;
    for (final entry in updates.entries) {
      if (entry.value == null) {
        if (raw.remove(entry.key) != null) changed = true;
      } else if (raw[entry.key] != entry.value) {
        raw[entry.key] = entry.value;
        changed = true;
      }
    }
    if (!changed) return;
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.daemon.tmp');
    await tmp.writeAsString(jsonEncode(raw), flush: true);
    try {
      await tmp.rename(file.path);
    } catch (_) {
      // Rename can fail across filesystems; fall back to a direct write.
      await file.writeAsString(jsonEncode(raw), flush: true);
      if (await tmp.exists()) await tmp.delete();
    }
  }

}
