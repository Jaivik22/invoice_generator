import 'package:flutter/material.dart';
import '../../domain/invoice_template.dart';

/// Visual bottom-sheet picker displaying miniature A4 previews of all 5 templates.
class TemplatePickerSheet extends StatefulWidget {
  const TemplatePickerSheet({
    super.key,
    required this.initialTemplate,
  });

  final InvoiceTemplateType initialTemplate;

  static Future<InvoiceTemplateType?> show(
    BuildContext context, {
    required InvoiceTemplateType currentTemplate,
  }) {
    return showModalBottomSheet<InvoiceTemplateType>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TemplatePickerSheet(initialTemplate: currentTemplate),
    );
  }

  @override
  State<TemplatePickerSheet> createState() => _TemplatePickerSheetState();
}

class _TemplatePickerSheetState extends State<TemplatePickerSheet> {
  late InvoiceTemplateType _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialTemplate;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Choose Invoice Template',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '5 pro layouts for GST & global billing',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: GridView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.66,
                ),
                itemCount: kInvoiceTemplates.length,
                itemBuilder: (context, index) {
                  final meta = kInvoiceTemplates[index];
                  final isSelected = meta.type == _selected;
                  return _TemplateCard(
                    meta: meta,
                    isSelected: isSelected,
                    onTap: () => setState(() => _selected = meta.type),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(_selected),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(
                    'Apply ${getTemplateMeta(_selected).name}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.meta,
    required this.isSelected,
    required this.onTap,
  });

  final InvoiceTemplateMeta meta;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: isSelected
              ? meta.secondaryColor.withValues(alpha: 0.55)
              : colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? meta.primaryColor : colorScheme.outlineVariant,
            width: isSelected ? 2.2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  _MiniA4Preview(meta: meta),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: isSelected
                        ? CircleAvatar(
                            radius: 11,
                            backgroundColor: meta.primaryColor,
                            child: const Icon(
                              Icons.check,
                              size: 14,
                              color: Colors.white,
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: meta.secondaryColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              meta.badge,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: meta.primaryColor,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              meta.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: isSelected ? meta.primaryColor : colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              meta.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 10.5,
                height: 1.25,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniA4Preview extends StatelessWidget {
  const _MiniA4Preview({required this.meta});

  final InvoiceTemplateMeta meta;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _bar(widthFactor: 0.55, height: 5, color: Colors.black26),
                  const SizedBox(height: 4),
                  _bar(widthFactor: 0.35, height: 4, color: Colors.black12),
                  const SizedBox(height: 8),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: meta.secondaryColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _bar(widthFactor: 0.9, height: 4, color: Colors.black12),
                  const SizedBox(height: 3),
                  _bar(widthFactor: 0.8, height: 4, color: Colors.black12),
                  const SizedBox(height: 3),
                  _bar(widthFactor: 0.85, height: 4, color: Colors.black12),
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      width: 46,
                      height: 12,
                      decoration: BoxDecoration(
                        color: meta.primaryColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    switch (meta.type) {
      case InvoiceTemplateType.corporatePro:
        return Container(
          height: 26,
          color: meta.primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.centerLeft,
          child: _bar(widthFactor: 0.45, height: 5, color: Colors.white),
        );
      case InvoiceTemplateType.creativeBranded:
        return Container(
          height: 24,
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: meta.primaryColor, width: 5),
            ),
            color: meta.secondaryColor,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.centerLeft,
          child: _bar(widthFactor: 0.5, height: 5, color: meta.primaryColor),
        );
      case InvoiceTemplateType.modernMinimal:
        return Container(
          height: 22,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.bottomLeft,
          child: _bar(widthFactor: 0.4, height: 6, color: meta.primaryColor),
        );
      case InvoiceTemplateType.compactRetail:
        return Container(
          height: 18,
          color: Colors.grey.shade200,
          alignment: Alignment.center,
          child: _bar(widthFactor: 0.35, height: 4, color: Colors.black54),
        );
      case InvoiceTemplateType.classicGst:
        return Container(
          height: 22,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: meta.primaryColor, width: 2),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.centerLeft,
          child: _bar(widthFactor: 0.5, height: 5, color: meta.primaryColor),
        );
    }
  }

  Widget _bar({
    required double widthFactor,
    required double height,
    required Color color,
  }) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
