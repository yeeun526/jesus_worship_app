import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart' as fb_storage;
import 'package:file_picker/file_picker.dart';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final fb_storage.FirebaseStorage _storage =
      fb_storage.FirebaseStorage.instance;

  FirestoreService();

  // ──────────────────────────────── Videos ─────────────────────────────────

  /// 경로/bytes 모두 대응 + 진행률 콜백 + storagePath 저장 (Web/모바일 겸용)
  Future<void> addVideo({
    required Map<String, dynamic> data, // 최소: {'title': ...}
    required PlatformFile file,
    void Function(double progress)? onProgress,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = file.name.replaceAll(RegExp(r'[^\w\.\-]'), '_');
    final storagePath = 'videos/${timestamp}_$safeName';

    final ext = (file.extension ?? '').toLowerCase();
    final contentType = _guessVideoContentType(ext);

    final ref = _storage.ref(storagePath);
    final meta = fb_storage.SettableMetadata(contentType: contentType);

    fb_storage.UploadTask task;

    if (kIsWeb) {
      if (file.bytes == null) {
        throw Exception('웹에서는 withData:true가 필요합니다 (bytes가 null).');
      }
      task = ref.putData(file.bytes!, meta);
    } else {
      final path = file.path;
      if (path != null && path.isNotEmpty) {
        try {
          final f = File(path);
          if (await f.exists()) {
            task = ref.putFile(f, meta);
          } else if (file.bytes != null) {
            task = ref.putData(file.bytes!, meta);
          } else {
            final bytes = await File(path).readAsBytes();
            task = ref.putData(bytes, meta);
          }
        } catch (_) {
          if (file.bytes == null) {
            throw Exception('동영상 파일을 열 수 없습니다. bytes가 필요합니다.');
          }
          task = ref.putData(file.bytes!, meta);
        }
      } else {
        if (file.bytes == null) {
          throw Exception('동영상 파일 데이터가 없습니다. (bytes/path 모두 null)');
        }
        task = ref.putData(file.bytes!, meta);
      }
    }

    if (onProgress != null) {
      task.snapshotEvents.listen((s) {
        final t = s.totalBytes;
        if (t > 0) onProgress(s.bytesTransferred / t);
      });
    }

    final snap = await task.whenComplete(() {});
    final url = await snap.ref.getDownloadURL();

    await _db.collection('videos').add({
      'title': data['title'],
      'url': url,
      'ext': ext,
      'size': file.size,
      'storagePath': storagePath,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<String>> searchVideos(String q) async {
    final snap = await _db
        .collection('videos')
        .where('title', isGreaterThanOrEqualTo: q)
        .where('title', isLessThanOrEqualTo: q + '\uf8ff')
        .get();
    return snap.docs.map((d) => d.data()['title'] as String).toList();
  }

  Future<bool> videoExists(String title) async {
    final snap =
        await _db.collection('videos').where('title', isEqualTo: title).get();
    return snap.docs.isNotEmpty;
  }

  Future<List<Map<String, dynamic>>> fetchVideos() async {
    try {
      final snapshot = await _db.collection('videos').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'],
          'url': data['url'],
        };
      }).toList();
    } catch (e) {
      throw Exception('동영상 목록 가져오기 실패: $e');
    }
  }

  /// Firestore 문서 + Storage 원본 동시 삭제
  Future<void> deleteVideo(String videoId, String videoUrl) async {
    try {
      final docRef = _db.collection('videos').doc(videoId);
      final doc = await docRef.get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final storagePath = data['storagePath'] as String?;
        try {
          if (storagePath != null && storagePath.isNotEmpty) {
            await _storage.ref(storagePath).delete();
          } else if (videoUrl.isNotEmpty) {
            await _storage.refFromURL(videoUrl).delete();
          }
        } catch (_) {
          // Storage 삭제 실패해도 Firestore 문서는 지움
        }
      }
      await _db.collection('videos').doc(videoId).delete();
    } catch (e) {
      throw Exception('동영상 삭제 실패: $e');
    }
  }

  // ──────────────────────────────── Helpers ────────────────────────────────

  String _guessVideoContentType(String ext) {
    switch (ext) {
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'webm':
        return 'video/webm';
      default:
        return 'application/octet-stream';
    }
  }
}
