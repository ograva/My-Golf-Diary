import 'package:flutter/material.dart';

/// Camera-guide art. Reuben replaces these files in place. Do not rename them.
///
/// - Down the line: `assets/images/swing_check_down_the_line.png`
/// - Face on: `assets/images/swing_check_face_on.png`
const String kSwingCheckDownTheLineAsset =
    'assets/images/swing_check_down_the_line.png';

/// Face-on slot. Same drop-in rule as [kSwingCheckDownTheLineAsset].
const String kSwingCheckFaceOnAsset = 'assets/images/swing_check_face_on.png';

/// Shows the guide drawing, or a labeled slot when the file is not bundled yet.
class SwingCheckArt extends StatelessWidget {
  const SwingCheckArt({
    super.key,
    required this.asset,
    required this.label,
  });

  final String asset;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        semanticLabel: label,
        errorBuilder: (context, error, stackTrace) => _SwingCheckArtSlot(
          filename: asset,
          label: label,
        ),
      ),
    );
  }
}

class _SwingCheckArtSlot extends StatelessWidget {
  const _SwingCheckArtSlot({required this.filename, required this.label});

  final String filename;
  final String label;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            filename,
            key: ValueKey('swing-check-art-missing-$label'),
            textAlign: TextAlign.center,
            style: style,
          ),
        ),
      ),
    );
  }
}
