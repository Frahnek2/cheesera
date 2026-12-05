import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_preset.dart';
import '../../../models/film_recipe.dart';
import '../../../services/recipe_service/recipe_provider.dart';
import '../../../services/recipe_service/recipe_serializer.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';
import '../../editor/presentation/fujifilm_recipe_screen.dart';

/// Film recipes browser screen matching `Cheesera — Recipes.jpg`:
/// Filter pills (`All films`, `Fujifilm`, `My recipes`), 2-column stock grid,
/// offline resilience card (`Ready, even offline`), and Fuji X Weekly importer.
class RecipesScreen extends StatefulWidget {
  final RecipeProvider recipeProvider;
  final FilmRecipe? selectedRecipe;
  final ValueChanged<FilmRecipe>? onSelectRecipe;

  const RecipesScreen({
    super.key,
    required this.recipeProvider,
    this.selectedRecipe,
    this.onSelectRecipe,
  });

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  int _selectedFilter = 0; // 0: All films, 1: Fujifilm, 2: My recipes

  @override
  void initState() {
    super.initState();
    widget.recipeProvider.addListener(_onProviderUpdate);
  }

  @override
  void dispose() {
    widget.recipeProvider.removeListener(_onProviderUpdate);
    super.dispose();
  }

  void _onProviderUpdate() {
    if (mounted) setState(() {});
  }

  List<_DisplayRecipeItem> get _items {
    final provider = widget.recipeProvider;

    // Built-in 8 iconic film stocks mapped to FilmRecipe
    final basePresets = FilmPreset.allPresets
        .map((p) => FilmRecipe.fromPreset(p))
        .toList();

    final Map<String, FilmRecipe> combined = {};
    for (final r in basePresets) {
      combined[r.preset.id] = r;
    }
    for (final r in provider.recipes) {
      combined[r.id] = r;
    }

    if (_selectedFilter == 1) {
      // Fujifilm & X Weekly community recipes
      final fujiList = combined.values
          .where((r) =>
              r.preset.manufacturer == 'Fujifilm' ||
              r.id.startsWith('xweekly_') ||
              r.dynamicRange != 'DR200')
          .toList();
      if (fujiList.isEmpty) {
        return basePresets
            .where((r) => r.preset.manufacturer == 'Fujifilm')
            .map((r) => _DisplayRecipeItem(
                  recipe: r,
                  brand: r.preset.manufacturer.toUpperCase(),
                  title: r.preset.name,
                  subtitle: _shortSubtitle(r),
                ))
            .toList();
      }
      return fujiList
          .map((r) => _DisplayRecipeItem(
                recipe: r,
                brand: r.id.startsWith('xweekly_')
                    ? 'X WEEKLY'
                    : r.preset.manufacturer.toUpperCase(),
                title: r.title == r.preset.name ? r.preset.name : r.title,
                subtitle: _shortSubtitle(r),
              ))
          .toList();
    }

    if (_selectedFilter == 2) {
      // Custom user recipes
      return provider.customRecipes
          .map((r) => _DisplayRecipeItem(
                recipe: r,
                brand: 'CUSTOM',
                title: r.title,
                subtitle: _shortSubtitle(r),
              ))
          .toList();
    }

    // All films: prioritize the 8 classics cleanly + any saved custom/xweekly below
    final List<_DisplayRecipeItem> ordered = basePresets
        .map((r) => _DisplayRecipeItem(
              recipe: r,
              brand: r.preset.manufacturer.toUpperCase(),
              title: r.preset.name == 'CineStill 800T'
                  ? '800T'
                  : (r.preset.name == 'Ilford HP5 Plus'
                      ? 'HP5 Plus'
                      : (r.preset.name == 'Cheesera Velvet'
                          ? 'Velvet'
                          : r.preset.name)),
              subtitle: _shortSubtitle(r),
            ))
        .toList();

    for (final extra in provider.recipes) {
      if (extra.isCustom || extra.id.startsWith('xweekly_')) {
        ordered.add(_DisplayRecipeItem(
          recipe: extra,
          brand: extra.id.startsWith('xweekly_') ? 'X WEEKLY' : 'CUSTOM',
          title: extra.title,
          subtitle: _shortSubtitle(extra),
        ));
      }
    }
    return ordered;
  }

  String _shortSubtitle(FilmRecipe r) {
    switch (r.preset.id) {
      case 'portra_400':
        return 'Warm, soft skin tones';
      case 'classic_chrome':
        return 'Muted documentary';
      case 'trix_400':
        return 'Bold monochrome';
      case 'cinestill_800t':
        return 'Tungsten & neon';
      case 'ektachrome_e100':
        return 'Crisp slide color';
      case 'ilford_hp5':
        return 'Classic B&W grain';
      case 'gold_200':
        return 'Golden nostalgia';
      case 'cheesera_velvet':
        return 'Soft, cinematic color';
      default:
        return r.notes ?? r.preset.character;
    }
  }

  Future<void> _onRecipeTapped(FilmRecipe recipe) async {
    HapticsUtil.lightSnap();
    if (widget.onSelectRecipe != null) {
      widget.onSelectRecipe!(recipe);
      Navigator.of(context).pop(recipe);
      return;
    }

    // Open in Fujifilm recipe inspector so user can customize or save
    final updated = await Navigator.of(context).push<FilmRecipe>(
      MaterialPageRoute(
        builder: (_) => FujifilmRecipeScreen(
          recipe: recipe,
          recipeProvider: widget.recipeProvider,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() {});
    }
  }

  void _showImportXWeeklySheet() {
    HapticsUtil.selectionTick();
    final jsonController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Import Fuji X Weekly recipe',
                style: AppTypography.filmHeadline.copyWith(fontSize: 18)),
            const SizedBox(height: 6),
            Text(
              'Sync curated community recipes or paste a X Weekly JSON payload below.',
              style: AppTypography.caption,
            ),
            const SizedBox(height: 14),
            CheeseraCtaButton(
              label: widget.recipeProvider.syncStatus == RecipeSyncStatus.syncing
                  ? 'Syncing X Weekly...'
                  : 'Sync from X Weekly now',
              onPressed: () async {
                await widget.recipeProvider.refreshFromRemote();
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        widget.recipeProvider.syncStatus ==
                                RecipeSyncStatus.success
                            ? 'Synced recipes from X Weekly & cached offline.'
                            : 'Offline cache active — using local recipe vault.',
                      ),
                      backgroundColor: AppColors.surfaceElevated,
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: jsonController,
              maxLines: 3,
              style: AppTypography.knobValue.copyWith(fontSize: 12),
              decoration: InputDecoration(
                hintText:
                    '{"Title":"Kodachrome II","Film Simulation":"Classic Chrome","Dynamic Range":"DR400"}',
                hintStyle: AppTypography.caption
                    .copyWith(color: AppColors.textTertiary),
                filled: true,
                fillColor: AppColors.surfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.surfaceBorder),
                ),
              ),
            ),
            const SizedBox(height: 12),
            CheeseraCtaButton(
              label: 'Parse & save pasted recipe',
              isPrimary: false,
              onPressed: () async {
                final raw = jsonController.text.trim();
                if (raw.isEmpty) return;
                try {
                  final map = jsonDecode(raw) as Map<String, dynamic>;
                  final recipe = map.containsKey('Film Simulation') ||
                          map.containsKey('Title')
                      ? RecipeSerializer.parseXWeeklyFormat(map)
                      : RecipeSerializer.fromJson(map);
                  await widget.recipeProvider.saveCustomRecipe(recipe);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } catch (_) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Could not parse recipe JSON.'),
                      backgroundColor: AppColors.filmRed,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final status = widget.recipeProvider.syncStatus;
    final statusTitle = status == RecipeSyncStatus.syncing
        ? 'Syncing X Weekly...'
        : 'Ready, even offline';

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Film recipes',
              subtitle: 'Eight classics. Endless possibilities.',
            ),

            // Filter Pills
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                children: [
                  _FilterPill(
                    label: 'All films',
                    isSelected: _selectedFilter == 0,
                    onTap: () => setState(() => _selectedFilter = 0),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'Fujifilm',
                    isSelected: _selectedFilter == 1,
                    onTap: () => setState(() => _selectedFilter = 1),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'My recipes',
                    isSelected: _selectedFilter == 2,
                    onTap: () => setState(() => _selectedFilter = 2),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  if (items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.surfaceBorder.withOpacity(0.5)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'No custom recipes yet',
                            style: AppTypography.filmHeadline
                                .copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Open any frame in Adjustments or Fujifilm parameters and tap Save recipe.',
                            style: AppTypography.caption,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.55,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final isSelected = widget.selectedRecipe != null &&
                            (widget.selectedRecipe!.id == item.recipe.id ||
                                widget.selectedRecipe!.preset.id ==
                                    item.recipe.preset.id);

                        return GestureDetector(
                          onTap: () => _onRecipeTapped(item.recipe),
                          onLongPress: item.recipe.isCustom &&
                                  !item.recipe.id.startsWith('xweekly_')
                              ? () async {
                                  HapticsUtil.lightSnap();
                                  await widget.recipeProvider
                                      .deleteCustomRecipe(item.recipe.id);
                                }
                              : null,
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceDark,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.amberAccent
                                    : AppColors.surfaceBorder.withOpacity(0.5),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item.brand,
                                  style: AppTypography.filmMetadata.copyWith(
                                    fontSize: 10,
                                    color: item.recipe.preset.badgeColor,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.title,
                                  style: AppTypography.filmHeadline.copyWith(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.subtitle,
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 16),

                  // Offline fallback info banner
                  GestureDetector(
                    onTap: () {
                      HapticsUtil.selectionTick();
                      widget.recipeProvider.refreshFromRemote();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceDark,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.surfaceBorder.withOpacity(0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            statusTitle,
                            style: AppTypography.body.copyWith(
                              color: AppColors.slideTeal,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'X Weekly sync \u2192 disk cache \u2192 built-in films',
                            style: AppTypography.caption.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  CheeseraCtaButton(
                    label: 'Import Fuji X Weekly recipe',
                    isPrimary: false,
                    onPressed: _showImportXWeeklySheet,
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

class _DisplayRecipeItem {
  final FilmRecipe recipe;
  final String brand;
  final String title;
  final String subtitle;

  const _DisplayRecipeItem({
    required this.recipe,
    required this.brand,
    required this.title,
    required this.subtitle,
  });
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticsUtil.selectionTick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.amberAccent : AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppColors.amberAccent
                  : AppColors.surfaceBorder.withOpacity(0.5),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.black : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
