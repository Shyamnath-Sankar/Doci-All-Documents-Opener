enum ViewerType {
  pdf,
  excel,
  office,
  image,
  text,
  unsupported,
}

class FileTypeDetector {
  static const Map<String, ViewerType> _extensionMap = {
    // PDF
    'pdf': ViewerType.pdf,

    // Office - Word
    'docx': ViewerType.office,
    'doc': ViewerType.office,
    'odt': ViewerType.office,
    'rtf': ViewerType.office,

    // Office - Excel
    'xlsx': ViewerType.excel,
    'xls': ViewerType.excel,
    'csv': ViewerType.excel,
    'ods': ViewerType.excel,

    // Office - PowerPoint
    'pptx': ViewerType.office,
    'ppt': ViewerType.office,
    'odp': ViewerType.office,

    // Images
    'jpg': ViewerType.image,
    'jpeg': ViewerType.image,
    'png': ViewerType.image,
    'gif': ViewerType.image,
    'webp': ViewerType.image,
    'bmp': ViewerType.image,
    'svg': ViewerType.image,
    'heic': ViewerType.image,
    'heif': ViewerType.image,

    // Text
    'txt': ViewerType.text,
    'md': ViewerType.text,
    'markdown': ViewerType.text,
    'log': ViewerType.text,
    'json': ViewerType.text,
    'xml': ViewerType.text,
    'html': ViewerType.text,
    'htm': ViewerType.text,
    'yaml': ViewerType.text,
    'yml': ViewerType.text,
  };

  static ViewerType detect(String filePath) {
    final ext = filePath.split('.').last.toLowerCase().trim();
    return _extensionMap[ext] ?? ViewerType.unsupported;
  }

  static String getExtension(String filePath) {
    return filePath.split('.').last.toLowerCase().trim();
  }

  static String getMimeType(String filePath) {
    final ext = getExtension(filePath);
    const mimeMap = {
      'pdf': 'application/pdf',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'doc': 'application/msword',
      'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'xls': 'application/vnd.ms-excel',
      'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'ppt': 'application/vnd.ms-powerpoint',
      'txt': 'text/plain',
      'csv': 'text/csv',
      'md': 'text/markdown',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
      'bmp': 'image/bmp',
    };
    return mimeMap[ext] ?? 'application/octet-stream';
  }

  static String getViewerLabel(ViewerType type) {
    switch (type) {
      case ViewerType.pdf:
        return 'PDF Viewer';
      case ViewerType.excel:
        return 'Spreadsheet Viewer';
      case ViewerType.office:
        return 'Document Viewer';
      case ViewerType.image:
        return 'Image Viewer';
      case ViewerType.text:
        return 'Text Viewer';
      case ViewerType.unsupported:
        return 'Unsupported';
    }
  }
}
