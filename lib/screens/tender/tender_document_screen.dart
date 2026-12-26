import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import '../../data/tender_draft_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';
import 'tender_step_scaffold.dart';
import '../../widgets/document_upload_box.dart';

/// V06 - Tawaran: Dokumen (step 3 of 4)
class TenderDocumentScreen extends StatefulWidget {
  const TenderDocumentScreen({super.key, this.onPickFile});

  /// Optional test hook returning a file name to bypass native FilePicker.
  final Future<String?> Function()? onPickFile;

  @override
  State<TenderDocumentScreen> createState() => _TenderDocumentScreenState();
}

class _TenderDocumentScreenState extends State<TenderDocumentScreen> {
  final _draft = TenderDraftStore.instance;
  String? _errorMessage;

  Future<void> _pickFile() async {
    if (widget.onPickFile != null) {
      final fileName = await widget.onPickFile!();
      if (fileName == null || fileName.isEmpty) {
        setState(() => _errorMessage = 'Tiada dokumen yang dipilih.');
        return;
      }
      setState(() {
        _errorMessage = null;
        if (!_draft.documents.contains(fileName)) {
          _draft.addDocument(fileName);
        }
      });
      return;
    }
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'doc', 'docx'],
    );

    if (result.isEmpty) {
      setState(() => _errorMessage = 'Tiada dokumen yang dipilih.');
      return;
    }

    final picked = result.single;
    final fileSize = await picked.length() ?? 0;
    if (fileSize > 10 * 1024 * 1024) {
      setState(() => _errorMessage = 'Dokumen terlalu besar (maksimum 10MB).');
      return;
    }

    setState(() {
      _errorMessage = null;
      if (!_draft.documents.contains(picked.name)) {
        _draft.addDocument(picked.name);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final docs = _draft.documents;

    return TenderStepScaffold(
      stepIndex: 2,
      title: 'Dokumen tawaran',
      onBack: () => context.go('/tawaran/baru/harga'),
      content: [
        const Text(
          'Muat naik dokumen sokongan tawaran anda.',
          style: TextStyle(color: AppColors.grey700, fontSize: 13),
        ),
        const SizedBox(height: AppSpacing.lg),
        DocumentUploadBox(
          recommendedText:
              'PDF, JPG, JPEG, DOC, DOCX (Maks 10 MB) · Disyorkan: Sijil pendaftaran syarikat, Surat pengalaman',
          onPickFile: _pickFile,
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          ErrorBanner(
            title: 'Ralat: Dokumen Diperlukan.',
            message: _errorMessage!,
          ),
        ],
        ...docs.map((name) => Card(
          child: ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(name),
            trailing: IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => setState(() => _draft.removeDocument(name)),
            ),
          ),
        )),
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel('Dokumen cadangan'),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
            final card1 = _SuggestedDocCard(
              title: 'Sijil pendaftaran syarikat',
              subtitle: 'Sila pastikan salinan terkini dimuat naik',
              uploadedFileName: _findUploadedDoc(docs, ['sijil', 'ssm', 'daftar']),
              onRemove: (file) => setState(() => _draft.removeDocument(file)),
            );
            final card2 = _SuggestedDocCard(
              title: 'Surat pengalaman',
              subtitle: 'Sila pastikan dokumen yang betul dimuat naik',
              uploadedFileName: _findUploadedDoc(docs, ['surat', 'pengalaman']),
              showRecommendedBadge: true,
              onRemove: (file) => setState(() => _draft.removeDocument(file)),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: card1),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: card2),
                ],
              );
            }
            return Column(
              children: [
                card1,
                const SizedBox(height: AppSpacing.sm),
                card2,
              ],
            );
          },
        ),
      ],
      actions: [
        PrimaryButton(
          label: 'Seterusnya: Semak',
          onPressed: () {
            if (docs.isEmpty) {
              setState(
                    () => _errorMessage =
                'Sila muat naik sekurang-kurangnya satu dokumen sokongan.',
              );
              return;
            }
            context.go('/tawaran/baru/semak');
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Simpan draf',
          onPressed: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Draf disimpan'))),
        ),
      ],
    );
  }
}
String? _findUploadedDoc(List<String> docs, List<String> keywords) {
  for (final doc in docs) {
    final lower = doc.toLowerCase();
    if (keywords.any((k) => lower.contains(k))) return doc;
  }
  return null;
}

class _SuggestedDocCard extends StatelessWidget {
  const _SuggestedDocCard({
    required this.title,
    required this.subtitle,
    required this.onRemove,
    this.uploadedFileName,
    this.showRecommendedBadge = false,
  });

  final String title;
  final String subtitle;
  final String? uploadedFileName;
  final bool showRecommendedBadge;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final isUploaded = uploadedFileName != null;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isUploaded
              ? const Color(0xFF2E7D32).withValues(alpha: 0.4)
              : AppColors.grey300,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isUploaded
                    ? const Color(0xFFE8F5E9)
                    : AppColors.brandPurple.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isUploaded
                    ? Icons.check_circle_outline
                    : Icons.picture_as_pdf_outlined,
                color: isUploaded
                    ? const Color(0xFF2E7D32)
                    : AppColors.brandPurple,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (showRecommendedBadge && !isUploaded) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brandGold.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Disyorkan',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF7A5900),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isUploaded ? 'Dimuat naik · $uploadedFileName' : subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isUploaded
                          ? const Color(0xFF2E7D32)
                          : AppColors.grey700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isUploaded)
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                tooltip: 'Buang dokumen',
                onPressed: () => onRemove(uploadedFileName!),
              ),
          ],
        ),
      ),
    );
  }
}