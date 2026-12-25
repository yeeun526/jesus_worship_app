import 'package:flutter/material.dart';

/// 가운데에 뜨는 창의 공통 모양.
/// 창 안에 [ScaffoldMessenger]가 있어서, 창을 닫지 않고도 아래쪽 안내를 띄울 수 있다.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.child,
    required this.actions,
    this.locked = false,
    this.messengerKey,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;

  /// 저장하는 동안에는 창이 닫히지 않게 한다.
  final bool locked;

  /// 창 위에 안내를 띄울 때 쓴다.
  final GlobalKey<ScaffoldMessengerState>? messengerKey;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !locked,
      child: ScaffoldMessenger(
        key: messengerKey,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              // 창 바깥의 어두운 곳을 누르면 닫힌다.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.maybePop(context),
                ),
              ),
              Dialog(
                insetPadding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: SizedBox(
                  width: 320,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 20)),
                        const SizedBox(height: 14),
                        // 화면이 낮으면 내용만 스크롤하고 버튼은 항상 보인다.
                        Flexible(child: SingleChildScrollView(child: child)),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: actions,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 창 아래쪽의 글씨 버튼. [strong]은 저장, 확인처럼 중요한 버튼이다.
class DialogAction extends StatelessWidget {
  const DialogAction(
    this.label, {
    super.key,
    required this.onPressed,
    this.strong = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool strong;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: loading ? null : onPressed,
      style: TextButton.styleFrom(
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(48, 48),
      ),
      child: loading
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: strong ? FontWeight.bold : FontWeight.normal,
              ),
            ),
    );
  }
}
