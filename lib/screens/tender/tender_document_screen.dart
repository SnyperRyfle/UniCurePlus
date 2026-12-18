import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import '../../data/tender_draft_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';
import 'tender_step_scaffold.dart';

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
        OutlinedButton.icon(
          onPressed: _pickFile,
          icon: const Icon(Icons.upload_file_outlined, size: 18),
          label: const Text('Muat naik dokumen'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _errorMessage!,
            style: const TextStyle(color: AppColors.danger, fontSize: 13),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (docs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.cloud_upload_outlined,
                        size: 40, color: AppColors.grey300),
                    SizedBox(height: AppSpacing.md),
                    Text('Tiada dokumen dimuat naik',
                        style: TextStyle(color: AppColors.grey500)),
                  ],
                ),
              ),
            ),
          ),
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
        const Card(
          child: ListTile(
            leading: Icon(Icons.picture_as_pdf_outlined),
            title: Text('Sijil pendaftaran syarikat'),
            subtitle: Text('Sertakan salinan terkini'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Card(
          child: ListTile(
            leading: Icon(Icons.picture_as_pdf_outlined),
            title: Text('Surat Contoh Sdn. Bhd.'),
            subtitle: Text('Surat pengalaman'),
          ),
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