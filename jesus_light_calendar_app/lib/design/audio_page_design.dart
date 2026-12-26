import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../function/audio.dart';
import '../function/audio_page_function.dart';
import '../function/upload_file.dart';
import '../function/user_provider.dart';
import 'theme_design.dart';
import 'widgets/app_dialog_design.dart';
import 'widgets/audio_player_design.dart';
import 'widgets/busy_overlay_design.dart';
import 'widgets/upload_dialog_design.dart';

/// 음원 페이지의 모양. 기능은 [AudioPageFunction]에 있다.
class AudioPage extends StatefulWidget {
  const AudioPage({super.key, this.function, this.pickFile = pickUploadFile});

  final AudioPageFunction? function;
  final PickFile pickFile;

  @override
  State<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage> {
  late final _function = widget.function ?? AudioPageFunction();
  late ScaffoldMessengerState _messenger;

  @override
  void initState() {
    super.initState();
    _function.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  @override
  void dispose() {
    _function.dispose(); // 페이지를 나가면 음원이 끊긴다.
    super.dispose();
  }

  void _toast(String text) => _messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _upload() async {
    final picked = await showDialog<(String, UploadFile)>(
      context: context,
      builder: (_) => UploadDialog(
        title: '오디오 업로드',
        limit: UploadLimit.audio,
        pickFile: widget.pickFile,
      ),
    );
    if (picked == null || !mounted) return;
    final done = await _function.upload(picked.$1, picked.$2);
    _toast(done ? '업로드 성공' : '음원을 올리지 못했습니다. 다시 시도해 주세요.');
  }

  Future<void> _delete(Audio audio) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: '음원 삭제',
        actions: [
          DialogAction('취소', onPressed: () => Navigator.pop(context)),
          DialogAction(
            '삭제',
            strong: true,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
        child: Text(
          '“${audio.title}” 음원을 삭제하시겠습니까?',
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
    if (sure != true || !mounted) return;
    final done = await _function.delete(audio);
    _toast(done ? '음원 삭제 완료' : '음원을 삭제하지 못했습니다. 다시 시도해 주세요.');
  }

  Future<void> _openCamera() async {
    if (!await _function.openCamera()) {
      _toast('카메라를 열지 못했습니다. 다시 시도해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = context.watch<UserProvider>().role == 'admin';
    return ListenableBuilder(
      listenable: _function,
      builder: (context, _) {
        final current = _function.current;
        final progress = _function.uploadProgress;
        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(
                titleSpacing: 0,
                title: const Text('음원 페이지'),
                actions: [
                  if (_function.canFilm)
                    IconButton(
                      tooltip: '카메라 열기',
                      onPressed: _openCamera,
                      icon: const Icon(Icons.photo_camera_outlined),
                    ),
                  const SizedBox(width: 4),
                ],
              ),
              floatingActionButton: isTeacher
                  ? FloatingActionButton(
                      tooltip: '음원 추가',
                      onPressed: _upload,
                      child: const Icon(Icons.add),
                    )
                  : null,
              body: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                      child: TextField(
                        onChanged: _function.search,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: '검색',
                          suffixIcon: IconButton(
                            tooltip: '검색',
                            onPressed: () => FocusScope.of(context).unfocus(),
                            icon: const Icon(Icons.search),
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: _list(isTeacher)),
                  ],
                ),
              ),
              bottomNavigationBar: current == null
                  ? null
                  : AudioPlayerBar(
                      function: _function,
                      audio: current,
                      isTeacher: isTeacher,
                      onDelete: () => _delete(current),
                    ),
            ),
            if (_function.opening || _function.deleting || progress != null)
              Positioned.fill(child: BusyOverlay(progress: progress)),
          ],
        );
      },
    );
  }

  Widget _list(bool isTeacher) {
    if (_function.loadFailed) {
      return _message([
        const Text('음원을 불러오지 못했습니다.'),
        const SizedBox(height: 14),
        OutlinedButton(onPressed: _function.load, child: const Text('다시 시도')),
      ]);
    }
    if (_function.loading) {
      return _message([const CircularProgressIndicator()]);
    }
    final audios = _function.audios;
    if (audios.isEmpty) {
      return _message([
        if (_function.searching) ...[
          const Icon(Icons.search_off, size: 64, color: Color(0xFF999999)),
          const SizedBox(height: 14),
          const Text('검색 결과가 없습니다.', style: TextStyle(color: AppColors.label)),
        ] else
          const Text('등록된 음원이 없습니다.', style: TextStyle(color: AppColors.label)),
      ]);
    }
    return ListView.builder(
      // 마지막 음원이 + 버튼에 가려지지 않게 한다.
      padding: EdgeInsets.only(bottom: isTeacher ? 88 : 16),
      itemCount: audios.length,
      itemBuilder: (_, index) => ListTile(
        title: Text(audios[index].title, style: const TextStyle(fontSize: 16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18),
        minTileHeight: 52,
        shape: const Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
        onTap: () {
          FocusScope.of(context).unfocus();
          _function.open(audios[index]);
        },
      ),
    );
  }

  Widget _message(List<Widget> children) => Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      );
}
