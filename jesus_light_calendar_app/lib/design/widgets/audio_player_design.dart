import 'package:flutter/material.dart';

import '../../function/audio.dart';
import '../../function/audio_page_function.dart';
import '../theme_design.dart';
import 'speed_chips_design.dart';

/// 음원 목록 아래의 플레이어
class AudioPlayerBar extends StatelessWidget {
  const AudioPlayerBar({
    super.key,
    required this.function,
    required this.audio,
    required this.isTeacher,
    required this.onDelete,
  });

  final AudioPageFunction function;
  final Audio audio;
  final bool isTeacher;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 1)),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        audio.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (isTeacher)
                      IconButton(
                        tooltip: '음원 삭제',
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
              ),
              if (function.playFailed)
                _failed()
              else ...[
                SpeedChips(
                  speed: function.speed,
                  onChanged: function.setSpeed,
                ),
                _SeekBar(key: ValueKey(audio.id), function: function),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _failed() => Container(
        margin: const EdgeInsets.fromLTRB(0, 8, 0, 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F1F1),
          border: Border.all(color: AppColors.fieldLine),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          isTeacher
              ? '음원을 재생할 수 없습니다. 파일을 확인해 주세요.'
              : '음원을 재생할 수 없습니다. 교사에게 알려 주세요.',
          style: const TextStyle(fontSize: 14),
        ),
      );
}

/// 실행바, 재생 버튼, 반복 버튼, 시간. 재생 위치가 바뀌면 여기만 다시 그린다.
class _SeekBar extends StatefulWidget {
  const _SeekBar({super.key, required this.function});

  final AudioPageFunction function;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  /// 끌고 있는 동안의 위치. 손을 떼면 그 위치로 옮긴다.
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final function = widget.function;
    return StreamBuilder<Duration>(
      stream: function.positions,
      builder: (context, _) {
        final total = function.duration.inMilliseconds.toDouble();
        final now = (_dragging ?? function.position.inMilliseconds.toDouble())
            .clamp(0.0, total);
        final time = formatDuration(Duration(milliseconds: now.round()));
        return Column(
          children: [
            SliderTheme(
              data: const SliderThemeData(
                trackHeight: 5,
                activeTrackColor: Color(0xFF555555),
                inactiveTrackColor: AppColors.divider,
                thumbColor: Color(0xFF555555),
                overlayColor: Color(0x22555555),
                thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
              ),
              child: Slider(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                value: now,
                max: total,
                semanticFormatterCallback: (_) => time,
                onChanged: total > 0
                    ? (value) => setState(() => _dragging = value)
                    : null,
                onChangeEnd: (value) async {
                  await function.seek(Duration(milliseconds: value.round()));
                  if (mounted) setState(() => _dragging = null);
                },
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: function.playing ? '일시정지' : '재생',
                  onPressed: function.togglePlay,
                  iconSize: 32,
                  icon: Icon(function.playing ? Icons.pause : Icons.play_arrow),
                ),
                const SizedBox(width: 6),
                _repeatButton(),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$time / ${formatDuration(function.duration)}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 15,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _repeatButton() {
    final on = widget.function.repeat;
    return IconButton(
      tooltip: '한 곡 반복',
      isSelected: on,
      onPressed: widget.function.toggleRepeat,
      style: IconButton.styleFrom(
        backgroundColor: on ? AppColors.button : null,
        foregroundColor: on ? Colors.white : const Color(0xFF333333),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        fixedSize: const Size(36, 36),
        minimumSize: const Size(36, 36),
        padding: EdgeInsets.zero,
      ),
      icon: Icon(
        Icons.repeat_one,
        size: 24,
        color: on ? Colors.white : const Color(0xFF333333),
      ),
    );
  }
}
