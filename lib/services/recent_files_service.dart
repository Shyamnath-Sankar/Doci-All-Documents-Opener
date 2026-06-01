import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class RecentFile {
  final String path;
  final String name;
  final int sizeBytes;
  final DateTime lastOpened;

  RecentFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.lastOpened,
  });

  Map<String, dynamic> toJson() => {
        'path': path,
        'name': name,
        'sizeBytes': sizeBytes,
        'lastOpened': lastOpened.toIso8601String(),
      };

  factory RecentFile.fromJson(Map<String, dynamic> json) => RecentFile(
        path: json['path'] as String,
        name: json['name'] as String,
        sizeBytes: json['sizeBytes'] as int,
        lastOpened: DateTime.parse(json['lastOpened'] as String),
      );

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    if (sizeBytes < 1024 * 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(sizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

class RecentFilesService {
  static const String _key = 'recent_files';
  static const int _maxFiles = 20;

  static Future<List<RecentFile>> getRecentFiles() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_key) ?? [];
    final files = <RecentFile>[];
    for (final jsonStr in jsonList) {
      try {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        final file = RecentFile.fromJson(map);
        // Only include files that still exist
        if (File(file.path).existsSync()) {
          files.add(file);
        }
      } catch (_) {}
    }
    return files;
  }

  static Future<void> addRecentFile(String filePath) async {
    final prefs = await SharedPreferences.getInstance();
    final file = File(filePath);
    int size = 0;
    try {
      size = await file.length();
    } catch (_) {}

    final recentFile = RecentFile(
      path: filePath,
      name: filePath.split('/').last,
      sizeBytes: size,
      lastOpened: DateTime.now(),
    );

    final jsonList = prefs.getStringList(_key) ?? [];
    // Remove existing entry for same path
    jsonList.removeWhere((item) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        return map['path'] == filePath;
      } catch (_) {
        return false;
      }
    });

    // Add to front
    jsonList.insert(0, jsonEncode(recentFile.toJson()));

    // Trim to max
    if (jsonList.length > _maxFiles) {
      jsonList.removeRange(_maxFiles, jsonList.length);
    }

    await prefs.setStringList(_key, jsonList);
  }

  static Future<void> removeRecentFile(String filePath) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_key) ?? [];
    jsonList.removeWhere((item) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        return map['path'] == filePath;
      } catch (_) {
        return false;
      }
    });
    await prefs.setStringList(_key, jsonList);
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
