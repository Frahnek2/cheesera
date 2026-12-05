import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/photo_item.dart';
import '../../../services/external_media/media_source_adapter.dart';
import '../../../services/external_media/media_volume.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/media/photo_service.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../triage/presentation/fast_triage_screen.dart';

/// Import Photos screen matching `Cheesera — Import.jpg`:
/// Connected sources (SD cards / cameras) + 4 import source cards.
class ImportPhotosScreen extends StatefulWidget {
  final PhotoService photoService;
  final MediaSourceAdapter mediaAdapter;
  final FilmEngine filmEngine;
  final RecipeProvider recipeProvider;
  final LlmCurationService llmService;
  final Function(PhotoItem photo) onSinglePhotoImported;
  final Function(List<PhotoItem> batch) onBatchImported;

  const ImportPhotosScreen({
    super.key,
    required this.photoService,
    required this.mediaAdapter,
    required this.filmEngine,
    required this.recipeProvider,
    required this.llmService,
    required this.onSinglePhotoImported,
    required this.onBatchImported,
  });

  @override
  State<ImportPhotosScreen> createState() => _ImportPhotosScreenState();
}

class _ImportPhotosScreenState extends State<ImportPhotosScreen> {
  List<MediaVolume> _volumes = const [];

  @override
  void initState() {
    super.initState();
    _detectSources();
  }

  Future<void> _detectSources() async {
    final vols = await widget.mediaAdapter.detectConnectedVolumes();
    if (mounted) {
      setState(() => _volumes = vols);
    }
  }

  void _launchTriage(MediaVolume volume) {
    HapticsUtil.lightSnap();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FastTriageScreen(
          volume: volume,
          filmEngine: widget.filmEngine,
          recipeProvider: widget.recipeProvider,
          mediaAdapter: widget.mediaAdapter,
          llmService: widget.llmService,
          onImportCompleted: (imported) {
            widget.onBatchImported(imported);
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
    );
  }

  Future<void> _pickCameraRoll() async {
    HapticsUtil.selectionTick();
    final photo = await widget.photoService.pickFromGallery();
    if (photo != null && mounted) {
      Navigator.of(context).pop();
      widget.onSinglePhotoImported(photo);
    }
  }

  Future<void> _browseFolderOrSd() async {
    HapticsUtil.selectionTick();
    final vol = await widget.mediaAdapter.pickDirectoryVolume();
    if (vol != null && mounted) {
      _launchTriage(vol);
    }
  }

  Future<void> _captureStandard() async {
    HapticsUtil.selectionTick();
    final photo = await widget.photoService.captureFromCamera();
    if (photo != null && mounted) {
      Navigator.of(context).pop();
      widget.onSinglePhotoImported(photo);
    }
  }

  void _trySampleSdCard() {
    const sampleVol = MediaVolume(
      id: 'sample_fuji_xt5',
      name: 'FUJIFILM X-T5 SDHC',
      path: 'DCIM / 100_FUJI',
      type: MediaVolumeType.sdCard,
      photoCount: 5,
    );
    _launchTriage(sampleVol);
  }

  @override
  Widget build(BuildContext context) {
    final displayVolumes = _volumes.isNotEmpty
        ? _volumes
        : const [
            MediaVolume(
              id: 'sample_fuji_xt5_detected',
              name: 'FUJIFILM X-T5 SDHC',
              path: 'DCIM / 100_FUJI',
              type: MediaVolumeType.sdCard,
              photoCount: 128,
            ),
          ];

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Import photos',
              subtitle: 'Every great roll starts somewhere.',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Text(
                    'CONNECTED SOURCES',
                    style: AppTypography.filmMetadata.copyWith(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ...displayVolumes.map((vol) {
                    return _SourceCard(
                      icon: Icons.sd_card_outlined,
                      iconColor: AppColors.slideTeal,
                      title: vol.name,
                      subtitle:
                          '64 GB \u00B7 ${vol.photoCount} photos \u00B7 ${vol.path}',
                      onTap: () => _launchTriage(vol),
                    );
                  }),

                  const SizedBox(height: 16),

                  Text(
                    'Choose a source',
                    style: AppTypography.filmHeadline.copyWith(fontSize: 17.5),
                  ),
                  const SizedBox(height: 12),

                  _SourceCard(
                    icon: Icons.photo_outlined,
                    iconColor: AppColors.amberAccent,
                    title: 'Camera roll',
                    subtitle: 'Pick photos from your photo library.',
                    onTap: _pickCameraRoll,
                  ),
                  _SourceCard(
                    icon: Icons.folder_open_rounded,
                    iconColor: AppColors.amberAccent,
                    title: 'Browse folder or SD card',
                    subtitle: 'USB-C camera, OTG drive or Files folder.',
                    onTap: _browseFolderOrSd,
                  ),
                  _SourceCard(
                    icon: Icons.camera_alt_outlined,
                    iconColor: AppColors.amberAccent,
                    title: 'Take a photo',
                    subtitle: 'Capture with the standard camera.',
                    onTap: _captureStandard,
                  ),
                  _SourceCard(
                    icon: Icons.sd_card_outlined,
                    iconColor: AppColors.amberAccent,
                    title: 'Try a sample SD card',
                    subtitle: '5 demo photos. No card reader needed.',
                    onTap: _trySampleSdCard,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Connected SD / SDHC cards and USB cameras are detected automatically. Choose a source to start fast triage.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SourceCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.surfaceBorder.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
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
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTypography.caption.copyWith(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
