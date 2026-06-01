import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class FileService {
  /// Pick a file using the system file picker
  static Future<String?> pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'pdf', 'docx', 'doc', 'xlsx', 'xls', 'csv',
        'pptx', 'ppt', 'txt', 'md', 'jpg', 'jpeg',
        'png', 'gif', 'webp', 'bmp', 'odt', 'ods',
        'odp', 'rtf', 'log', 'json', 'xml', 'html',
        'yaml', 'yml',
      ],
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      return result.files.first.path;
    }
    return null;
  }

  /// Copy a file to app cache (useful for content:// URIs)
  static Future<String> copyToCache(String sourcePath) async {
    final cacheDir = await getTemporaryDirectory();
    final fileName = p.basename(sourcePath);
    final destPath = p.join(cacheDir.path, fileName);
    final sourceFile = File(sourcePath);
    await sourceFile.copy(destPath);
    return destPath;
  }

  /// Get the cache directory path
  static Future<String> getCacheDir() async {
    final dir = await getTemporaryDirectory();
    return dir.path;
  }

  /// Get app documents directory
  static Future<String> getAppDocDir() async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  /// Check if a file exists
  static bool fileExists(String path) => File(path).existsSync();

  /// Get file size in bytes
  static Future<int> getFileSize(String path) async {
    try {
      return await File(path).length();
    } catch (_) {
      return 0;
    }
  }

  /// Read file as bytes
  static Future<List<int>> readBytes(String path) async {
    return await File(path).readAsBytes();
  }

  /// Read file as string
  static Future<String> readAsString(String path) async {
    return await File(path).readAsString();
  }

  /// Write bytes to a file
  static Future<String> writeBytesToCache(String fileName, List<int> bytes) async {
    final cacheDir = await getTemporaryDirectory();
    final filePath = p.join(cacheDir.path, fileName);
    await File(filePath).writeAsBytes(bytes);
    return filePath;
  }
}
