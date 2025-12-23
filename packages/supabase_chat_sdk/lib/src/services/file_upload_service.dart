import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/exceptions.dart';
import '../core/result.dart';

/// Supported file types for upload.
enum FileType {
  image,
  video,
  audio,
  document,
  other;

  static FileType fromMimeType(String? mimeType) {
    if (mimeType == null) return FileType.other;

    if (mimeType.startsWith('image/')) return FileType.image;
    if (mimeType.startsWith('video/')) return FileType.video;
    if (mimeType.startsWith('audio/')) return FileType.audio;
    if (mimeType.startsWith('application/pdf') ||
        mimeType.startsWith('application/msword') ||
        mimeType.startsWith('application/vnd.') ||
        mimeType.startsWith('text/')) {
      return FileType.document;
    }
    return FileType.other;
  }

  static FileType fromExtension(String extension) {
    final ext = extension.toLowerCase().replaceAll('.', '');
    switch (ext) {
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
      case 'heic':
      case 'heif':
        return FileType.image;
      case 'mp4':
      case 'mov':
      case 'avi':
      case 'mkv':
      case 'webm':
        return FileType.video;
      case 'mp3':
      case 'wav':
      case 'aac':
      case 'm4a':
      case 'ogg':
        return FileType.audio;
      case 'pdf':
      case 'doc':
      case 'docx':
      case 'xls':
      case 'xlsx':
      case 'ppt':
      case 'pptx':
      case 'txt':
        return FileType.document;
      default:
        return FileType.other;
    }
  }

  String get bucketFolder {
    switch (this) {
      case FileType.image:
        return 'images';
      case FileType.video:
        return 'videos';
      case FileType.audio:
        return 'audio';
      case FileType.document:
        return 'documents';
      case FileType.other:
        return 'files';
    }
  }
}

/// Result of a file upload operation.
class UploadResult {
  final String path;
  final String publicUrl;
  final String fileName;
  final FileType fileType;
  final int fileSize;
  final String? mimeType;

  const UploadResult({
    required this.path,
    required this.publicUrl,
    required this.fileName,
    required this.fileType,
    required this.fileSize,
    this.mimeType,
  });

  @override
  String toString() =>
      'UploadResult(path: $path, publicUrl: $publicUrl, fileName: $fileName)';
}

/// Configuration for file uploads.
class UploadConfig {
  /// Maximum file size in bytes (default: 10MB).
  final int maxFileSize;

  /// Allowed file extensions (empty = allow all).
  final Set<String> allowedExtensions;

  /// Bucket name in Supabase Storage.
  final String bucketName;

  /// Whether to use unique file names to prevent overwrites.
  final bool useUniqueNames;

  /// URL expiration time for signed URLs (default: 1 hour).
  final Duration signedUrlExpiration;

  const UploadConfig({
    this.maxFileSize = 10 * 1024 * 1024, // 10MB
    this.allowedExtensions = const {},
    this.bucketName = 'chat-files',
    this.useUniqueNames = true,
    this.signedUrlExpiration = const Duration(hours: 1),
  });

  /// Default config for chat file uploads.
  static const chat = UploadConfig();

  /// Config for image uploads only.
  static const imagesOnly = UploadConfig(
    maxFileSize: 5 * 1024 * 1024, // 5MB
    allowedExtensions: {'jpg', 'jpeg', 'png', 'gif', 'webp'},
  );

  /// Config for document uploads.
  static const documentsOnly = UploadConfig(
    maxFileSize: 20 * 1024 * 1024, // 20MB
    allowedExtensions: {'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt'},
  );
}

/// Service for uploading and managing files in Supabase Storage.
class FileUploadService {
  final SupabaseClient _supabase;
  final String Function() _getCurrentUserId;
  final UploadConfig config;
  final _uuid = const Uuid();

  FileUploadService(
    this._supabase,
    this._getCurrentUserId, {
    this.config = const UploadConfig(),
  });

  /// Upload a file from path.
  Future<Result<UploadResult>> uploadFile(
    String filePath, {
    String? channelId,
    String? customFileName,
  }) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return Result.failure(
          const ValidationException('File does not exist'),
        );
      }

      final bytes = await file.readAsBytes();
      final fileName = customFileName ?? p.basename(filePath);

      return uploadBytes(
        bytes,
        fileName: fileName,
        channelId: channelId,
      );
    } catch (e) {
      return Result.failure(
        NetworkException('Failed to read file: $e', originalError: e),
      );
    }
  }

  /// Upload file from bytes.
  Future<Result<UploadResult>> uploadBytes(
    Uint8List bytes, {
    required String fileName,
    String? channelId,
    String? mimeType,
  }) async {
    // Validate file size
    if (bytes.length > config.maxFileSize) {
      return Result.failure(
        ValidationException(
          'File size exceeds maximum allowed (${config.maxFileSize ~/ 1024 ~/ 1024}MB)',
        ),
      );
    }

    // Validate extension
    final extension = p.extension(fileName).toLowerCase().replaceAll('.', '');
    if (config.allowedExtensions.isNotEmpty &&
        !config.allowedExtensions.contains(extension)) {
      return Result.failure(
        ValidationException(
          'File type not allowed. Allowed types: ${config.allowedExtensions.join(', ')}',
        ),
      );
    }

    try {
      final userId = _getCurrentUserId();
      final fileType = FileType.fromExtension(extension);

      // Generate unique file name if configured
      final uniqueFileName = config.useUniqueNames
          ? '${_uuid.v4()}_$fileName'
          : fileName;

      // Build storage path: userId/channelId/fileType/fileName
      final storagePath = _buildStoragePath(
        userId: userId,
        channelId: channelId,
        fileType: fileType,
        fileName: uniqueFileName,
      );

      // Upload to Supabase Storage
      await _supabase.storage.from(config.bucketName).uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(
              contentType: mimeType ?? _getMimeType(extension),
              upsert: !config.useUniqueNames,
            ),
          );

      // Get public URL
      final publicUrl = _supabase.storage
          .from(config.bucketName)
          .getPublicUrl(storagePath);

      return Result.success(UploadResult(
        path: storagePath,
        publicUrl: publicUrl,
        fileName: fileName,
        fileType: fileType,
        fileSize: bytes.length,
        mimeType: mimeType ?? _getMimeType(extension),
      ));
    } on StorageException catch (e) {
      return Result.failure(
        NetworkException('Upload failed: ${e.message}', originalError: e),
      );
    } catch (e) {
      return Result.failure(
        NetworkException('Upload failed: $e', originalError: e),
      );
    }
  }

  /// Get a signed URL for a file (for private buckets).
  Future<Result<String>> getSignedUrl(String path) async {
    try {
      final signedUrl = await _supabase.storage
          .from(config.bucketName)
          .createSignedUrl(path, config.signedUrlExpiration.inSeconds);

      return Result.success(signedUrl);
    } on StorageException catch (e) {
      return Result.failure(
        NetworkException('Failed to get signed URL: ${e.message}', originalError: e),
      );
    } catch (e) {
      return Result.failure(
        NetworkException('Failed to get signed URL: $e', originalError: e),
      );
    }
  }

  /// Delete a file from storage.
  Future<Result<bool>> deleteFile(String path) async {
    try {
      await _supabase.storage.from(config.bucketName).remove([path]);
      return const Result.success(true);
    } on StorageException catch (e) {
      return Result.failure(
        NetworkException('Failed to delete file: ${e.message}', originalError: e),
      );
    } catch (e) {
      return Result.failure(
        NetworkException('Failed to delete file: $e', originalError: e),
      );
    }
  }

  /// Delete multiple files from storage.
  Future<Result<int>> deleteFiles(List<String> paths) async {
    if (paths.isEmpty) return const Result.success(0);

    try {
      await _supabase.storage.from(config.bucketName).remove(paths);
      return Result.success(paths.length);
    } on StorageException catch (e) {
      return Result.failure(
        NetworkException('Failed to delete files: ${e.message}', originalError: e),
      );
    } catch (e) {
      return Result.failure(
        NetworkException('Failed to delete files: $e', originalError: e),
      );
    }
  }

  /// List files in a directory.
  Future<Result<List<FileObject>>> listFiles({
    String? channelId,
    FileType? fileType,
  }) async {
    try {
      final userId = _getCurrentUserId();
      var path = userId;

      if (channelId != null) {
        path = '$path/$channelId';
      }
      if (fileType != null) {
        path = '$path/${fileType.bucketFolder}';
      }

      final files = await _supabase.storage.from(config.bucketName).list(path: path);
      return Result.success(files);
    } on StorageException catch (e) {
      return Result.failure(
        NetworkException('Failed to list files: ${e.message}', originalError: e),
      );
    } catch (e) {
      return Result.failure(
        NetworkException('Failed to list files: $e', originalError: e),
      );
    }
  }

  /// Build storage path for a file.
  String _buildStoragePath({
    required String userId,
    String? channelId,
    required FileType fileType,
    required String fileName,
  }) {
    final parts = <String>[userId];

    if (channelId != null) {
      parts.add(channelId);
    }

    parts.add(fileType.bucketFolder);
    parts.add(fileName);

    return parts.join('/');
  }

  /// Get MIME type from file extension.
  String _getMimeType(String extension) {
    final ext = extension.toLowerCase();
    switch (ext) {
      // Images
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';

      // Videos
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'webm':
        return 'video/webm';

      // Audio
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'aac':
        return 'audio/aac';
      case 'm4a':
        return 'audio/mp4';
      case 'ogg':
        return 'audio/ogg';

      // Documents
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xls':
        return 'application/vnd.ms-excel';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'txt':
        return 'text/plain';

      default:
        return 'application/octet-stream';
    }
  }
}
