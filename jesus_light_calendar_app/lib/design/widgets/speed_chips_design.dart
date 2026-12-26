import 'package:flutter/material.dart';

import '../../function/audio_page_function.dart';
import '../theme_design.dart';

/// 배속 버튼. 좌우로 밀어서 고르고, 고른 버튼은 항상 화면 안에 보인다.
class SpeedChips extends StatefulWidget {
  const SpeedChips({super.key, required this.speed, required this.onChanged});

  final double speed;
  final ValueChanged<double> onChanged;

  @override
  State<SpeedChips> createState() => _SpeedChipsState();
}

class _SpeedChipsState extends State<SpeedChips> {
  final _selected = GlobalKey();

  @override
  void initState() {
    super.initState();
    _show(Duration.zero);
  }

  @override
  void didUpdateWidget(SpeedChips old) {
    super.didUpdateWidget(old);
    if (old.speed != widget.speed) _show(const Duration(milliseconds: 200));
  }

  void _show(Duration duration) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final chip = _selected.currentContext;
        if (chip == null) return;
        Scrollable.ensureVisible(chip, alignment: 0.5, duration: duration);
      });

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final speed in playbackSpeeds)
              Padding(
                key: speed == widget.speed ? _selected : null,
                padding: const EdgeInsets.only(right: 6),
                child: _chip(speed),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(double speed) {
    final on = speed == widget.speed;
    return Semantics(
      button: true,
      selected: on,
      child: OutlinedButton(
        onPressed: () => widget.onChanged(speed),
        style: OutlinedButton.styleFrom(
          backgroundColor: on ? AppColors.button : null,
          foregroundColor: on ? Colors.white : Colors.black,
          side: BorderSide(
            color: on ? AppColors.button : const Color(0xFF999999),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          minimumSize: const Size(44, 30),
          padding: const EdgeInsets.symmetric(horizontal: 9),
          visualDensity: VisualDensity.compact,
        ),
        child: Text('${speed}x', style: const TextStyle(fontSize: 13)),
      ),
    );
  }
}
