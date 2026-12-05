import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/haptics_util.dart';
import '../../../models/film_preset.dart';
import '../../../services/watched_folder/watched_folder_models.dart';
import '../../../services/watched_folder/watched_folder_service.dart';
import '../../../widgets/cheesera_cta_button.dart';
import '../../../widgets/cheesera_page_header.dart';

/// Ingestion Rule Editor screen matching `Cheesera — Rule.jpg`.
class IngestionRuleScreen extends StatefulWidget {
  final WatchedFolderService watchedFolderService;
  final IngestionRule? existingRule;

  const IngestionRuleScreen({
    super.key,
    required this.watchedFolderService,
    this.existingRule,
  });

  @override
  State<IngestionRuleScreen> createState() => _IngestionRuleScreenState();
}

class _IngestionRuleScreenState extends State<IngestionRuleScreen> {
  late final TextEditingController _nameController;
  late CriteriaType _criteriaType;
  late String _pattern;
  late int _startHour;
  late int _endHour;
  String _extensionsDisplay = '.jpg \u00B7 .dng \u00B7 .raw';
  late String _targetRecipeId;
  late String _tagsText;
  late bool _autoDevelop;
  late bool _addToLibrary;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRule;
    _nameController =
        TextEditingController(text: existing?.name ?? 'Golden hour');
    _criteriaType = existing?.criteria.type ?? CriteriaType.timeOfDay;
    _pattern = existing?.criteria.pattern.isNotEmpty == true
        ? existing!.criteria.pattern
        : '.*';
    _startHour = existing?.criteria.startHour ?? 17;
    _endHour = existing?.criteria.endHour ?? 20;
    _targetRecipeId = existing?.targetRecipeId ?? FilmPreset.portra400.id;
    _tagsText = existing != null && existing.tags.isNotEmpty
        ? existing.tags.join(', ')
        : 'golden-hour, imported';
    _autoDevelop = existing?.autoDevelop ?? true;
    _addToLibrary = existing?.addToLibrary ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _editTextValue({
    required String title,
    required String initialValue,
    required ValueChanged<String> onSaved,
  }) async {
    final ctrl = TextEditingController(text: initialValue);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title,
            style: AppTypography.filmHeadline.copyWith(fontSize: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: AppTypography.body,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surfaceDark,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Done',
                style: TextStyle(color: AppColors.amberAccent)),
          ),
        ],
      ),
    );
    if (res != null && res.isNotEmpty) {
      onSaved(res);
    }
  }

  void _cycleCriteriaType() {
    HapticsUtil.selectionTick();
    setState(() {
      _criteriaType = CriteriaType
          .values[(_criteriaType.index + 1) % CriteriaType.values.length];
    });
  }

  void _pickRecipe() {
    HapticsUtil.selectionTick();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: FilmPreset.allPresets.map((p) {
            return ListTile(
              leading: Container(
                width: 10,
                height: 10,
                decoration:
                    BoxDecoration(color: p.badgeColor, shape: BoxShape.circle),
              ),
              title: Text('${p.manufacturer} ${p.name}',
                  style: AppTypography.body),
              trailing: _targetRecipeId == p.id
                  ? const Icon(Icons.check_rounded,
                      color: AppColors.amberAccent)
                  : null,
              onTap: () {
                HapticsUtil.lightSnap();
                setState(() => _targetRecipeId = p.id);
                Navigator.of(ctx).pop();
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _editTimeWindow() {
    HapticsUtil.selectionTick();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Time of day window',
                    style: AppTypography.filmHeadline.copyWith(fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('Start hour: ${_formatHour(_startHour)}',
                        style: AppTypography.body),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        setSheetState(() {});
                        setState(() => _startHour = (_startHour - 1) % 24);
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    IconButton(
                      onPressed: () {
                        setSheetState(() {});
                        setState(() => _startHour = (_startHour + 1) % 24);
                      },
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text('End hour: ${_formatHour(_endHour)}',
                        style: AppTypography.body),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        setSheetState(() {});
                        setState(() => _endHour = (_endHour - 1) % 24);
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    IconButton(
                      onPressed: () {
                        setSheetState(() {});
                        setState(() => _endHour = (_endHour + 1) % 24);
                      },
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IngestionRule _buildRule() {
    final tags = _tagsText
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    return IngestionRule(
      id: widget.existingRule?.id ??
          'rule_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim().isEmpty
          ? 'Custom rule'
          : _nameController.text.trim(),
      isEnabled: widget.existingRule?.isEnabled ?? true,
      criteria: IngestionCriteria(
        type: _criteriaType,
        pattern: _pattern,
        startHour: _startHour,
        endHour: _endHour,
      ),
      targetRecipeId: _targetRecipeId,
      tags: tags,
      autoDevelop: _autoDevelop,
      addToLibrary: _addToLibrary,
    );
  }

  void _testRule() {
    HapticsUtil.selectionTick();
    final testRule = _buildRule();
    final sampleFilename = _criteriaType == CriteriaType.filenamePattern
        ? 'DSCF0248.JPG'
        : 'golden_hour_01.jpg';
    final result = widget.watchedFolderService.ruleEngine.evaluateFile(
      file: File('/Photos/Camera Drop/$sampleFilename'),
      rules: [testRule],
    );

    final matched = result.matchedRule != null;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          matched
              ? 'Matched $sampleFilename -> ${result.recipe.preset.name}'
              : 'Did not match sample file; falls back to Portra 400.',
        ),
        backgroundColor: AppColors.surfaceElevated,
      ),
    );
  }

  void _saveRule() {
    HapticsUtil.heavyAffirmation();
    final rule = _buildRule();
    if (widget.existingRule != null) {
      widget.watchedFolderService.updateRule(rule);
    } else {
      widget.watchedFolderService.addRule(rule);
    }
    Navigator.of(context).pop(rule);
  }

  String _formatHour(int h) => '${h.toString().padLeft(2, '0')}:00';

  String _whenLabel() {
    switch (_criteriaType) {
      case CriteriaType.filenamePattern:
        return 'Filename match';
      case CriteriaType.fileExtension:
        return 'Extension match';
      case CriteriaType.timeOfDay:
        return 'Match all';
      case CriteriaType.albumKeyword:
        return 'Folder keyword';
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetPreset = FilmPreset.findById(_targetRecipeId);

    return Scaffold(
      backgroundColor: AppColors.darkroomBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CheeseraPageHeader(
              title: 'Ingestion rule',
              subtitle: 'A little automation. Your signature look.',
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                children: [
                  // Rule Name Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.surfaceBorder.withOpacity(0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RULE NAME',
                          style: AppTypography.filmMetadata.copyWith(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _nameController,
                          style: AppTypography.filmHeadline.copyWith(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // WHEN Criteria Card
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.surfaceBorder.withOpacity(0.5)),
                    ),
                    child: Column(
                      children: [
                        _RuleRow(
                          label: 'WHEN',
                          isSectionHeader: true,
                          value: _whenLabel(),
                          onTap: _cycleCriteriaType,
                        ),
                        _RuleRow(
                          label: 'Filename regex',
                          value: _pattern,
                          onTap: () => _editTextValue(
                            title: 'Filename regex',
                            initialValue: _pattern,
                            onSaved: (v) => setState(() => _pattern = v),
                          ),
                        ),
                        _RuleRow(
                          label: 'Time of day',
                          value:
                              '${_formatHour(_startHour)} \u2013 ${_formatHour(_endHour)}',
                          onTap: _editTimeWindow,
                        ),
                        _RuleRow(
                          label: 'File extensions',
                          value: _extensionsDisplay,
                          onTap: () => _editTextValue(
                            title: 'File extensions',
                            initialValue: _extensionsDisplay,
                            onSaved: (v) =>
                                setState(() => _extensionsDisplay = v),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // THEN Action Card
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.surfaceBorder.withOpacity(0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                          child: Text(
                            'THEN',
                            style: AppTypography.filmMetadata.copyWith(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                        _RuleRow(
                          label: 'Film recipe',
                          value:
                              '${targetPreset.manufacturer} ${targetPreset.name}',
                          onTap: _pickRecipe,
                        ),
                        _RuleRow(
                          label: 'Attach tags',
                          value: _tagsText,
                          onTap: () => _editTextValue(
                            title: 'Attach tags',
                            initialValue: _tagsText,
                            onSaved: (v) => setState(() => _tagsText = v),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('Develop automatically',
                                    style: AppTypography.body
                                        .copyWith(fontSize: 14)),
                              ),
                              Switch(
                                value: _autoDevelop,
                                onChanged: (v) {
                                  HapticsUtil.selectionTick();
                                  setState(() => _autoDevelop = v);
                                },
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('Add to photo library',
                                    style: AppTypography.body
                                        .copyWith(fontSize: 14)),
                              ),
                              Switch(
                                value: _addToLibrary,
                                onChanged: (v) {
                                  HapticsUtil.selectionTick();
                                  setState(() => _addToLibrary = v);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  CheeseraCtaButton(
                    label: 'Test rule on a photo',
                    isPrimary: false,
                    onPressed: _testRule,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Unmatched photos use the default Portra 400 recipe.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: CheeseraCtaButton(
                label: 'Save rule',
                onPressed: _saveRule,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isSectionHeader;

  const _RuleRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.isSectionHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: isSectionHeader
                    ? AppTypography.filmMetadata.copyWith(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                        letterSpacing: 1.0,
                      )
                    : AppTypography.body.copyWith(fontSize: 14),
              ),
            ),
            Text(
              value,
              style: AppTypography.body.copyWith(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
