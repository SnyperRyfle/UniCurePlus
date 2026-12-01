import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/tender_draft_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';
import 'tender_step_scaffold.dart';

/// V06 - Tawaran: Dokumen (step 3 of 4)
class TenderDocumentScreen extends StatefulWidget {
  const TenderDocumentScreen({super.key});

  @override
  State<TenderDocumentScreen> createState() => _TenderDocumentScreenState();
}

class _TenderDocumentScreenState extends State<TenderDocumentScreen> {
  final _draft = TenderDraftStore.instance;
  String? _errorMessage;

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
          onPressed: () {
            setState(() {
              _errorMessage = null;
              _draft.addDocument('Dokumen_sokongan_${docs.length + 1}.pdf');
            });
          },
          icon: const Icon(Icons.upload_file_outlined, size: 18),
          label: const Text('Muat naik dokumen'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
        ),
    //adding a showline error in case if no document is uploaded
    if(_errorMessage != null) ...[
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
            if(docs.isEmpty) {
              setState(
                () => _errorMessage = 'Sila muat naik sekurang-kurangnya satu dokumen sokongan.',
              );
              return;
            }
            context.go('/tawaran/baru/semak');
          }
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
