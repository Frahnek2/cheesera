import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/constants/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/presentation/main_shell_screen.dart';
import 'services/darkroom/darkroom_service.dart';
import 'services/external_media/media_source_adapter.dart';
import 'services/film_engine/film_engine.dart';
import 'services/film_engine/lut_manager.dart';
import 'services/film_engine/lut_processor.dart';
import 'services/llm/default_llm_curation_service.dart';
import 'services/media/photo_service.dart';
import 'services/recipe_service/recipe_provider.dart';
import 'services/settings/app_settings_service.dart';
import 'services/watched_folder/watched_folder_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Pure pitch-black darkroom status bar & navigation styling
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.darkroomBackground,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Lock to portrait for tactile one-handed camera operation
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  const lutProcessor = DefaultLutProcessor();
  final lutManager = LutManager(lutProcessor: lutProcessor);
  final filmEngine =
      FilmEngine(lutProcessor: lutProcessor, lutManager: lutManager);
  final photoService = PhotoService();

  final recipeProvider = RecipeProvider();
  await recipeProvider.initialize();

  final darkroomService = DarkroomService();
  await darkroomService.initialize();

  const mediaAdapter = PlatformMediaSourceAdapter();

  final watchedFolderService =
      WatchedFolderService(recipeProvider: recipeProvider);
  await watchedFolderService.initialize();

  final llmService = DefaultLlmCurationService();
  final settingsService = AppSettingsService();

  runApp(CheeseraApp(
    filmEngine: filmEngine,
    photoService: photoService,
    recipeProvider: recipeProvider,
    darkroomService: darkroomService,
    watchedFolderService: watchedFolderService,
    mediaAdapter: mediaAdapter,
    llmService: llmService,
    settingsService: settingsService,
  ));
}

class CheeseraApp extends StatelessWidget {
  final FilmEngine filmEngine;
  final PhotoService photoService;
  final RecipeProvider recipeProvider;
  final DarkroomService darkroomService;
  final WatchedFolderService watchedFolderService;
  final MediaSourceAdapter mediaAdapter;
  final DefaultLlmCurationService llmService;
  final AppSettingsService settingsService;

  const CheeseraApp({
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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'cheesera',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: MainShellScreen(
        filmEngine: filmEngine,
        photoService: photoService,
        recipeProvider: recipeProvider,
        darkroomService: darkroomService,
        watchedFolderService: watchedFolderService,
        mediaAdapter: mediaAdapter,
        llmService: llmService,
        settingsService: settingsService,
      ),
    );
  }
}
