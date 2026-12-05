import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_recipe.dart';
import '../../../models/photo_item.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/llm/llm_models.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../../widgets/grain_canvas.dart';

/// Full-screen Batch Curation screen matching `Cheesera — Batch.jpg`.
class BatchCurationScreen extends StatefulWidget {
  final List<PhotoItem> photos;
  final List<FilmRecipe> availableRecipes;
  final LlmCurationService llmService;
  final FilmEngine filmEngine;

  const BatchCurationScreen({
    super.key,
    required this.photos,
    required this.availableRecipes,
    required this.llmService,
    required this.filmEngine,
  });

  @override
  State<BatchCurationScreen> createState() => _BatchCurationScreenState();
}

class _BatchCurationScreenState extends State<BatchCurationScreen> {
  final TextEditingController _promptController =
      TextEditingController(text: 'Warm golden hour vibe');
  final List<String> _presets = const [
    'Punchy street colors',
    'Minimalist compositions',
    'Warm golden hour',
    'Moody night neon',
  ];

  String _selectedPreset = 'Warm golden hour';
  BatchCurationResult? _result;
  final Set<String> _checkedIds = {};
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    _runCuration();
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _runCuration() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty || widget.photos.isEmpty) return;

    setState(() => _isRunning = true);
    final res = await widget.llmService.curateBatch(
      photos: widget.photos,
      userPrompt: prompt,
      availableRecipes: widget.availableRecipes,
    );

    if (mounted) {
      setState(() {
        _result = res;
        _checkedIds
          ..clear()
          ..addAll(res.selectedTopPicks.map((p) => p.id));
        _isRunning = false;
      });
    }
  }

  void _toggleItem(String photoId) {
    HapticsUtil.selectionTick();
    setState(() {
      if (_checkedIds.contains(photoId)) {
        _checkedIds.remove(photoId);
      } else {
        _checkedIds.add(photoId);
      }
    });
  }

  void _applySelected() {
    if (_result == null) return;
    HapticsUtil.heavyAffirmation();

    final selectedRanks = _result!.rankedPhotos
        .where((r) => _checkedIds.contains(r.photo.id))
        .toList();

    final selectedPhotos = selectedRanks
        .map((r) => r.photo.copyWith(recipe: r.recommendedRecipe))
        .toList();

    final filteredResult = BatchCurationResult(
      prompt: _result!.prompt,
      rankedPhotos: _result!.rankedPhotos,
      selectedTopPicks: selectedPhotos,
      summaryReasoning: _result!.summaryReasoning,
      backendUsed: _result!.backendUsed,
    );

    Navigator.of(context).pop(filteredResult);
  }

  @override
  Widget build(BuildContext context) {
    final ranks = _result?.rankedPhotos ?? [];
    final topStock = ranks.isNotEmpty
        ? ranks.first.recommendedRecipe.preset.name
        : 'Portra 400';
    final isLocalModel = _result?.backendUsed == LlmBackendType.onDeviceGguf;

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Curate a batch',
              subtitle: 'Your eye. A little local intelligence.',
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                children: [
                  // Prompt Box
                  Container(
                    padding: const EdgeInsets.all(16),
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
                          'WHAT ARE YOU LOOKING FOR?',
                          style: AppTypography.filmMetadata.copyWith(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _promptController,
                          style: AppTypography.filmHeadline.copyWith(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                          ),
                          onSubmitted: (_) => _runCuration(),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Find the light. Match the film.',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 2x2 Criteria Pills
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 4.1,
                    ),
                    itemCount: _presets.length,
                    itemBuilder: (context, idx) {
                      final p = _presets[idx];
                      final active = _selectedPreset == p;
                      return GestureDetector(
                        onTap: () {
                          HapticsUtil.selectionTick();
                          setState(() {
                            _selectedPreset = p;
                            _promptController.text =
                                p == 'Warm golden hour'
                                    ? 'Warm golden hour vibe'
                                    : p;
                          });
                          _runCuration();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.amberAccent
                                : AppColors.surfaceDark,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active
                                  ? AppColors.amberAccent
                                  : AppColors.surfaceBorder.withOpacity(0.5),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              p,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? Colors.black
                                    : AppColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 18),

                  // Selected Summary & Rerun
                  Row(
                    children: [
                      Text(
                        '${_checkedIds.length} selected \u00B7 $topStock',
                        style: AppTypography.body.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          HapticsUtil.selectionTick();
                          _runCuration();
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Rerun',
                              style: AppTypography.body.copyWith(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.refresh_rounded,
                                size: 16, color: AppColors.textPrimary),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  if (_isRunning)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                            color: AppColors.amberAccent),
                      ),
                    )
                  else
                    ...ranks.map((item) {
                      final isChecked = _checkedIds.contains(item.photo.id);
                      final matrix = widget.filmEngine
                          .getPreviewColorMatrix(item.recommendedRecipe);
                      final rankNum = item.rank.toString().padLeft(2, '0');
                      final stockName =
                          '${item.recommendedRecipe.preset.manufacturer} ${item.recommendedRecipe.preset.name}'
                              .toUpperCase();

                      return GestureDetector(
                        onTap: () => _toggleItem(item.photo.id),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceDark,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isChecked
                                  ? AppColors.surfaceBorder
                                  : AppColors.surfaceBorder.withOpacity(0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 72,
                                  height: 54,
                                  child: GrainCanvas(
                                    amount:
                                        item.recommendedRecipe.grainAmount,
                                    child: ColorFiltered(
                                      colorFilter: ColorFilter.matrix(matrix),
                                      child: Image.memory(
                                        item.photo.originalBytes,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          isChecked
                                              ? Icons.check_rounded
                                              : Icons.circle_outlined,
                                          size: 14,
                                          color: isChecked
                                              ? AppColors.textPrimary
                                              : AppColors.textTertiary,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            '$rankNum \u00B7 ${item.photo.title}',
                                            style: AppTypography.body.copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13.5,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.reason,
                                      style: AppTypography.caption.copyWith(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      stockName,
                                      style: AppTypography.filmMetadata.copyWith(
                                        fontSize: 10,
                                        color: AppColors.amberAccent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 12),

                  Text(
                    isLocalModel
                        ? 'On-device curation \u00B7 ${widget.llmService.activeModelName}'
                        : 'On-device curation \u00B7 Expert fallback active',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.slideTeal,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ranks your photos, selects the best frames and applies a matching recipe. Nothing leaves your device.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: CheeseraCtaButton(
                label: 'Apply to ${_checkedIds.length} selected photos',
                onPressed: _checkedIds.isEmpty ? null : _applySelected,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
