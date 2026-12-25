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
                        // 글씨를 아주 크게 써도 버튼이 한 줄에 들어가게 한다.
                        MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.5,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: actions,
                          ),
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

/// 창 안의 한 줄. 왼쪽은 글, 오른쪽은 밑줄 있는 버튼이다. "날짜: 2027-01-09   변경"
class DialogLine extends StatelessWidget {
  const DialogLine({
    super.key,
    required this.text,
    required this.action,
    this.onPressed,
  });

  final String text;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: Colors.black,
            padding: const EdgeInsets.only(left: 16),
            alignment: Alignment.centerRight,
          ),
          child: Text(
            action,
            style: const TextStyle(
              fontSize: 14,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}
