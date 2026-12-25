import 'package:flutter/material.dart';

import '../theme_design.dart';

/// 나란히 놓은 스크롤들. 가운데 줄이 고른 값이다.
class WheelRow extends StatelessWidget {
  const WheelRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Wheel.rowHeight * 3,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: Wheel.rowHeight,
            decoration: BoxDecoration(
              color: AppColors.wheelLine,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          Row(children: [for (final child in children) Expanded(child: child)]),
        ],
      ),
    );
  }
}

/// 위아래로 밀어 고르는 스크롤
class Wheel extends StatefulWidget {
  const Wheel({
    super.key,
    required this.label,
    required this.controller,
    required this.items,
    required this.onChanged,
    this.loop = false,
    this.onTapSelected,
  });

  static const rowHeight = 34.0;

  /// 화면을 읽어 주는 기능이 말하는 이름
  final String label;
  final FixedExtentScrollController controller;
  final List<String> items;

  /// 가운데 칸이 바뀔 때. [loop]이면 번호가 0보다 작거나 [items]보다 클 수 있다.
  final ValueChanged<int> onChanged;

  /// 마지막 값 다음에 처음 값이 이어진다.
  final bool loop;

  /// 가운데 값을 눌렀을 때
  final VoidCallback? onTapSelected;

  @override
  State<Wheel> createState() => _WheelState();
}

class _WheelState extends State<Wheel> {
  late int _selected = widget.controller.initialItem;

  void _tap(TapUpDetails details) {
    final row = (details.localPosition.dy / Wheel.rowHeight).floor() - 1;
    if (row == 0) {
      widget.onTapSelected?.call();
    } else {
      _move(row);
    }
  }

  void _move(int by) => widget.controller.animateToItem(
        widget.controller.selectedItem + by,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );

  @override
  Widget build(BuildContext context) {
    final count = widget.items.length;
    final children = [
      for (var i = 0; i < count; i++)
        Center(
          child: Text(
            widget.items[i],
            textScaler:
                MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
            style: i == _selected % count
                ? const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                : const TextStyle(fontSize: 15, color: Color(0xFF999999)),
          ),
        ),
    ];

    String? itemAt(int index) => widget.loop || (index >= 0 && index < count)
        ? widget.items[index % count]
        : null;
    final next = itemAt(_selected + 1);
    final previous = itemAt(_selected - 1);

    return Semantics(
      label: widget.label,
      value: widget.items[_selected % count],
      increasedValue: next,
      decreasedValue: previous,
      onIncrease: next == null ? null : () => _move(1),
      onDecrease: previous == null ? null : () => _move(-1),
      excludeSemantics: true,
      onTap: widget.onTapSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: _tap,
        child: ListWheelScrollView.useDelegate(
          controller: widget.controller,
          itemExtent: Wheel.rowHeight,
          diameterRatio: 100, // 둥글게 휘지 않고 평평하게
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: (_) {
            // 여기로 오는 번호는 한 바퀴마다 0으로 돌아가서, 이어지는 번호를 쓴다.
            final index = widget.controller.selectedItem;
            setState(() => _selected = index);
            widget.onChanged(index);
          },
          childDelegate: widget.loop
              ? ListWheelChildLoopingListDelegate(children: children)
              : ListWheelChildListDelegate(children: children),
        ),
      ),
    );
  }
}
