import 'package:flutter/material.dart';

import '../state/scoreboard_controller.dart';

/// 플레이어 이름 변경 대화상자.
///
/// 가로 화면에서도 잘 보이도록 큰 글자, 높은 대비, 플레이어 색 강조를 사용한다.
/// 저장하면 입력한 이름을, 취소하면 null을 돌려준다.
class NameEditDialog extends StatefulWidget {
  const NameEditDialog({
    super.key,
    required this.controller,
    required this.playerIndex,
  });

  final ScoreboardController controller;
  final int playerIndex;

  @override
  State<NameEditDialog> createState() => _NameEditDialogState();
}

class _NameEditDialogState extends State<NameEditDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.controller.players[widget.playerIndex].name,
  )..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.controller.players[widget.playerIndex].name.length,
    );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _text.text);

  @override
  Widget build(BuildContext context) {
    final t = widget.controller.theme;
    final color = widget.controller.colorOf(widget.playerIndex);
    final light = t.panel.computeLuminance() > 0.5;
    // 밝은 바탕이면 진한 글자, 어두운 바탕이면 흰 글자
    final textColor = light ? const Color(0xFF111111) : Colors.white;
    final fieldFill = light ? const Color(0xFFF2F3F5) : const Color(0xFF2A2F38);
    final hintColor = light ? const Color(0xFF8A8F98) : const Color(0xFFA0A6B0);

    return Dialog(
      backgroundColor: t.panel,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '플레이어 ${widget.playerIndex + 1} 이름',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _text,
                autofocus: true,
                maxLength: 16,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                cursorColor: color,
                cursorWidth: 3,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
                decoration: InputDecoration(
                  hintText: '이름 입력',
                  hintStyle: TextStyle(fontSize: 24, color: hintColor),
                  filled: true,
                  fillColor: fieldFill,
                  counterText: '',
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                        color: textColor.withValues(alpha: 0.15), width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: color, width: 3),
                  ),
                  suffixIcon: IconButton(
                    tooltip: '지우기',
                    icon: Icon(Icons.cancel_rounded, color: hintColor, size: 26),
                    onPressed: _text.clear,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 54,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textColor,
                          side: BorderSide(
                              color: textColor.withValues(alpha: 0.35),
                              width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          textStyle: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('취소'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 54,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: color,
                          foregroundColor: t.onPlayer,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          textStyle: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        onPressed: _save,
                        child: const Text('저장'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
