import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/photo_item.dart';
import '../../../services/darkroom/darkroom_service.dart';
import '../../../services/external_media/media_source_adapter.dart';
import '../../../services/film_engine/film_engine.dart';
import '../../../services/llm/llm_curation_service.dart';
import '../../../services/llm/llm_models.dart';
import '../../../services/media/photo_service.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../services/settings/app_settings_service.dart';
import '../../../services/watched_folder/watched_folder_service.dart';
import '../../../widgets/cheesera_bottom_nav.dart';
import '../../darkroom/presentation/darkroom_screen.dart';
import '../../disposable_camera/presentation/camera_tab_screen.dart';
import '../../home/presentation/home_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../tools/presentation/tools_screen.dart';

/// Root 5-tab navigation shell hosting:
/// Photos (0) | Lab (1) | Camera (2) | Tools (3) | Settings (4)
class MainShellScreen extends StatefulWidget {
  final FilmEngine filmEngine;
  final PhotoService photoService;
  final RecipeProvider recipeProvider;
  final DarkroomService darkroomService;
  final WatchedFolderService watchedFolderService;
  final MediaSourceAdapter mediaAdapter;
  final LlmCurationService llmService;
  final AppSettingsService settingsService;

  const MainShellScreen({
    super.key,
    required this.filmEngine,
    required this.photoService,
    required this.recipeProvider,
    required this.darkroomService,
    required this.watchedFolderService,
    required this.mediaAdapter,
    required this.llmService,
    required this.settingsService,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _tabIndex = 0;
  late List<PhotoItem> _photos;

  @override
  void initState() {
    super.initState();
    _photos = widget.photoService.getInitialSamplePhotos();
    widget.darkroomService.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    widget.darkroomService.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _switchTab(int index) {
    setState(() => _tabIndex = index);
  }

  void _updatePhoto(PhotoItem updated) {
    setState(() {
      final idx = _photos.indexWhere((p) => p.id == updated.id);
      if (idx != -1) {
        _photos[idx] = updated;
      }
    });
  }

  void _addSinglePhoto(PhotoItem photo) {
    setState(() {
      _photos.insert(0, photo);
    });
  }

  void _addBatchPhotos(List<PhotoItem> batch) {
    if (batch.isEmpty) return;
    setState(() {
      _photos.insertAll(0, batch);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added ${batch.length} photos to your negatives.'),
        backgroundColor: AppColors.surfaceElevated,
      ),
    );
  }

  void _applyCurationResult(BatchCurationResult result) {
    if (result.selectedTopPicks.isEmpty) return;
    setState(() {
      for (final picked in result.selectedTopPicks) {
        final idx = _photos.indexWhere((p) => p.id == picked.id);
        if (idx != -1) {
          _photos[idx] = picked;
        }
      }
    });
    _switchTab(0);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.summaryReasoning),
        backgroundColor: AppColors.surfaceElevated,
      ),
    );
  }

  void _restoreSamples() {
    setState(() {
      _photos = widget.photoService.getInitialSamplePhotos();
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeDarkroomCount = widget.darkroomService.activeBatches.length +
        widget.darkroomService.completedBatches.length;

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: Stack(
        children: [
          IndexedStack(
            index: _tabIndex,
            children: [
              HomeScreen(
                photos: _photos,
                filmEngine: widget.filmEngine,
                photoService: widget.photoService,
                recipeProvider: widget.recipeProvider,
                darkroomService: widget.darkroomService,
                mediaAdapter: widget.mediaAdapter,
                llmService: widget.llmService,
                settingsService: widget.settingsService,
                onPhotoUpdated: _updatePhoto,
                onSinglePhotoAdded: _addSinglePhoto,
                onBatchPhotosAdded: _addBatchPhotos,
                onRestoreSamples: _restoreSamples,
                onSwitchToLabTab: () => _switchTab(1),
                onSwitchToCameraTab: () => _switchTab(2),
              ),
              DarkroomScreen(
                embeddedInShell: true,
                filmEngine: widget.filmEngine,
                darkroomService: widget.darkroomService,
                photoService: widget.photoService,
                recipeProvider: widget.recipeProvider,
                settingsService: widget.settingsService,
                onRevealed: (developed) {
                  _addBatchPhotos(developed);
                  _switchTab(0);
                },
                onSwitchToPhotos: () => _switchTab(0),
                onOpenDisposableCamera: () => _switchTab(2),
              ),
              CameraTabScreen(
                filmEngine: widget.filmEngine,
                photoService: widget.photoService,
                darkroomService: widget.darkroomService,
                recipeProvider: widget.recipeProvider,
                settingsService: widget.settingsService,
                onCapturedToGallery: _addSinglePhoto,
                onSwitchToPhotos: () => _switchTab(0),
                onDevelopQueuedGoToLab: () => _switchTab(1),
              ),
              ToolsScreen(
                photos: _photos,
                filmEngine: widget.filmEngine,
                recipeProvider: widget.recipeProvider,
                watchedFolderService: widget.watchedFolderService,
                mediaAdapter: widget.mediaAdapter,
                llmService: widget.llmService,
                onBatchImported: (imported) {
                  _addBatchPhotos(imported);
                  _switchTab(0);
                },
                onBatchCurated: _applyCurationResult,
                onSwitchToPhotos: () => _switchTab(0),
              ),
              SettingsScreen(
                recipeProvider: widget.recipeProvider,
                filmEngine: widget.filmEngine,
                watchedFolderService: widget.watchedFolderService,
                llmService: widget.llmService,
                settingsService: widget.settingsService,
                onRestoreSamples: _restoreSamples,
                onSwitchToPhotos: () => _switchTab(0),
              ),
            ],
          ),

          // Floating Bottom Pill Navigation Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: CheeseraBottomNav(
                currentIndex: _tabIndex,
                onTap: _switchTab,
                activeDarkroomCount: activeDarkroomCount,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
