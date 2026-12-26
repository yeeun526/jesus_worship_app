import 'package:flutter/material.dart';

import '../theme_design.dart';

/// 화면을 어둡게 덮고 기다리게 한다.
/// [progress]가 있으면 원형 진행바와 %를, 없으면 스피너만 보여준다.
class BusyOverlay extends StatelessWidget {
  const BusyOverlay({super.key, this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) {
    final progress = this.progress;
    // 화면 전체를 덮느라 Scaffold 밖에 있어서, 글꼴을 쓰려면 Material이 필요하다.
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          const ModalBarrier(dismissible: false, color: Color(0x73000000)),
          Center(
            child: progress == null
                ? const CircularProgressIndicator(color: Colors.white)
                : _progress(progress),
          ),
        ],
      ),
    );
  }

  Widget _progress(double progress) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        heightFactor: 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: 72,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 6,
                color: const Color(0xFF555555),
                backgroundColor: AppColors.divider,
              ),
            ),
            Text(
              '${(progress * 100).floor()}%',
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
