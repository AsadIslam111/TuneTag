import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audiotags/audiotags.dart';
import '../models/track.dart';

class RenameResult {
  final bool success;
  final String message;
  final String? newPath;
  final bool isAlreadyNamed;

  RenameResult({
    required this.success,
    required this.message,
    this.newPath,
    this.isAlreadyNamed = false,
  });
}

class TaggerService {
  static const String prefKeyFolder = 'selected_music_folder';
  static const String prefKeyTemplate = 'rename_template';
  static String renameTemplate = '%artist% - %title%';

  static const MethodChannel _mediaScannerChannel =
      MethodChannel('com.tunetag.mp3tageditor/media_scanner');

  /// Scan file with Android MediaScanner so music players register changes
  static Future<void> scanMediaFile(String path) async {
    if (!Platform.isAndroid) return;
    try {
      await _mediaScannerChannel.invokeMethod('scanFile', {'path': path});
    } catch (_) {}
  }

  /// Load rename template from persistent storage
  static Future<void> loadRenameTemplate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(prefKeyTemplate);
      if (saved != null && saved.trim().isNotEmpty) {
        renameTemplate = saved.trim();
      }
    } catch (_) {}
  }

  /// Save rename template to persistent storage
  static Future<void> saveRenameTemplate(String template) async {
    try {
      renameTemplate = template.trim();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefKeyTemplate, renameTemplate);
    } catch (_) {}
  }

  /// Requests storage/audio permissions for Android
  static Future<bool> requestStoragePermission() async {
    if (!Platform.isAndroid) return true;

    // Check Android 13+ audio permission
    if (await Permission.audio.request().isGranted) {
      return true;
    }

    // Try standard storage permission (Android 12 and below)
    final status = await Permission.storage.request();
    return status.isGranted;
  }

  /// Lets the user pick their music directory using Android persistent SAF folder picker (with desktop fallback)
  static Future<String?> pickMusicFolder() async {
    try {
      await requestStoragePermission();
      String? selectedDirectory;

      if (Platform.isAndroid) {
        final safRes = await _mediaScannerChannel.invokeMapMethod<String, dynamic>(
          'pickSafDirectory',
          {'initialPath': '/storage/emulated/0/Music'},
        );
        selectedDirectory = safRes?['path'] as String?;
      } else {
        selectedDirectory = await FilePicker.getDirectoryPath(
          dialogTitle: 'Select your Music folder',
        );
      }

      if (selectedDirectory != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(prefKeyFolder, selectedDirectory);
      }
      return selectedDirectory;
    } catch (_) {
      return null;
    }
  }

  /// Gets previously saved music folder from SharedPreferences
  static Future<String?> getSavedMusicFolder() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(prefKeyFolder);
    if (saved != null && Directory(saved).existsSync()) {
      return saved;
    }

    // Default Android Music folder fallback
    const defaultAndroidMusic = '/storage/emulated/0/Music';
    if (Platform.isAndroid && Directory(defaultAndroidMusic).existsSync()) {
      return defaultAndroidMusic;
    }
    return null;
  }

  /// Supported audio file extensions (lowercase)
  static const Set<String> supportedExtensions = {
    '.mp3',
    '.flac',
    '.m4a',
    '.opus',
    '.ogg',
    '.wav',
    '.aac',
    '.oga',
  };

  /// Checks if a file path is a supported audio track
  static bool isSupportedAudioFile(String path) {
    final ext = p.extension(path).toLowerCase();
    return supportedExtensions.contains(ext);
  }

  /// Scans a directory for supported audio files and parses tags asynchronously without blocking UI thread
  static Future<List<Track>> scanMusicFolder(String folderPath) async {
    final dir = Directory(folderPath);
    if (!await dir.exists()) return [];

    final List<Track> tracks = [];

    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File && isSupportedAudioFile(entity.path)) {
          try {
            final track = await parseAudioFile(entity);
            tracks.add(track);
          } catch (_) {
            // Fallback for file read error
            final filename = p.basename(entity.path);
            tracks.add(Track(
              id: entity.path,
              filePath: entity.path,
              filename: filename,
              title: p.basenameWithoutExtension(filename),
            ));
          }
        }
      }
    } catch (_) {}

    return tracks;
  }

  /// Parses metadata for any supported audio file (with pure Dart ID3v2 fast path for MP3,
  /// and AudioTags.read for FLAC, OPUS, OGG, M4A, etc.)
  static Future<Track> parseAudioFile(File file) async {
    final ext = p.extension(file.path).toLowerCase();
    if (ext == '.mp3') {
      try {
        final mp3Track = await parseMp3File(file);
        if (mp3Track.title.isNotEmpty || mp3Track.artist.isNotEmpty || mp3Track.hasCover) {
          return mp3Track;
        }
      } catch (_) {}
    }

    // Use AudioTags library for other audio formats or as MP3 fallback
    try {
      final tag = await AudioTags.read(file.path);
      if (tag != null) {
        final stat = await file.stat();
        final sizeMb = (stat.size / (1024 * 1024)).toDouble();
        Uint8List? coverBytes;
        if (tag.pictures.isNotEmpty) {
          coverBytes = tag.pictures.first.bytes;
        }

        final durationFormatted = tag.duration != null && tag.duration! > 0
            ? '${(tag.duration! ~/ 60)}:${(tag.duration! % 60).toString().padLeft(2, '0')}'
            : '3:30';

        return Track(
          id: file.path,
          filePath: file.path,
          filename: p.basename(file.path),
          title: (tag.title ?? '').replaceAll('\u0000', '').trim(),
          artist: (tag.trackArtist ?? '').replaceAll('\u0000', '').trim(),
          album: (tag.album ?? '').replaceAll('\u0000', '').trim(),
          year: tag.year != null ? tag.year.toString().replaceAll('\u0000', '').trim() : '',
          genre: (tag.genre ?? '').replaceAll('\u0000', '').trim(),
          trackNo: tag.trackNumber != null ? tag.trackNumber.toString() : '',
          discNo: tag.discNumber != null ? tag.discNumber.toString() : '',
          lyrics: (tag.lyrics ?? '').replaceAll('\u0000', '').trim(),
          hasCover: coverBytes != null,
          coverBytes: coverBytes,
          sizeMb: double.parse(sizeMb.toStringAsFixed(1)),
          durationFormatted: durationFormatted,
          bitrate: 320,
        );
      }
    } catch (_) {}

    // Fallback to pure ID3v2 parser or basic info
    if (ext == '.mp3') {
      return await parseMp3File(file);
    }

    final stat = await file.stat();
    final filename = p.basename(file.path);
    return Track(
      id: file.path,
      filePath: file.path,
      filename: filename,
      title: p.basenameWithoutExtension(filename),
      sizeMb: double.parse((stat.size / (1024 * 1024)).toStringAsFixed(1)),
    );
  }

  /// Pure Dart ID3v2 reader for MP3
  static Future<Track> parseMp3File(File file) async {
    final filename = p.basename(file.path);
    final stat = await file.stat();
    final sizeMb = (stat.size / (1024 * 1024)).toDouble();

    String title = '';
    String artist = '';
    String album = '';
    String year = '';
    String genre = '';
    String trackNo = '';
    String lyrics = '';
    Uint8List? coverBytes;
    int detectedBitrate = 320;
    int? detectedDurationSec;

    RandomAccessFile? raf;
    try {
      raf = await file.open(mode: FileMode.read);
      final headerBytes = await raf.read(10);

      // Check ID3 header 'ID3'
      if (headerBytes.length >= 10 &&
          headerBytes[0] == 0x49 &&
          headerBytes[1] == 0x44 &&
          headerBytes[2] == 0x33) {
        final version = headerBytes[3];
        final tagSize = _parseSynchsafe(headerBytes, 6);

        if (tagSize > 0 && tagSize < 10 * 1024 * 1024) {
          final tagData = await raf.read(tagSize);
          int offset = 0;

          while (offset + 10 < tagData.length) {
            // Frame ID (4 chars)
            final frameId = String.fromCharCodes(tagData.sublist(offset, offset + 4));
            if (frameId.codeUnits.any((c) => c < 32 || c > 126)) break;

            // Frame size
            int frameSize = 0;
            if (version == 4) {
              frameSize = _parseSynchsafe(tagData, offset + 4);
            } else {
              // ID3v2.3 uses regular 32-bit big endian integer
              frameSize = (tagData[offset + 4] << 24) |
                          (tagData[offset + 5] << 16) |
                          (tagData[offset + 6] << 8) |
                          tagData[offset + 7];
            }

            offset += 10; // Skip frame header (4 ID + 4 Size + 2 Flags)
            if (frameSize <= 0 || offset + frameSize > tagData.length) break;

            final frameBytes = tagData.sublist(offset, offset + frameSize);

            if (frameId == 'TIT2') {
              title = _decodeTextFrame(frameBytes);
            } else if (frameId == 'TPE1') {
              artist = _decodeTextFrame(frameBytes);
            } else if (frameId == 'TALB') {
              album = _decodeTextFrame(frameBytes);
            } else if (frameId == 'TDRC' || frameId == 'TYER') {
              year = _decodeTextFrame(frameBytes);
              if (year.length > 4) year = year.substring(0, 4);
            } else if (frameId == 'TCON') {
              genre = _decodeTextFrame(frameBytes);
            } else if (frameId == 'TRCK') {
              trackNo = _decodeTextFrame(frameBytes);
            } else if (frameId == 'TLEN') {
              final tlenStr = _decodeTextFrame(frameBytes);
              final tlenMs = int.tryParse(tlenStr);
              if (tlenMs != null && tlenMs > 0) {
                detectedDurationSec = tlenMs ~/ 1000;
              }
            } else if (frameId == 'USLT') {
              lyrics = _decodeLyricsFrame(frameBytes);
            } else if (frameId == 'APIC' && coverBytes == null) {
              coverBytes = _decodeApicFrame(frameBytes);
            }

            offset += frameSize;
          }

          // Scan MPEG header right after ID3 tag for actual bitrate & duration
          final mpegInfo = _parseMpegAudioHeader(raf, 10 + tagSize, stat.size);
          if (mpegInfo != null) {
            detectedBitrate = mpegInfo.$1;
            detectedDurationSec ??= mpegInfo.$2;
          }
        }
      }
    } catch (_) {
    } finally {
      await raf?.close();
    }

    final durationFormatted = (detectedDurationSec != null && detectedDurationSec > 0)
        ? '${(detectedDurationSec ~/ 60)}:${(detectedDurationSec % 60).toString().padLeft(2, '0')}'
        : '3:30';

    return Track(
      id: file.path,
      filePath: file.path,
      filename: filename,
      title: title,
      artist: artist,
      album: album,
      year: year,
      genre: genre,
      trackNo: trackNo,
      lyrics: lyrics,
      hasCover: coverBytes != null,
      coverBytes: coverBytes,
      sizeMb: double.parse(sizeMb.toStringAsFixed(1)),
      durationFormatted: durationFormatted,
      bitrate: detectedBitrate,
    );
  }

  static (int bitrate, int durationSec)? _parseMpegAudioHeader(
      RandomAccessFile raf, int audioOffset, int fileSize) {
    try {
      raf.setPositionSync(audioOffset);
      final searchLength = min(65536, max(0, fileSize - audioOffset));
      if (searchLength < 4) return null;
      final searchBuffer = raf.readSync(searchLength);

      for (int i = 0; i <= searchBuffer.length - 4; i++) {
        if (searchBuffer[i] == 0xFF && (searchBuffer[i + 1] & 0xE0) == 0xE0) {
          final b2 = searchBuffer[i + 1];
          final b3 = searchBuffer[i + 2];
          final version = (b2 >> 3) & 3; // 3: MPEG 1, 2: MPEG 2, 0: MPEG 2.5
          final layer = (b2 >> 1) & 3; // 1: Layer III, 2: Layer II, 3: Layer I
          if (version == 1 || layer == 0) continue;

          final bitrateIdx = (b3 >> 4) & 15;
          if (bitrateIdx == 0 || bitrateIdx == 15) continue;

          int bitrateKbps = 0;
          if (version == 3 && layer == 1) {
            const rates = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320];
            bitrateKbps = rates[bitrateIdx];
          } else if ((version == 2 || version == 0) && layer == 1) {
            const rates = [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160];
            bitrateKbps = rates[bitrateIdx];
          } else {
            const rates = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320];
            bitrateKbps = rates[bitrateIdx];
          }

          if (bitrateKbps > 0) {
            final audioBytes = fileSize - (audioOffset + i);
            final durationSec = (audioBytes * 8) ~/ (bitrateKbps * 1000);
            return (bitrateKbps, durationSec);
          }
        }
      }
    } catch (_) {}
    return null;
  }

  static int _parseSynchsafe(Uint8List bytes, int offset) {
    return ((bytes[offset] & 0x7F) << 21) |
           ((bytes[offset + 1] & 0x7F) << 14) |
           ((bytes[offset + 2] & 0x7F) << 7) |
           (bytes[offset + 3] & 0x7F);
  }

  static String _decodeTextFrame(Uint8List bytes) {
    if (bytes.length <= 1) return '';
    final encoding = bytes[0];
    final textBytes = bytes.sublist(1);

    try {
      String text;
      if (encoding == 3) {
        text = utf8.decode(textBytes, allowMalformed: true);
      } else if (encoding == 1 || encoding == 2) {
        // UTF-16 with Byte Order Mark (BOM) or native endianness
        final raw = Uint8List.fromList(textBytes);
        final charCodes = <int>[];
        bool isBigEndian = false;
        int start = 0;
        if (raw.length >= 2) {
          if (raw[0] == 0xFE && raw[1] == 0xFF) {
            isBigEndian = true;
            start = 2;
          } else if (raw[0] == 0xFF && raw[1] == 0xFE) {
            isBigEndian = false;
            start = 2;
          }
        }
        for (int i = start; i + 1 < raw.length; i += 2) {
          final code = isBigEndian
              ? ((raw[i] << 8) | raw[i + 1])
              : ((raw[i + 1] << 8) | raw[i]);
          if (code != 0) charCodes.add(code);
        }
        text = String.fromCharCodes(charCodes);
      } else {
        text = latin1.decode(textBytes, allowInvalid: true);
      }
      return text.replaceAll('\u0000', '').trim();
    } catch (_) {
      return '';
    }
  }

  static String _decodeLyricsFrame(Uint8List bytes) {
    if (bytes.length < 5) return '';
    // Byte 0: encoding, Bytes 1-3: language (e.g. 'eng')
    int contentOffset = 4;
    // Skip descriptor until null terminator
    while (contentOffset < bytes.length && bytes[contentOffset] != 0) {
      contentOffset++;
    }
    contentOffset++; // Skip null byte
    if (contentOffset >= bytes.length) return '';

    return utf8.decode(bytes.sublist(contentOffset), allowMalformed: true).replaceAll('\u0000', '').trim();
  }

  static Uint8List? _decodeApicFrame(Uint8List bytes) {
    if (bytes.length < 32) return null;

    // Search for known image file headers (JPEG, PNG, WebP, GIF) within the APIC frame.
    // In ID3v2 APIC, header fields (encoding, mime, picType, description) precede the image.
    for (int i = 4; i < bytes.length - 16; i++) {
      // JPEG magic: FF D8 FF
      if (bytes[i] == 0xFF && bytes[i + 1] == 0xD8 && bytes[i + 2] == 0xFF) {
        final imgBytes = bytes.sublist(i);
        return imgBytes.length >= 64 ? imgBytes : null;
      }
      // PNG magic: 89 50 4E 47 (\x89PNG)
      if (bytes[i] == 0x89 && bytes[i + 1] == 0x50 && bytes[i + 2] == 0x4E && bytes[i + 3] == 0x47) {
        final imgBytes = bytes.sublist(i);
        return imgBytes.length >= 64 ? imgBytes : null;
      }
      // WebP magic: 'RIFF' .... 'WEBP'
      if (bytes[i] == 0x52 && bytes[i + 1] == 0x49 && bytes[i + 2] == 0x46 && bytes[i + 3] == 0x46 &&
          i + 11 < bytes.length &&
          bytes[i + 8] == 0x57 && bytes[i + 9] == 0x45 && bytes[i + 10] == 0x42 && bytes[i + 11] == 0x50) {
        final imgBytes = bytes.sublist(i);
        return imgBytes.length >= 64 ? imgBytes : null;
      }
      // GIF magic: 'GIF87a' or 'GIF89a'
      if (bytes[i] == 0x47 && bytes[i + 1] == 0x49 && bytes[i + 2] == 0x46 && bytes[i + 3] == 0x38) {
        final imgBytes = bytes.sublist(i);
        return imgBytes.length >= 64 ? imgBytes : null;
      }
    }

    return null;
  }

  static String generateFilename(Track track, {String? customTemplate}) {
    final pattern = customTemplate ?? renameTemplate;
    final artist = (track.artist.isNotEmpty ? track.artist : 'Unknown Artist').replaceAll('\u0000', '').trim();
    final title = (track.title.isNotEmpty ? track.title : track.displayTitle).replaceAll('\u0000', '').trim();
    final album = (track.album.isNotEmpty ? track.album : 'Unknown Album').replaceAll('\u0000', '').trim();
    final year = track.year.replaceAll('\u0000', '').trim();
    final rawTrackNo = track.trackNo.replaceAll('\u0000', '').trim();
    final trackNo = rawTrackNo.isNotEmpty ? rawTrackNo.split('/').first.padLeft(2, '0') : '01';

    String result = pattern
        .replaceAll('%artist%', artist)
        .replaceAll('%title%', title)
        .replaceAll('%album%', album)
        .replaceAll('%year%', year)
        .replaceAll('%track%', trackNo);

    result = result.replaceAll(RegExp(r'[\\/*?:"<>|\x00]'), '').trim();
    result = result.replaceAll(RegExp(r'[.\s]+$'), '');
    if (result.isEmpty) result = 'Untitled';

    // Preserve the original extension (e.g. .opus, .flac, .m4a, .mp3)
    final originalExt = p.extension(track.filePath).toLowerCase();
    final ext = originalExt.isNotEmpty ? originalExt : '.mp3';
    return '$result$ext';
  }

  static Future<bool> writeTags(Track track) async {
    final pictures = <Picture>[];
    if (track.coverBytes != null && track.coverBytes!.isNotEmpty) {
      pictures.add(Picture(
        pictureType: PictureType.coverFront,
        bytes: track.coverBytes!,
      ));
    }

    final tag = Tag(
      title: track.title.isNotEmpty ? track.title : null,
      trackArtist: track.artist.isNotEmpty ? track.artist : null,
      album: track.album.isNotEmpty ? track.album : null,
      year: int.tryParse(track.year.replaceAll('\u0000', '').trim()),
      genre: track.genre.isNotEmpty ? track.genre : null,
      trackNumber: int.tryParse(track.trackNo.replaceAll('\u0000', '').split('/').first.trim()),
      discNumber: int.tryParse(track.discNo.replaceAll('\u0000', '').split('/').first.trim()),
      lyrics: track.lyrics.isNotEmpty ? track.lyrics : null,
      pictures: pictures,
    );

    try {
      await AudioTags.write(track.filePath, tag);
      await scanMediaFile(track.filePath);
      track.invalidateCache();
      return true;
    } catch (e) {
      debugPrint('Direct tag write failed ($e); checking Android MediaStore fallback...');
      if (!Platform.isAndroid) return false;

      // Play-policy compliant Android 11+ Scoped Storage fallback:
      // Write tags to an app-owned cache copy, then overwrite via MediaStore.createWriteRequest().
      File? tempFile;
      try {
        final origFile = File(track.filePath);
        if (!await origFile.exists()) return false;

        final ext = p.extension(track.filePath).isNotEmpty
            ? p.extension(track.filePath).toLowerCase()
            : '.mp3';
        final tempPath = p.join(
          Directory.systemTemp.path,
          'tunetag_edit_${DateTime.now().microsecondsSinceEpoch}$ext',
        );
        tempFile = await origFile.copy(tempPath);
        await AudioTags.write(tempFile.path, tag);

        final overwritten = await _mediaScannerChannel.invokeMethod<bool>(
          'overwriteMediaFile',
          {'targetPath': track.filePath, 'sourcePath': tempFile.path},
        );
        if (overwritten == true) {
          track.invalidateCache();
          return true;
        }
      } catch (fallbackErr) {
        debugPrint('MediaStore tag write fallback failed: $fallbackErr');
      } finally {
        try {
          if (tempFile != null && await tempFile.exists()) {
            await tempFile.delete();
          }
        } catch (_) {}
      }
      return false;
    }
  }

  static String? _sanitizeTargetFilename(Track track, String newFilename) {
    String cleaned = newFilename.replaceAll(RegExp(r'[\\/*?:"<>|\x00]'), '').trim();
    if (cleaned.isEmpty) return null;

    final originalExt = p.extension(track.filePath).toLowerCase();
    final fallbackExt = originalExt.isNotEmpty ? originalExt : '.mp3';
    if (!cleaned.contains('.')) {
      cleaned = '$cleaned$fallbackExt';
    } else {
      final newExt = p.extension(cleaned).toLowerCase();
      if (!supportedExtensions.contains(newExt)) {
        cleaned = '$cleaned$fallbackExt';
      }
    }
    return cleaned;
  }

  static Future<bool> _ensureAndroidReadPermission() async {
    if (!Platform.isAndroid) return true;
    final hasAudio = await Permission.audio.isGranted;
    final hasStorage = await Permission.storage.isGranted;
    if (hasAudio || hasStorage) return true;

    final audioReq = await Permission.audio.request();
    if (audioReq.isGranted) return true;
    final storageReq = await Permission.storage.request();
    return storageReq.isGranted;
  }

  static Future<RenameResult> renameFile(Track track, String newFilename) async {
    final cleaned = _sanitizeTargetFilename(track, newFilename);
    if (cleaned == null) {
      return RenameResult(
        success: false,
        message: 'Invalid filename: name cannot be empty.',
      );
    }

    if (track.filename == cleaned) {
      return RenameResult(
        success: true,
        isAlreadyNamed: true,
        message: 'File is already named "$cleaned".',
      );
    }

    if (!await _ensureAndroidReadPermission()) {
      return RenameResult(
        success: false,
        message: 'Storage permission is required on Android to rename audio files.',
      );
    }

    try {
      final file = File(track.filePath);
      final parentDir = file.parent.path;
      final newPath = p.join(parentDir, cleaned);

      if (!await file.exists()) {
        final oldName = track.filename;
        track.filePath = newPath;
        track.filename = cleaned;
        track.invalidateCache();
        return RenameResult(
          success: true,
          newPath: newPath,
          message: 'Renamed "$oldName" to "$cleaned" (in-session track).',
        );
      }

      if (newPath != track.filePath && await File(newPath).exists()) {
        return RenameResult(
          success: false,
          message: 'A file named "$cleaned" already exists in this folder.',
        );
      }

      final oldPath = track.filePath;
      final oldName = track.filename;
      String finalPath = newPath;

      try {
        await file.rename(newPath);
        await scanMediaFile(oldPath);
        await scanMediaFile(newPath);
      } catch (directErr) {
        if (Platform.isAndroid) {
          // Use Play-compliant MediaStore.createWriteRequest + ContentResolver DISPLAY_NAME rename
          final nativeRes = await _mediaScannerChannel.invokeMapMethod<String, dynamic>(
            'renameMediaFile',
            {'oldPath': oldPath, 'newName': cleaned},
          );
          if (nativeRes != null && nativeRes['success'] == true) {
            finalPath = (nativeRes['newPath'] as String?) ?? newPath;
          } else if (nativeRes != null && nativeRes['cancelled'] == true) {
            return RenameResult(
              success: false,
              message: 'Rename cancelled: storage write authorization was not granted.',
            );
          } else {
            final errMsg = nativeRes?['error']?.toString() ?? directErr.toString();
            return RenameResult(
              success: false,
              message: 'Could not rename file: $errMsg',
            );
          }
        } else {
          await file.copy(newPath);
          await file.delete();
        }
      }

      track.filePath = finalPath;
      track.filename = p.basename(finalPath);
      track.invalidateCache();

      return RenameResult(
        success: true,
        newPath: finalPath,
        message: 'Successfully renamed "$oldName" to "${track.filename}".',
      );
    } catch (e) {
      return RenameResult(
        success: false,
        message: 'Failed to rename file: $e',
      );
    }
  }

  /// Batch-renames tracks cleanly, issuing at most ONE Android 11+ MediaStore write request prompt.
  static Future<({int renamed, int alreadyNamed, int failed, bool cancelled})> batchRenameFiles(
    List<Track> tracks,
  ) async {
    int renamed = 0;
    int alreadyNamed = 0;
    int failed = 0;
    bool cancelled = false;

    if (!await _ensureAndroidReadPermission()) {
      return (renamed: 0, alreadyNamed: 0, failed: tracks.length, cancelled: false);
    }

    final List<({Track track, String cleaned, String oldPath})> androidQueue = [];

    for (final track in tracks) {
      final proposed = generateFilename(track);
      final cleaned = _sanitizeTargetFilename(track, proposed);
      if (cleaned == null) {
        failed++;
        continue;
      }
      if (track.filename == cleaned) {
        alreadyNamed++;
        continue;
      }

      final file = File(track.filePath);
      final newPath = p.join(file.parent.path, cleaned);

      if (!await file.exists()) {
        track.filePath = newPath;
        track.filename = cleaned;
        track.invalidateCache();
        renamed++;
        continue;
      }

      if (newPath != track.filePath && await File(newPath).exists()) {
        failed++;
        continue;
      }

      try {
        final oldPath = track.filePath;
        await file.rename(newPath);
        await scanMediaFile(oldPath);
        await scanMediaFile(newPath);
        track.filePath = newPath;
        track.filename = cleaned;
        track.invalidateCache();
        renamed++;
      } catch (_) {
        if (Platform.isAndroid) {
          androidQueue.add((track: track, cleaned: cleaned, oldPath: track.filePath));
        } else {
          try {
            await file.copy(newPath);
            await file.delete();
            track.filePath = newPath;
            track.filename = cleaned;
            track.invalidateCache();
            renamed++;
          } catch (_) {
            failed++;
          }
        }
      }
    }

    if (androidQueue.isNotEmpty && Platform.isAndroid) {
      try {
        final itemsPayload = androidQueue
            .map((e) => {'id': e.track.id, 'oldPath': e.oldPath, 'newName': e.cleaned})
            .toList();
        final nativeRes = await _mediaScannerChannel.invokeMapMethod<String, dynamic>(
          'batchRenameMediaFiles',
          {'items': itemsPayload},
        );

        if (nativeRes != null && nativeRes['cancelled'] == true) {
          cancelled = true;
          failed += androidQueue.length;
        } else if (nativeRes != null && nativeRes['success'] == true) {
          final results = (nativeRes['results'] as List<dynamic>? ?? []);
          final byId = {for (final e in androidQueue) e.track.id: e.track};
          for (final entry in results) {
            final map = Map<String, dynamic>.from(entry as Map);
            final id = map['id'] as String?;
            final track = id != null ? byId[id] : null;
            if (map['success'] == true && track != null) {
              final finalPath = map['newPath'] as String?;
              if (finalPath != null && finalPath.isNotEmpty) {
                track.filePath = finalPath;
                track.filename = p.basename(finalPath);
                track.invalidateCache();
              }
              renamed++;
            } else {
              failed++;
            }
          }
        } else {
          failed += androidQueue.length;
        }
      } catch (_) {
        failed += androidQueue.length;
      }
    }

    return (renamed: renamed, alreadyNamed: alreadyNamed, failed: failed, cancelled: cancelled);
  }
}

