import 'package:flutter/material.dart';
import '../models/category.dart';
import '../state/reminder_store.dart';
import '../theme/app_theme.dart';

const List<(String label, int colorValue)> kCategorySwatches = [
  ('White', 0xFFFFFFFF),
  ('Silver', 0xFFD4D4D4),
  ('Ash', 0xFFA3A3A3),
  ('Slate', 0xFF737373),
  ('Crimson', 0xFFFF7B72),
  ('Amber', 0xFFFFB77D),
  ('Emerald', 0xFF79DB8D),
  ('Indigo', 0xFF818CF8),
];

Future<void> showCategoryEditorDialog(
  BuildContext context, {
  required ReminderStore store,
  CategoryItem? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _CategoryEditorDialog(
      store: store,
      existing: existing,
    ),
  );
}

class _CategoryEditorDialog extends StatefulWidget {
  const _CategoryEditorDialog({
    required this.store,
    this.existing,
  });

  final ReminderStore store;
  final CategoryItem? existing;

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _subtitleController;
  late String _selectedIconKey;
  late int _selectedColorValue;
  String? _errorText;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _subtitleController =
        TextEditingController(text: widget.existing?.subtitle ?? '');
    _selectedIconKey = widget.existing?.iconKey ?? 'home';
    _selectedColorValue = widget.existing?.colorValue ?? 0xFFFFFFFF;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subtitleController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Enter a category name');
      return;
    }
    setState(() {
      _errorText = null;
      _saving = true;
    });

    if (_isEditing) {
      await widget.store.updateCategory(
        widget.existing!.copyWith(
          name: name,
          subtitle: _subtitleController.text.trim(),
          iconKey: _selectedIconKey,
          colorValue: _selectedColorValue,
        ),
      );
    } else {
      await widget.store.addCategory(
        name: name,
        subtitle: _subtitleController.text.trim(),
        iconKey: _selectedIconKey,
        colorValue: _selectedColorValue,
      );
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null || existing.isSystem) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: const Text('Delete category?'),
          content: Text(
            'Reminders in "${existing.name}" will be moved to Personal.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await widget.store.deleteCategory(existing.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final iconEntries = kCategoryIcons.entries.toList();

    return Dialog(
      backgroundColor: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.borderXl,
        side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.16)),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEditing ? 'Edit Category' : 'New Category',
                    style: textTheme.headlineSmall,
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close dialog',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Name Input
              Text(
                'Category Name',
                style: textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextField(
                controller: _nameController,
                autofocus: !_isEditing,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'e.g., Finance, Home, Study',
                  errorText: _errorText,
                ),
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: AppSpacing.md),

              // Subtitle Input
              Text(
                'Description (optional)',
                style: textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextField(
                controller: _subtitleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g., Bills, budgets & taxes',
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Color Swatches
              Text(
                'Color Swatch',
                style: textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: kCategorySwatches.map((entry) {
                  final (label, value) = entry;
                  final selected = _selectedColorValue == value;
                  return Tooltip(
                    message: label,
                    child: InkWell(
                      onTap: () =>
                          setState(() => _selectedColorValue = value),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 34,
                        height: 34,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? scheme.primary
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Color(value),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.md),

              // Icon Grid (5 columns matching Stitch mockup)
              Text(
                'Icon',
                style: textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.sm),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: iconEntries.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: AppSpacing.xs + 2,
                  mainAxisSpacing: AppSpacing.xs + 2,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, index) {
                  final entry = iconEntries[index];
                  final selected = _selectedIconKey == entry.key;
                  return Material(
                    color: selected
                        ? scheme.primary.withValues(alpha: 0.22)
                        : scheme.surfaceContainer,
                    borderRadius: AppRadii.borderMd,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () =>
                          setState(() => _selectedIconKey = entry.key),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.borderMd,
                          border: Border.all(
                            color: selected
                                ? scheme.primary.withValues(alpha: 0.65)
                                : scheme.outlineVariant.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Icon(
                          entry.value,
                          size: 20,
                          color: selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),

              // Footer Actions
              Row(
                children: [
                  if (_isEditing && !widget.existing!.isSystem)
                    TextButton.icon(
                      onPressed: _saving ? null : _confirmDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm + 2,
                      ),
                    ),
                    child: Text(_isEditing ? 'Save' : 'Create'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
