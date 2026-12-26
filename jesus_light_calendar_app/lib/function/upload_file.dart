import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// 올리려고 고른 파일
class UploadFile {
  const UploadFile(
      {required this.path, required this.name, required this.size});

  final String path;
  final String name;
  final int size;

  String get extension =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  /// "6.2MB"
  String get sizeLabel => size < 1024 * 1024
      ? '${(size / 1024).toStringAsFixed(1)}KB'
      : '${(size / (1024 * 1024)).toStringAsFixed(1)}MB';
}

/// 올릴 수 있는 형식과 크기
class UploadLimit {
  const UploadLimit({
    required this.extensions,
    required this.maxMegabytes,
    required this.type,
  });

  static const audio = UploadLimit(
    extensions: ['mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac'],
    maxMegabytes: 50,
    type: FileType.audio,
  );

  final List<String> extensions;
  final int maxMegabytes;
  final FileType type;

  String get extensionLabel => extensions.join(', ').toUpperCase();

  /// 올릴 수 없는 파일이면 이유. 올릴 수 있으면 null이다.
  String? errorOf(UploadFile file) {
    if (!extensions.contains(file.extension)) {
      return '지원하지 않는 파일 형식입니다.\n$extensionLabel 파일을 선택해 주세요.';
    }
    if (file.size > maxMegabytes * 1024 * 1024) {
      return '${maxMegabytes}MB까지 올릴 수 있습니다.\n더 작은 파일을 선택해 주세요.';
    }
    return null;
  }
}

/// 휴대폰의 파일 선택 화면을 연다. 고르지 않고 닫으면 null이다.
Future<UploadFile?> pickUploadFile(UploadLimit limit) async {
  // 안드로이드에서 확장자로 거르면 M4A처럼 휴대폰마다 종류가 다르게 적힌 파일을
  // 고를 수 없다. 소리 파일을 모두 보여주고, 형식은 고른 뒤에 확인한다.
  final byType = defaultTargetPlatform == TargetPlatform.android;
  final result = await FilePicker.platform.pickFiles(
    type: byType ? limit.type : FileType.custom,
    allowedExtensions: byType ? null : limit.extensions,
  );
  final file = result?.files.firstOrNull;
  if (file?.path == null) return null;
  return UploadFile(path: file!.path!, name: file.name, size: file.size);
}
