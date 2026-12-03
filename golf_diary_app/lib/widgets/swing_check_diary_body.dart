import 'package:flutter/material.dart';

import '../range/swing_check_plan.dart';
import 'diary_markdown_body.dart';

/// Lead stays visible. The breakdown sits in a closed tile.
class SwingCheckDiaryBody extends StatelessWidget {
  const SwingCheckDiaryBody({
    super.key,
    required this.data,
    this.breakdownKey,
  });

  final String data;
  final Key? breakdownKey;

  @override
  Widget build(BuildContext context) {
    final parts = splitSwingCheckPost(data);
    if (parts.breakdown == null) {
      return DiaryMarkdownBody(data: parts.lead);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DiaryMarkdownBody(data: parts.lead),
        ExpansionTile(
          key: breakdownKey,
          title: const Text('Full breakdown'),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: DiaryMarkdownBody(data: parts.breakdown!),
            ),
          ],
        ),
      ],
    );
  }
}
