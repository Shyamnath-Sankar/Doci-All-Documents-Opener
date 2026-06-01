import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import '../utils/file_type_detector.dart';

class DeviceFile {
  final String path;
  final String name;
  final int sizeBytes;
  final DateTime modified;

  const DeviceFile({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.modified,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    if (sizeBytes < 1024 * 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(sizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String get extension => p.extension(path).replaceAll('.', '').toLowerCase();
}

class DeviceFilesService {
  static const _supportedExtensions = {
    'pdf', 'docx', 'doc', 'xlsx', 'xls', 'csv',
    'pptx', 'ppt', 'txt', 'md', 'jpg', 'jpeg',
    'png', 'gif', 'webp', 'bmp', 'odt', 'ods',
    'odp', 'rtf', 'log', 'json', 'xml', 'html',
    'yaml', 'yml', 'htm',
  };

  static List<DeviceFile> _cache = [];
  static DateTime? _cacheTime;
  static const _cacheDuration = Duration(minutes: 2);

  static bool get _cacheValid =>
      _cacheTime != null &&
      DateTime.now().difference(_cacheTime!) < _cacheDuration;

  static Future<bool> _hasPermission() async {
    if (!Platform.isAndroid) return true;
    if (await Permission.manageExternalStorage.isGranted) return true;
    if (await Permission.storage.isGranted) return true;
    final r = await Permission.storage.request();
    return r.isGranted;
  }

  static Future<List<DeviceFile>> getAllFiles({bool forceRefresh = false}) async {
    if (!forceRefresh && _cacheValid) return List.from(_cache);

    if (!await _hasPermission()) return [];

    final roots = await _getRoots();
    final files = <DeviceFile>[];

    for (final root in roots) {
      await _scan(Directory(root), files);
    }

    files.sort((a, b) => b.modified.compareTo(a.modified));
    _cache = files;
    _cacheTime = DateTime.now();
    return List.from(_cache);
  }

  static Future<List<String>> _getRoots() async {
    final roots = <String>[];
    // Primary external storage
    const primary = '/storage/emulated/0';
    if (Directory(primary).existsSync()) {
      for (final sub in [
        'Download', 'Downloads', 'Documents', 'DCIM',
        'Pictures', 'Movies', 'Music', 'Ringtones',
        'Notifications', 'Alarms', 'Podcasts',
      ]) {
        final d = '$primary/$sub';
        if (Directory(d).existsSync()) roots.add(d);
      }
      // Also scan root itself for top-level files
      roots.add(primary);
    }
    return roots;
  }

  static Future<void> _scan(Directory dir, List<DeviceFile> out) async {
    try {
      final entities = dir.listSync(followLinks: false);
      for (final entity in entities) {
        if (entity is File) {
          final ext = p.extension(entity.path).replaceAll('.', '').toLowerCase();
          if (_supportedExtensions.contains(ext)) {
            try {
              final stat = entity.statSync();
              out.add(DeviceFile(
                path: entity.path,
                name: p.basename(entity.path),
                sizeBytes: stat.size,
                modified: stat.modified,
              ));
            } catch (_) {}
          }
        } else if (entity is Directory) {
          final name = p.basename(entity.path);
          // Skip hidden and system dirs
          if (!name.startsWith('.') && name != 'Android') {
            await _scan(entity, out);
          }
        }
      }
    } catch (_) {}
  }

  static void invalidateCache() {
    _cacheTime = null;
  }

  static List<DeviceFile> filterByType(List<DeviceFile> files, String filter) {
    if (filter == 'All') return files;
    return files.where((f) {
      final t = FileTypeDetector.detect(f.path);
      final e = f.extension;
      switch (filter) {
        case 'PDF':    return t == ViewerType.pdf;
        case 'Word':   return t == ViewerType.office && !['pptx','ppt','odp'].contains(e);
        case 'Excel':  return t == ViewerType.excel;
        case 'PPT':    return t == ViewerType.office && ['pptx','ppt','odp'].contains(e);
        case 'Images': return t == ViewerType.image;
        case 'Text':   return t == ViewerType.text;
        default:       return true;
      }
    }).toList();
  }
}
