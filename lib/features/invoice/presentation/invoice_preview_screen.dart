import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/india/indian_number_format.dart';
import '../../../pdf/invoice_templates.dart';
import '../data/invoice_pdf_builder.dart';
import '../domain/invoice_template.dart';

/// Pure-Flutter in-app A4 invoice preview with instant live template switching,
/// pinch-to-zoom, and 1-tap PDF export & share.
class InvoicePreviewScreen extends StatefulWidget {
  const InvoicePreviewScreen({
    super.key,
    required this.payload,
    required this.initialTemplate,
  });

  final InvoicePdfPayload payload;
  final InvoiceTemplateType initialTemplate;

  @override
  State<InvoicePreviewScreen> createState() => _InvoicePreviewScreenState();
}

class _InvoicePreviewScreenState extends State<InvoicePreviewScreen> {
  late InvoiceTemplateType _template;
  bool _showSignatory = true;
  SignatoryAlignment _signatoryAlignment = SignatoryAlignment.right;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _template = widget.initialTemplate;
    _showSignatory = widget.payload.showSignatory;
    _signatoryAlignment = widget.payload.signatoryAlignment;
  }

  InvoicePdfPayload get _effectivePayload => widget.payload.copyWith(
        showSignatory: _showSignatory,
        signatoryAlignment: _signatoryAlignment,
      );

  Future<File> _writePdfFile() async {
    final bytes = await InvoicePdfBuilder.build(_effectivePayload, _template);
    final dir = await getTemporaryDirectory();
    final fileName = '${widget.payload.invoiceNumber}_${_template.name}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> _openExternalPdf() async {
    setState(() => _isExporting = true);
    try {
      final file = await _writePdfFile();
      if (!mounted) return;
      await OpenFile.open(file.path);
    } catch (e) {
      if (!mounted) return;
      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
        SnackBar(content: Text('Could not open PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _sharePdf() async {
    setState(() => _isExporting = true);
    try {
      final file = await _writePdfFile();
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'Invoice ${widget.payload.invoiceNumber}',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
        SnackBar(content: Text('Could not share PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_template);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(_template),
          ),
          title: Text(
            'Preview • #${widget.payload.invoiceNumber}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          actions: [
            if (widget.payload.isEstimate)
              TextButton.icon(
                onPressed: () {
                  final p = widget.payload;
                  final newNum = p.invoiceNumber.startsWith('EST')
                      ? p.invoiceNumber.replaceFirst('EST', 'INV')
                      : 'INV-${DateTime.now().millisecondsSinceEpoch % 10000}';
                  final converted = InvoicePdfPayload(
                    invoiceNumber: newNum,
                    issueDate: p.issueDate,
                    dueDate: p.dueDate,
                    isEstimate: false,
                    businessName: p.businessName,
                    businessEmail: p.businessEmail,
                    businessPhone: p.businessPhone,
                    businessAddress: p.businessAddress,
                    businessGstin: p.businessGstin,
                    clientName: p.clientName,
                    clientCompany: p.clientCompany,
                    clientAddress: p.clientAddress,
                    clientEmail: p.clientEmail,
                    clientGstin: p.clientGstin,
                    currencySymbol: p.currencySymbol,
                    taxPercentage: p.taxPercentage,
                    discountPercentage: p.discountPercentage,
                    notes: p.notes,
                    upiUri: p.upiUri,
                    items: p.items,
                    logoBytes: p.logoBytes,
                    signatureBytes: p.signatureBytes,
                    stampBytes: p.stampBytes,
                    showSignatory: p.showSignatory,
                    signatoryAlignment: p.signatoryAlignment,
                    isInterState: p.isInterState,
                  );
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => InvoicePreviewScreen(
                        payload: converted,
                        initialTemplate: _template,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.receipt_long_rounded, size: 18),
                label: const Text('To Invoice'),
              ),
          ],
        ),
        body: Column(
          children: [
            // Live 5-Template Switcher Strip
            SizedBox(
              height: 46,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: kInvoiceTemplates.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final meta = kInvoiceTemplates[index];
                  final selected = meta.type == _template;
                  return ChoiceChip(
                    label: Text(meta.name),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: colorScheme.primary,
                    backgroundColor: colorScheme.surfaceContainerLowest,
                    side: BorderSide(
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.outline,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? colorScheme.onPrimary
                          : colorScheme.onSurface,
                    ),
                    onSelected: (_) => setState(() => _template = meta.type),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            // Signatory Visibility & Alignment Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Signatory'),
                    selected: _showSignatory,
                    onSelected: (v) => setState(() => _showSignatory = v),
                    visualDensity: VisualDensity.compact,
                  ),
                  const Spacer(),
                  if (_showSignatory)
                    SegmentedButton<SignatoryAlignment>(
                      showSelectedIcon: false,
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      segments: const [
                        ButtonSegment(
                          value: SignatoryAlignment.left,
                          icon: Icon(Icons.format_align_left, size: 16),
                        ),
                        ButtonSegment(
                          value: SignatoryAlignment.center,
                          icon: Icon(Icons.format_align_center, size: 16),
                        ),
                        ButtonSegment(
                          value: SignatoryAlignment.right,
                          icon: Icon(Icons.format_align_right, size: 16),
                        ),
                      ],
                      selected: {_signatoryAlignment},
                      onSelectionChanged: (s) {
                        setState(() => _signatoryAlignment = s.first);
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Pinch-to-Zoom A4 Invoice Sheet
            Expanded(
              child: InteractiveViewer(
                minScale: 0.75,
                maxScale: 2.5,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: _A4PreviewSheet(
                        payload: _effectivePayload,
                        template: _template,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLowest,
            border: Border(top: BorderSide(color: colorScheme.outline)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isExporting ? null : _openExternalPdf,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: BorderSide(color: colorScheme.outline),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 19),
                      label: const Text(
                        'Open PDF',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _isExporting ? null : _sharePdf,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isExporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.share_outlined, size: 19),
                      label: const Text(
                        'Share PDF',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _A4PreviewSheet extends StatelessWidget {
  const _A4PreviewSheet({
    required this.payload,
    required this.template,
  });

  final InvoicePdfPayload payload;
  final InvoiceTemplateType template;

  @override
  Widget build(BuildContext context) {
    final meta = getTemplateMeta(template);
    final accent = meta.primaryColor;
    final softBg = meta.secondaryColor;
    final isCompact = template == InvoiceTemplateType.compactRetail;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      padding: EdgeInsets.all(isCompact ? 16 : 22),
      child: DefaultTextStyle(
        style: const TextStyle(color: Color(0xFF111615), fontSize: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (template == InvoiceTemplateType.classicGst) ...[
              Center(
                child: Text(
                  payload.isEstimate ? 'ESTIMATE / QUOTATION' : 'TAX INVOICE',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (payload.logoBytes != null) ...[
                      Image.memory(payload.logoBytes!, width: 38, height: 34),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            payload.businessName.isEmpty
                                ? 'Your Business'
                                : payload.businessName,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                          if (payload.businessAddress.isNotEmpty)
                            Text(
                              payload.businessAddress,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                            ),
                          if (payload.businessGstin.isNotEmpty)
                            Text(
                              'GSTIN: ${payload.businessGstin}',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Invoice: ${payload.invoiceNumber}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                        Text(
                          'Issue Date: ${payload.issueDate}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: Colors.black54,
                          ),
                        ),
                        Text(
                          'Due Date: ${payload.dueDate}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BILL TO',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              payload.clientCompany.isNotEmpty
                                  ? payload.clientCompany
                                  : (payload.clientName.isNotEmpty
                                      ? payload.clientName
                                      : 'Client'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (payload.clientAddress.isNotEmpty)
                              Text(
                                payload.clientAddress,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const VerticalDivider(
                        color: Color(0xFFCBD5E1),
                        width: 18,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'INVOICE DETAILS',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Invoice No: ${payload.invoiceNumber}',
                              style: const TextStyle(fontSize: 10),
                            ),
                            Text(
                              'Date: ${payload.issueDate}',
                              style: const TextStyle(fontSize: 10),
                            ),
                            Text(
                              'Due: ${payload.dueDate}',
                              style: const TextStyle(fontSize: 10),
                            ),
                            Text(
                              'GST: ${payload.taxPercentage.toStringAsFixed(2)}%',
                              style: const TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'PARTICULARS',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
              const SizedBox(height: 6),
            ] else ...[
              _buildHeader(accent, softBg, isCompact),
              SizedBox(height: isCompact ? 12 : 18),
              _buildPartiesAndMeta(accent, softBg),
              SizedBox(height: isCompact ? 12 : 18),
            ],
            _buildItemsTable(accent, softBg, isCompact),
            const SizedBox(height: 16),
            _buildTotals(accent, softBg),
            if (template == InvoiceTemplateType.classicGst) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Text(
                  'Amount in Words: ${IndianNumberFormat.paiseToEnglishWords((payload.grandTotal * 100).round())}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
            if (payload.notes.trim().isNotEmpty ||
                (payload.upiUri != null && payload.upiUri!.isNotEmpty)) ...[
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (payload.notes.trim().isNotEmpty)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notes & Payment Terms',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(payload.notes, style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                  if (payload.upiUri != null && payload.upiUri!.isNotEmpty) ...[
                    if (payload.notes.trim().isNotEmpty)
                      const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: softBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: accent.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.qr_code_2_rounded, size: 30, color: accent),
                          const SizedBox(height: 2),
                          Text(
                            'UPI QR on PDF',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (payload.showSignatory &&
                (template == InvoiceTemplateType.corporatePro ||
                    template == InvoiceTemplateType.classicGst ||
                    payload.signatureBytes != null ||
                    payload.stampBytes != null)) ...[
              const SizedBox(height: 22),
              Align(
                alignment: switch (payload.signatoryAlignment) {
                  SignatoryAlignment.left => Alignment.centerLeft,
                  SignatoryAlignment.center => Alignment.center,
                  SignatoryAlignment.right => Alignment.centerRight,
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (payload.signatureBytes != null ||
                        payload.stampBytes != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (payload.stampBytes != null)
                            Image.memory(
                              payload.stampBytes!,
                              width: 42,
                              height: 42,
                              fit: BoxFit.contain,
                            ),
                          if (payload.stampBytes != null &&
                              payload.signatureBytes != null)
                            const SizedBox(width: 8),
                          if (payload.signatureBytes != null)
                            Image.memory(
                              payload.signatureBytes!,
                              width: 100,
                              height: 36,
                              fit: BoxFit.contain,
                            ),
                        ],
                      )
                    else
                      const SizedBox(height: 24),
                    const SizedBox(height: 4),
                    Container(width: 150, height: 1, color: Colors.black26),
                    const SizedBox(height: 4),
                    Text(
                      'Authorized Signatory',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    Text(
                      payload.businessName.isEmpty
                          ? 'Business'
                          : payload.businessName,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color accent, Color softBg, bool isCompact) {
    final titleText = payload.isEstimate
        ? 'ESTIMATE'
        : template == InvoiceTemplateType.classicGst
            ? 'TAX INVOICE'
            : isCompact
                ? 'RECEIPT / INVOICE'
                : 'INVOICE';
    final businessTitle =
        payload.businessName.isEmpty ? 'Your Business' : payload.businessName;

    if (template == InvoiceTemplateType.corporatePro) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: accent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  if (payload.logoBytes != null) ...[
                    Image.memory(payload.logoBytes!, width: 34, height: 34),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      businessTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  titleText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '#${payload.invoiceNumber}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (template == InvoiceTemplateType.modernMinimal) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: accent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  if (payload.logoBytes != null) ...[
                    Image.memory(payload.logoBytes!, width: 32, height: 32),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      businessTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'INVOICE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '#${payload.invoiceNumber}',
                  style: const TextStyle(color: Colors.white70, fontSize: 10.5),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (template == InvoiceTemplateType.compactRetail) {
      return Column(
        children: [
          if (payload.logoBytes != null) ...[
            Image.memory(payload.logoBytes!, width: 34, height: 34),
            const SizedBox(height: 4),
          ],
          Text(
            businessTitle,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          if (payload.businessAddress.isNotEmpty)
            Text(
              payload.businessAddress,
              style: const TextStyle(fontSize: 9.5, color: Colors.black54),
            ),
          const SizedBox(height: 8),
          Divider(color: accent, thickness: 1.5, height: 1),
          const SizedBox(height: 6),
          Text(
            titleText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      );
    }

    if (template == InvoiceTemplateType.creativeBranded) {
      const orange = Color(0xFFB45309);
      return Container(
        padding: const EdgeInsets.only(left: 12, top: 6, bottom: 6),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: accent, width: 5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    businessTitle.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: accent,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      titleText,
                      style: TextStyle(
                        color: accent,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '#${payload.invoiceNumber}',
                      style: const TextStyle(
                        color: orange,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(width: 56, height: 3, color: orange),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: accent,
            width: template == InvoiceTemplateType.classicGst ? 2 : 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (payload.logoBytes != null) ...[
                Image.memory(payload.logoBytes!, width: 34, height: 34),
                const SizedBox(width: 8),
              ],
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    businessTitle,
                    style: TextStyle(
                      fontSize: isCompact ? 13 : 15,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  if (payload.businessAddress.isNotEmpty)
                    Text(
                      payload.businessAddress,
                      style: const TextStyle(fontSize: 10, color: Colors.black54),
                    ),
                ],
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                titleText,
                style: TextStyle(
                  fontSize: isCompact ? 13 : 16,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
              Text(
                '#${payload.invoiceNumber}',
                style: const TextStyle(fontSize: 10.5, color: Colors.black54),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPartiesAndMeta(Color accent, Color softBg) {
    final clientTitle = payload.clientCompany.isNotEmpty
        ? payload.clientCompany
        : (payload.clientName.isNotEmpty ? payload.clientName : 'Client');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'BILL TO',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                clientTitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (payload.clientAddress.isNotEmpty)
                Text(
                  payload.clientAddress,
                  style: const TextStyle(fontSize: 10.5, color: Colors.black54),
                ),
              if (payload.clientEmail.isNotEmpty)
                Text(
                  payload.clientEmail,
                  style: const TextStyle(fontSize: 10.5, color: Colors.black54),
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: softBg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Issue: ${payload.issueDate}',
                style: const TextStyle(fontSize: 10),
              ),
              const SizedBox(height: 2),
              Text(
                'Due: ${payload.dueDate}',
                style: const TextStyle(fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemsTable(Color accent, Color softBg, bool isCompact) {
    final isMinimal = template == InvoiceTemplateType.modernMinimal;
    return Table(
      border: isMinimal
          ? const TableBorder(
              horizontalInside: BorderSide(color: Colors.black12, width: 0.7),
            )
          : TableBorder.all(color: Colors.black12, width: 0.7),
      columnWidths: const {
        0: FlexColumnWidth(2.6),
        1: FlexColumnWidth(0.8),
        2: FlexColumnWidth(1.75),
        3: FlexColumnWidth(1.85),
      },
      children: [
        TableRow(
          decoration: BoxDecoration(
            color: isMinimal ? softBg : accent,
          ),
          children: [
            _cell('Description', isHeader: true, accent: accent, isMinimal: isMinimal),
            _cell('Qty', isHeader: true, align: TextAlign.right, accent: accent, isMinimal: isMinimal),
            _cell('Rate', isHeader: true, align: TextAlign.right, accent: accent, isMinimal: isMinimal),
            _cell('Amount', isHeader: true, align: TextAlign.right, accent: accent, isMinimal: isMinimal),
          ],
        ),
        ...payload.items.map(
          (item) => TableRow(
            children: [
              _cell(item.description.isEmpty ? 'Item' : item.description, isCompact: isCompact),
              _cell(
                item.quantity.toStringAsFixed(
                  item.quantity == item.quantity.roundToDouble() ? 0 : 2,
                ),
                align: TextAlign.right,
                isCompact: isCompact,
              ),
              _cell(
                '${payload.currencySymbol}${item.price.toStringAsFixed(2)}',
                align: TextAlign.right,
                isCompact: isCompact,
              ),
              _cell(
                '${payload.currencySymbol}${item.lineTotal.toStringAsFixed(2)}',
                align: TextAlign.right,
                isCompact: isCompact,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cell(
    String text, {
    bool isHeader = false,
    bool isCompact = false,
    bool isMinimal = false,
    Color? accent,
    TextAlign align = TextAlign.left,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 8,
        vertical: isCompact ? 5 : 8,
      ),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: isCompact ? 10 : 11,
          fontWeight: isHeader ? FontWeight.w700 : FontWeight.w400,
          color: isHeader
              ? (isMinimal ? accent : Colors.white)
              : const Color(0xFF111615),
        ),
      ),
    );
  }

  Widget _buildTotals(Color accent, Color softBg) {
    final halfTax = payload.taxAmount / 2;
    final halfRate = payload.taxPercentage / 2;

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        width: 210,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: softBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: accent.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            _totalRow(
              'Subtotal',
              '${payload.currencySymbol}${payload.grossSubtotal.toStringAsFixed(2)}',
            ),
            if (payload.discountPercentage > 0)
              _totalRow(
                'Discount (${payload.discountPercentage.toStringAsFixed(1)}%)',
                '-${payload.currencySymbol}${payload.discountAmount.toStringAsFixed(2)}',
              ),
            if (template == InvoiceTemplateType.classicGst) ...[
              if (payload.isInterState)
                _totalRow(
                  'IGST (${payload.taxPercentage.toStringAsFixed(2)}%)',
                  '${payload.currencySymbol}${payload.taxAmount.toStringAsFixed(2)}',
                )
              else ...[
                _totalRow(
                  'CGST (${halfRate.toStringAsFixed(2)}%)',
                  '${payload.currencySymbol}${halfTax.toStringAsFixed(2)}',
                ),
                _totalRow(
                  'SGST (${halfRate.toStringAsFixed(2)}%)',
                  '${payload.currencySymbol}${halfTax.toStringAsFixed(2)}',
                ),
              ],
            ] else ...[
              _totalRow(
                'Tax (${payload.taxPercentage.toStringAsFixed(1)}%)',
                '${payload.currencySymbol}${payload.taxAmount.toStringAsFixed(2)}',
              ),
            ],
            Divider(color: accent.withValues(alpha: 0.4), height: 12),
            _totalRow(
              'Grand Total',
              '${payload.currencySymbol}${payload.grandTotal.toStringAsFixed(2)}',
              isBold: true,
              color: accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 12 : 10.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: color ?? const Color(0xFF111615),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 12 : 10.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: color ?? const Color(0xFF111615),
            ),
          ),
        ],
      ),
    );
  }
}
