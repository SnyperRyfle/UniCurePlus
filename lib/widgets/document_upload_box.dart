import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class DocumentUploadBox extends StatelessWidget {
  final String? fileName;
  final String? fileSizeLabel;
  final String recommendedText;
  final VoidCallback onPickFile;
  final VoidCallback? onClearFile;

  const DocumentUploadBox({
    super.key,
    this.fileName,
    this.fileSizeLabel,
    this.recommendedText =
    'PDF sahaja (Maks 5 MB) · Disyorkan: Sebut harga, Sijil SSM',
    required this.onPickFile,
    this.onClearFile,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.brandGold : AppColors.brandPurple;
    final hasFile = fileName != null && fileName!.isNotEmpty;

    return CustomPaint(
      painter: _DashedBorderPainter(
        color: accent.withValues(alpha: hasFile ? 0.9 : 0.45),
        radius: 16,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.06 : 0.03),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Icon(
                hasFile ? Icons.picture_as_pdf : Icons.upload_file,
                color: accent,
                size: 24,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              hasFile ? 'DOKUMEN DIPILIH' : 'MUAT NAIK',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasFile ? fileName! : 'Lepaskan fail PDF di sini',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (hasFile && fileSizeLabel != null) ...[
              const SizedBox(height: 4),
              Text(
                fileSizeLabel!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.grey500,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: onPickFile,
                  icon: Icon(
                    hasFile ? Icons.swap_horiz : Icons.file_open_outlined,
                    size: 18,
                  ),
                  label: Text(hasFile ? 'Tukar fail' : 'Pilih fail'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor:
                    isDark ? AppColors.grey900 : AppColors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                if (hasFile && onClearFile != null)
                  OutlinedButton.icon(
                    onPressed: onClearFile,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Padam'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              recommendedText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.grey500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}