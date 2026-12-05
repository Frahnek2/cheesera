import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';

/// Full-screen Local Intelligence (on-device models) screen matching `Cheesera — Models.jpg`.
class LocalIntelligenceScreen extends StatefulWidget {
  final LlmCurationService llmService;

  const LocalIntelligenceScreen({
    super.key,
    required this.llmService,
  });

  @override
  State<LocalIntelligenceScreen> createState() =>
      _LocalIntelligenceScreenState();
}

class _LocalIntelligenceScreenState extends State<LocalIntelligenceScreen> {
  Future<void> _pickModelFile() async {
    HapticsUtil.selectionTick();
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gguf', 'bin'],
      );
      if (result != null && result.files.isNotEmpty) {
        final path = result.files.first.path;
        if (path != null) {
          final loaded = await widget.llmService.loadLocalModel(
            modelFilePath: path,
            modelDisplayName: result.files.first.name,
          );
          if (loaded && mounted) {
            HapticsUtil.heavyAffirmation();
            setState(() {});
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _unloadModel() async {
    if (!widget.llmService.isModelLoaded) return;
    HapticsUtil.lightSnap();
    await widget.llmService.unloadModel();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.llmService;
    final isLoaded = service.isModelLoaded;

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Local intelligence',
              subtitle: 'Your photos stay yours. Always.',
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                children: [
                  // Model Status Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.surfaceBorder.withOpacity(0.55)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isLoaded
                              ? 'ON-DEVICE MODEL ACTIVE'
                              : 'EXPERT FALLBACK ACTIVE',
                          style: AppTypography.filmMetadata.copyWith(
                            fontSize: 10.5,
                            color: isLoaded
                                ? AppColors.amberAccent
                                : AppColors.slideTeal,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isLoaded
                              ? service.activeModelName
                              : 'No local model loaded',
                          style: AppTypography.filmHeadline
                              .copyWith(fontSize: 20),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isLoaded
                              ? 'Quantized weights validated locally. Running directly on hardware.'
                              : 'Recipe suggestions and curation still work offline.',
                          style: AppTypography.caption.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Unload Model Action Row
                  GestureDetector(
                    onTap: isLoaded ? _unloadModel : null,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Text(
                            'Unload current model',
                            style: AppTypography.body.copyWith(
                              fontSize: 14,
                              color: isLoaded
                                  ? AppColors.filmRed
                                  : AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            isLoaded ? 'Unload' : 'None loaded',
                            style: AppTypography.body.copyWith(
                              fontSize: 13.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Recommended models',
                    style: AppTypography.filmHeadline.copyWith(fontSize: 17.5),
                  ),
                  const SizedBox(height: 12),

                  const _RecommendedModelCard(
                    title: 'SmolLM2 \u00B7 1.7B',
                    filename: 'SmolLM2-1.7B-Instruct-Q4_K_M.gguf',
                    details: '~1.0 GB \u00B7 Fast, low memory',
                  ),
                  const _RecommendedModelCard(
                    title: 'Llama 3.2 \u00B7 1B',
                    filename: 'Llama-3.2-1B-Instruct-Q4_K_M.gguf',
                    details: '~800 MB \u00B7 Compact and responsive',
                  ),
                  const _RecommendedModelCard(
                    title: 'Gemma 2 \u00B7 2B',
                    filename: 'Gemma-2-2B-it-Q4_K_M.gguf',
                    details: '~1.4 GB \u00B7 Rich photographic reasoning',
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Bring your own model',
                    style: AppTypography.filmHeadline.copyWith(fontSize: 16.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'iOS: AirDrop to Files \u2192 On My iPhone \u2192 Cheesera.\nAndroid: save a model in Downloads, then load it below.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'GGUF / .bin \u00B7 MediaPipe-compatible models\nWeights are validated locally. No cloud API keys.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: CheeseraCtaButton(
                label: 'Load local model',
                onPressed: _pickModelFile,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendedModelCard extends StatelessWidget {
  final String title;
  final String filename;
  final String details;

  const _RecommendedModelCard({
    required this.title,
    required this.filename,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.surfaceBorder.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            filename,
            style: AppTypography.knobValue.copyWith(
              fontSize: 11.5,
              color: AppColors.amberAccent,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            details,
            style: AppTypography.caption.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
