import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_preset.dart';
import '../../../services/watched_folder/watched_folder_models.dart';
import '../../../services/watched_folder/watched_folder_service.dart';
import '../../../widgets/cheesera_page_header.dart';
import 'ingestion_rule_screen.dart';

/// Watched Folder screen matching `Cheesera — Watched.jpg`.
class WatchedFolderScreen extends StatefulWidget {
  final WatchedFolderService watchedFolderService;

  const WatchedFolderScreen({
    super.key,
    required this.watchedFolderService,
  });

  @override
  State<WatchedFolderScreen> createState() => _WatchedFolderScreenState();
}

class _WatchedFolderScreenState extends State<WatchedFolderScreen> {
  @override
  void initState() {
    super.initState();
    widget.watchedFolderService.addListener(_onServiceChange);
  }

  @override
  void dispose() {
    widget.watchedFolderService.removeListener(_onServiceChange);
    super.dispose();
  }

  void _onServiceChange() {
    if (mounted) setState(() {});
  }

  Future<void> _chooseFolder() async {
    HapticsUtil.selectionTick();
    try {
      final path = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Select Folder to Watch',
      );
      if (path != null) {
        await widget.watchedFolderService.setWatchedDirectory(path);
      }
    } catch (_) {}
  }

  void _openRuleEditor([IngestionRule? rule]) {
    HapticsUtil.selectionTick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IngestionRuleScreen(
          watchedFolderService: widget.watchedFolderService,
          existingRule: rule,
        ),
      ),
    );
  }

  String _shortRuleTitle(IngestionRule rule) {
    if (rule.name.contains('->')) {
      return rule.name.split('->').first.trim();
    }
    return rule.name;
  }

  String _shortRulePattern(IngestionRule rule) {
    if (rule.criteria.type == CriteriaType.timeOfDay) {
      final s = (rule.criteria.startHour ?? 17).toString().padLeft(2, '0');
      final e = (rule.criteria.endHour ?? 20).toString().padLeft(2, '0');
      return '$s:00\u2013$e:00';
    }
    return rule.criteria.pattern;
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.watchedFolderService;
    final dirPath = service.watchedDirectoryPath ?? '/Photos/Camera Drop';

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Watched folder',
              subtitle: 'Drop a photo. Let the lab do the rest.',
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  // Background Monitoring Card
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Background monitoring',
                                style: AppTypography.body.copyWith(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            Switch(
                              value: service.isMonitoring,
                              onChanged: (val) {
                                HapticsUtil.selectionTick();
                                service.toggleMonitoring(val);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          dirPath,
                          style: AppTypography.knobValue.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              service.isMonitoring
                                  ? 'Watching for new photos'
                                  : 'Monitoring paused',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: _chooseFolder,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Change folder',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.chevron_right_rounded,
                                      size: 16,
                                      color: AppColors.textSecondary),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Your rules header
                  Row(
                    children: [
                      Text(
                        'Your rules',
                        style: AppTypography.filmHeadline.copyWith(fontSize: 17),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => _openRuleEditor(),
                        child: Text(
                          '+ Add rule',
                          style: AppTypography.body.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  ...service.rules.map((rule) {
                    final preset = FilmPreset.findById(rule.targetRecipeId);
                    return GestureDetector(
                      onTap: () => _openRuleEditor(rule),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceDark,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppColors.surfaceBorder.withOpacity(0.5)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _shortRuleTitle(rule),
                                    style: AppTypography.body.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.5,
                                      color: rule.isEnabled
                                          ? AppColors.textPrimary
                                          : AppColors.textTertiary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _shortRulePattern(rule),
                                    style: AppTypography.knobValue.copyWith(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              preset.name,
                              style: AppTypography.caption.copyWith(
                                fontSize: 13,
                                color: AppColors.amberAccent,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right_rounded,
                                size: 16, color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 18),

                  // Live Activity
                  Row(
                    children: [
                      Text(
                        'Live activity',
                        style: AppTypography.filmHeadline.copyWith(fontSize: 17),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () async {
                          HapticsUtil.selectionTick();
                          await service.scanNow();
                        },
                        child: Text(
                          service.activityLog.isEmpty ? 'Scan now' : 'View all',
                          style: AppTypography.body.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (service.activityLog.isEmpty) ...[
                    _ActivityEntry(
                      filename: 'DSCF0248.JPG',
                      detail: 'Classic Chrome \u00B7 Added to library',
                    ),
                    _ActivityEntry(
                      filename: 'night_003.jpg',
                      detail: 'CineStill 800T \u00B7 Developing',
                    ),
                    _ActivityEntry(
                      filename: 'mono_012.dng',
                      detail: 'Tri-X 400 \u00B7 Tagged mono',
                    ),
                  ] else
                    ...service.activityLog.take(6).map((log) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '\u2713 ',
                              style: TextStyle(
                                color: AppColors.slideTeal,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                log,
                                style: AppTypography.knobValue.copyWith(
                                  fontSize: 12,
                                  color: AppColors.slideTeal,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityEntry extends StatelessWidget {
  final String filename;
  final String detail;

  const _ActivityEntry({
    required this.filename,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.check_rounded,
              size: 14,
              color: AppColors.slideTeal,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  filename,
                  style: AppTypography.knobValue.copyWith(
                    fontSize: 12.5,
                    color: AppColors.slideTeal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: AppTypography.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
