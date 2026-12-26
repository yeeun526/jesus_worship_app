import 'package:flutter/material.dart';

import '../../function/upload_file.dart';
import '../theme_design.dart';
import 'app_dialog_design.dart';

typedef PickFile = Future<UploadFile?> Function(UploadLimit limit);

/// 올릴 파일의 제목과 파일을 받는 창
class UploadDialog extends StatefulWidget {
  const UploadDialog({
    super.key,
    required this.title,
    required this.limit,
    this.pickFile = pickUploadFile,
  });

  final String title;
  final UploadLimit limit;
  final PickFile pickFile;

  @override
  State<UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<UploadDialog> {
  final _name = TextEditingController();
  UploadFile? _file;
  String? _error;
  bool _picking = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _picking = true);
    UploadFile? file;
    String? error;
    try {
      file = await widget.pickFile(widget.limit);
      if (file != null) error = widget.limit.errorOf(file);
    } catch (e) {
      debugPrint('파일 선택 실패: $e');
      error = '파일을 열지 못했습니다.\n다시 선택해 주세요.';
    }
    if (!mounted) return;
    setState(() {
      _picking = false;
      if (file == null && error == null) return; // 고르지 않고 닫았다.
      _error = error;
      _file = error == null ? file : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    final ready = file != null && _name.text.trim().isNotEmpty;
    return AppDialog(
      title: widget.title,
      actions: [
        DialogAction('취소', onPressed: () => Navigator.pop(context)),
        DialogAction(
          '확인',
          strong: true,
          onPressed: ready
              ? () => Navigator.pop(context, (_name.text.trim(), file))
              : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: '제목'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          Text(
            '지원 형식: ${widget.limit.extensionLabel}',
            style: const TextStyle(fontSize: 12, color: AppColors.label),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _picking ? null : _pick,
            icon: const Icon(Icons.attach_file, size: 18),
            label: const Text('파일 선택'),
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.error,
                  ),
                ),
              ),
            )
          else if (file != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                '${file.name} · ${file.sizeLabel}',
                style: const TextStyle(fontSize: 13, color: AppColors.label),
              ),
            ),
        ],
      ),
    );
  }
}
