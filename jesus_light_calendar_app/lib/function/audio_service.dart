import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'audio.dart';
import 'upload_file.dart';

/// 음원에 관해 Firebase와 직접 주고받는 일만 한다.
/// 파일은 저장소에, 제목과 주소는 `audios` 자료에 있다.
class AudioService {
  CollectionReference<Map<String, dynamic>> get _audios =>
      FirebaseFirestore.instance.collection('audios');

  /// 기본값은 인터넷이 끊겨도 10분까지 다시 시도한다. 실패를 빨리 알 수 있게 줄인다.
  FirebaseStorage get _storage => FirebaseStorage.instance
    ..setMaxUploadRetryTime(const Duration(seconds: 30))
    ..setMaxOperationRetryTime(const Duration(seconds: 15));

  /// 최근에 올린 것부터
  Future<List<Audio>> load() async {
    // 인터넷이 없으면 재생할 수 없으므로, 휴대폰에 저장된 목록을 보여주지 않는다.
    final snapshot = await _audios
        .orderBy('createdAt', descending: true)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return [
      for (final doc in snapshot.docs)
        Audio(
          id: doc.id,
          title: doc.data()['title'] as String? ?? '',
          url: doc.data()['url'] as String? ?? '',
        ),
    ];
  }

  /// [onProgress]에 0부터 1까지 알려 준다.
  Future<Audio> upload({
    required String title,
    required UploadFile file,
    required void Function(double progress) onProgress,
  }) async {
    final safeName = file.name.replaceAll(RegExp(r'[^\w.\-]'), '_');
    final path = 'audios/${DateTime.now().millisecondsSinceEpoch}_$safeName';
    final ref = _storage.ref(path);
    final task = ref.putFile(
      File(file.path),
      SettableMetadata(contentType: _contentTypes[file.extension]),
    );
    final progress = task.snapshotEvents.listen(
      (event) {
        if (event.totalBytes > 0) {
          onProgress(event.bytesTransferred / event.totalBytes);
        }
      },
      onError: (_) {}, // 실패는 아래의 task가 알린다.
    );
    try {
      await task;
    } finally {
      await progress.cancel();
    }

    try {
      final url = await ref.getDownloadURL();
      final doc = _audios.doc();
      await FirebaseFirestore.instance.runTransaction(
        (transaction) async => transaction.set(doc, {
          'title': title,
          'url': url,
          'ext': file.extension,
          'size': file.size,
          'storagePath': path,
          'createdAt': FieldValue.serverTimestamp(),
        }),
        timeout: const Duration(seconds: 10),
      );
      return Audio(id: doc.id, title: title, url: url);
    } catch (_) {
      // 목록에 없는 파일이 저장소에 남지 않게 한다.
      await ref.delete().catchError((_) {});
      rethrow;
    }
  }

  /// 파일을 먼저 지운다. 파일이 지워지지 않으면 목록에도 남겨 다시 지울 수 있게 한다.
  Future<void> delete(String id) async {
    final doc = await _audios
        .doc(id)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    final path = doc.data()?['storagePath'] as String? ?? '';
    final url = doc.data()?['url'] as String? ?? '';
    if (path.isNotEmpty || url.isNotEmpty) {
      try {
        // 예전에 올린 음원에는 저장소의 위치 대신 주소만 있을 수 있다.
        await (path.isNotEmpty ? _storage.ref(path) : _storage.refFromURL(url))
            .delete();
      } on FirebaseException catch (error) {
        if (error.code != 'object-not-found') rethrow; // 이미 지워진 파일
      }
    }
    await FirebaseFirestore.instance.runTransaction(
      (transaction) async => transaction.delete(_audios.doc(id)),
      timeout: const Duration(seconds: 10),
    );
  }
}

const _contentTypes = {
  'mp3': 'audio/mpeg',
  'wav': 'audio/wav',
  'm4a': 'audio/mp4',
  'aac': 'audio/aac',
  'ogg': 'audio/ogg',
  'flac': 'audio/flac',
};
