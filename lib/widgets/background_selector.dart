import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';

import '../models/poster_canvas_background.dart';
import '../services/template_loader.dart';

/// Sheet content: solid color ([ColorPicker]), gallery image, preset gradients, and
/// optional **bundled layout templates** from `assets/templates/`.
///
/// Calls [onChanged] on every adjustment so the parent canvas can update immediately.
/// Shows a **current selection** summary and marks which section is active on the canvas.
class BackgroundSelector extends StatelessWidget {
  const BackgroundSelector({
    super.key,
    required this.background,
    required this.onChanged,
    this.bundledTemplatesFuture,
    this.onBundledTemplateApplied,
  });

  final PosterCanvasBackground background;
  final ValueChanged<PosterCanvasBackground> onChanged;
  final Future<List<PosterTemplateManifest>>? bundledTemplatesFuture;
  final ValueChanged<TemplateApplyResult>? onBundledTemplateApplied;

  Future<void> _pickBackgroundImage(BuildContext context) async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!context.mounted) return;
      onChanged(
        background.copyWith(
          mode: PosterCanvasBackgroundMode.image,
          imageBytes: bytes,
          clearBundledTemplateLabel: true,
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not load image'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _applyColor(Color color) {
    onChanged(
      background.copyWith(
        mode: PosterCanvasBackgroundMode.solid,
        solidColor: color,
        clearBundledTemplateLabel: true,
      ),
    );
  }

  void _selectTemplate(String id) {
    onChanged(
      background.copyWith(
        mode: PosterCanvasBackgroundMode.template,
        templateId: id,
        clearBundledTemplateLabel: true,
      ),
    );
  }

  void _clearImage() {
    onChanged(
      background.copyWith(
        mode: PosterCanvasBackgroundMode.solid,
        clearImageBytes: true,
        clearBundledTemplateLabel: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final (headline, detail) = background.describeSelection();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Canvas background',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'You always see what is on the poster below.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              _CurrentSelectionCard(
                headline: headline,
                detail: detail,
                background: background,
              ),
              const SizedBox(height: 24),
              _SectionHeader(
                title: 'Solid color',
                isActiveOnCanvas:
                    background.mode == PosterCanvasBackgroundMode.solid,
              ),
              const SizedBox(height: 8),
              ColorPicker(
                pickerColor: background.solidColor,
                onColorChanged: _applyColor,
                enableAlpha: false,
                displayThumbColor: true,
                paletteType: PaletteType.hsvWithHue,
                pickerAreaHeightPercent: 0.72,
              ),
              const Divider(height: 28),
              _SectionHeader(
                title: 'Background image',
                isActiveOnCanvas:
                    background.mode == PosterCanvasBackgroundMode.image,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _pickBackgroundImage(context),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Choose from gallery'),
              ),
              if (background.imageBytes != null &&
                  background.imageBytes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _clearImage,
                  icon: const Icon(Icons.layers_clear_outlined),
                  label: const Text('Remove image (use solid color)'),
                ),
              ],
              if (bundledTemplatesFuture != null &&
                  onBundledTemplateApplied != null) ...[
                const Divider(height: 28),
                _SectionHeader(
                  title: 'Layout templates',
                  isActiveOnCanvas:
                      background.bundledTemplateLabel != null &&
                      background.mode == PosterCanvasBackgroundMode.image,
                ),
                const SizedBox(height: 6),
                Text(
                  'Full poster layouts from assets — background, sample Tamil text, and stickers.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                _BundledTemplatePicker(
                  future: bundledTemplatesFuture!,
                  onApplied: onBundledTemplateApplied!,
                ),
              ],
              const Divider(height: 28),
              _SectionHeader(
                title: 'Color & gradient templates',
                isActiveOnCanvas:
                    background.mode == PosterCanvasBackgroundMode.template,
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.4,
                ),
                itemCount: kPosterTemplateList.length,
                itemBuilder: (context, index) {
                  final t = kPosterTemplateList[index];
                  final selected = background.mode ==
                          PosterCanvasBackgroundMode.template &&
                      background.templateId == t.id;
                  final accentBorder = posterTemplateSelectionBorderColor(
                    t.id,
                    colorScheme.primary,
                  );

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _selectTemplate(t.id),
                      borderRadius: BorderRadius.circular(14),
                      child: Ink(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? accentBorder
                                : colorScheme.outlineVariant,
                            width: selected ? 3 : 1,
                          ),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: accentBorder.withValues(alpha: 0.35),
                                    blurRadius: 8,
                                    spreadRadius: 0,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: DecoratedBox(
                                  decoration:
                                      kPosterTemplateDecorations[t.id] ??
                                          BoxDecoration(
                                            color: colorScheme
                                                .surfaceContainerLow,
                                          ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                  horizontal: 8,
                                ),
                                color: colorScheme.surfaceContainerLowest,
                                child: Text(
                                  t.label,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? accentBorder
                                        : null,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrentSelectionCard extends StatelessWidget {
  const _CurrentSelectionCard({
    required this.headline,
    required this.detail,
    required this.background,
  });

  final String headline;
  final String detail;
  final PosterCanvasBackground background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card.filled(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _SelectionPreview(background: background),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current choice',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    headline,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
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

class _SelectionPreview extends StatelessWidget {
  const _SelectionPreview({required this.background});

  final PosterCanvasBackground background;

  static const double _size = 76;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final outline = theme.colorScheme.outline.withValues(alpha: 0.45);

    switch (background.mode) {
      case PosterCanvasBackgroundMode.solid:
        return Container(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: background.solidColor,
            border: Border.all(color: outline, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        );
      case PosterCanvasBackgroundMode.image:
        final bytes = background.imageBytes;
        if (bytes != null && bytes.isNotEmpty) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              bytes,
              width: _size,
              height: _size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  _previewPlaceholder(theme),
            ),
          );
        }
        return _previewPlaceholder(theme);
      case PosterCanvasBackgroundMode.template:
        return SizedBox(
          width: _size,
          height: _size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: outline, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: posterTemplateSelectionBorderColor(
                    background.templateId,
                    theme.colorScheme.primary,
                  ).withValues(alpha: 0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: DecoratedBox(
                decoration:
                    kPosterTemplateDecorations[background.templateId] ??
                        BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHigh,
                        ),
              ),
            ),
          ),
        );
    }
  }

  Widget _previewPlaceholder(ThemeData theme) {
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
        color: theme.colorScheme.surfaceContainerLow,
      ),
      child: Icon(
        Icons.image_not_supported_outlined,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _BundledTemplatePicker extends StatelessWidget {
  const _BundledTemplatePicker({
    required this.future,
    required this.onApplied,
  });

  final Future<List<PosterTemplateManifest>> future;
  final ValueChanged<TemplateApplyResult> onApplied;

  Future<void> _apply(BuildContext context, PosterTemplateManifest m) async {
    try {
      final result = await TemplateLoader.materialize(m);
      if (!context.mounted) return;
      onApplied(result);
      Navigator.of(context).pop();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load template: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FutureBuilder<List<PosterTemplateManifest>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final list = snapshot.data ?? [];
        if (list.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'No templates found. Add assets/templates/your_id/manifest.json plus images, then run flutter pub get.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.85,
          ),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final m = list[index];
            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _apply(context, m),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colorScheme.outlineVariant,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Image.asset(
                            m.resolvedBackgroundAssetPath,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => ColoredBox(
                              color: colorScheme.surfaceContainerHigh,
                              child: Icon(
                                Icons.layers_outlined,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 6,
                          ),
                          color: colorScheme.surfaceContainerLowest,
                          child: Text(
                            m.label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.isActiveOnCanvas,
  });

  final String title;
  final bool isActiveOnCanvas;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (isActiveOnCanvas)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Chip(
              avatar: Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              label: const Text('On canvas'),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
              labelStyle: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
