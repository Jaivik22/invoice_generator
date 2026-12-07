import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/india/upi_qr_helper.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../model/invoice_info.dart';
import '../../invoice/data/invoice_pdf_builder.dart';
import '../../invoice/domain/invoice_template.dart';
import '../../invoice/presentation/invoice_preview_screen.dart';

enum _BotStep {
  chooseDocType,
  chooseClient,
  chooseItem,
  chooseQty,
  enterPrice,
  chooseGst,
  ready,
}

class _ChatMessage {
  const _ChatMessage({required this.text, required this.isUser});
  final String text;
  final bool isUser;
}

/// Guided WhatsApp-style offline invoice assistant for effortless billing.
class QuickBillBotScreen extends StatefulWidget {
  const QuickBillBotScreen({super.key});

  @override
  State<QuickBillBotScreen> createState() => _QuickBillBotScreenState();
}

class _QuickBillBotScreenState extends State<QuickBillBotScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();

  final List<_ChatMessage> _messages = [];
  _BotStep _step = _BotStep.chooseDocType;

  bool _isEstimate = false;
  String _clientCompany = '';
  String _clientEmail = '';
  String _clientCityStateZip = '';
  String _clientCountry = '';

  final List<InvoicePdfLineItem> _items = [];
  String _pendingItemName = '';
  double _pendingItemQty = 1.0;
  double _taxPercentage = 0.0;
  bool _savedToHistory = false;

  late Map<String, String> _businessProfile;
  late String _invoiceNumber;

  @override
  void initState() {
    super.initState();
    _initConversation();
  }

  void _initConversation() {
    _businessProfile = AppSettingsController.getDefaultBusinessProfile();
    final count = Hive.isBoxOpen('invoiceBox')
        ? Hive.box<InvoiceInfo>('invoiceBox').length + 1
        : 1;
    _invoiceNumber = 'INV-${count.toString().padLeft(3, '0')}';

    _messages.clear();
    _items.clear();
    _isEstimate = false;
    _clientCompany = '';
    _clientEmail = '';
    _clientCityStateZip = '';
    _clientCountry = '';
    _pendingItemName = '';
    _pendingItemQty = 1.0;
    _taxPercentage = 0.0;
    _savedToHistory = false;
    _step = _BotStep.chooseDocType;

    _addBot(
      'Hi! Let\'s create your bill in 4 quick taps.\nWhat would you like to make?',
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _inputController.dispose();
    super.dispose();
  }

  void _addBot(String text) {
    _messages.add(_ChatMessage(text: text, isUser: false));
    _scrollToBottom();
  }

  void _addUser(String text) {
    _messages.add(_ChatMessage(text: text, isUser: true));
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String get _currency => _businessProfile['currency']?.isNotEmpty == true
      ? _businessProfile['currency']!
      : '₹';

  List<InvoiceInfo> _getSavedClients() {
    if (!Hive.isBoxOpen('invoiceBox')) return [];
    final seen = <String>{};
    final result = <InvoiceInfo>[];
    for (final info in Hive.box<InvoiceInfo>('invoiceBox').values) {
      final name = info.clientCompany.trim();
      if (name.isNotEmpty && seen.add(name.toLowerCase())) {
        result.add(info);
      }
    }
    return result.take(6).toList();
  }

  void _selectDocType(bool isEstimate) {
    setState(() {
      _isEstimate = isEstimate;
      if (isEstimate && _invoiceNumber.startsWith('INV-')) {
        _invoiceNumber = _invoiceNumber.replaceFirst('INV-', 'EST-');
      }
      _addUser(isEstimate ? 'Estimate / Quote' : 'Tax Invoice');
      _step = _BotStep.chooseClient;
      _addBot('Who is this ${isEstimate ? 'estimate' : 'bill'} for?\nTap a saved customer or type a name below.');
    });
  }

  void _selectClient({
    required String name,
    String email = '',
    String city = '',
    String country = '',
  }) {
    if (name.trim().isEmpty) return;
    setState(() {
      _clientCompany = name.trim();
      _clientEmail = email;
      _clientCityStateZip = city;
      _clientCountry = country;
      _addUser(_clientCompany);
      _step = _BotStep.chooseItem;
      _addBot('Got it! What did you sell to $_clientCompany?\nTap a saved item or type an item name.');
    });
  }

  void _selectCatalogItem(String name, double price) {
    setState(() {
      _pendingItemName = name;
      _addUser('$name ($_currency${price.toStringAsFixed(0)})');
      _items.add(
        InvoicePdfLineItem(
          description: name,
          quantity: 1.0,
          price: price,
        ),
      );
      _step = _BotStep.chooseQty;
      _addBot('How many "$name"?');
    });
  }

  void _startCustomItem(String name) {
    if (name.trim().isEmpty) return;
    setState(() {
      _pendingItemName = name.trim();
      _addUser(_pendingItemName);
      _step = _BotStep.chooseQty;
      _addBot('How many "$_pendingItemName"?');
    });
  }

  void _selectQty(double qty) {
    if (qty <= 0) return;
    setState(() {
      _pendingItemQty = qty;
      _addUser(qty == qty.roundToDouble() ? '${qty.toInt()}' : '$qty');

      // If item came from catalog (already appended as last item with price), update its qty
      if (_items.isNotEmpty && _items.last.description == _pendingItemName) {
        final last = _items.removeLast();
        _items.add(
          InvoicePdfLineItem(
            description: last.description,
            quantity: qty,
            price: last.price,
          ),
        );
        _step = _BotStep.chooseItem;
        _addBot('Added ${qty.toInt()} × ${last.description}.\nAdd another item or tap Done?');
      } else {
        _step = _BotStep.enterPrice;
        _addBot('What is the price of 1 "$_pendingItemName" (in $_currency)?');
      }
    });
  }

  Future<void> _enterPrice(double price) async {
    if (price < 0) return;
    await AppSettingsController.saveCatalogItem(_pendingItemName, price);
    if (!mounted) return;
    setState(() {
      _items.add(
        InvoicePdfLineItem(
          description: _pendingItemName,
          quantity: _pendingItemQty,
          price: price,
        ),
      );
      _addUser('$_currency${price.toStringAsFixed(2)}');
      _step = _BotStep.chooseItem;
      _addBot('Added $_pendingItemName.\nAdd another item or tap Done?');
    });
  }

  void _finishItems() {
    if (_items.isEmpty) return;
    setState(() {
      _addUser('Done with items (${_items.length})');
      _step = _BotStep.chooseGst;
      _addBot('Any GST / Tax to add?');
    });
  }

  void _selectGst(double gst) {
    setState(() {
      _taxPercentage = gst;
      _addUser(gst == 0 ? 'No GST (0%)' : '${gst.toStringAsFixed(0)}% GST');
      _step = _BotStep.ready;
      final total = _computeGrandTotal();
      _addBot(
        'All done! $_invoiceNumber for $_clientCompany is ready.\nTotal: $_currency${total.toStringAsFixed(2)}',
      );
    });
  }

  double _computeGrandTotal() {
    final sub = _items.fold(0.0, (sum, i) => sum + i.lineTotal);
    return sub + (sub * _taxPercentage / 100.0);
  }

  Future<Uint8List?> _readFileBytes(String? path) async {
    if (path == null || path.isEmpty) return null;
    final f = File(path);
    if (!f.existsSync()) return null;
    return f.readAsBytes();
  }

  Future<void> _saveToHistory() async {
    if (_savedToHistory || !Hive.isBoxOpen('invoiceBox')) return;
    final today = DateTime.now().toString().split(' ')[0];
    final info = InvoiceInfo(
      businessName: _businessProfile['businessName'] ?? '',
      businessAddress: _businessProfile['businessAddress'] ?? '',
      clientEmail: _clientEmail,
      yourName: _businessProfile['yourName'] ?? '',
      companyCityStateZip: _businessProfile['companyCityStateZip'] ?? '',
      companyCountry: _businessProfile['companyCountry'] ?? '',
      clientCompany: _clientCompany,
      clientCityStateZip: _clientCityStateZip,
      clientCountry: _clientCountry,
      invoiceNumber: _invoiceNumber,
      invoiceDate: today,
      dueDate: today,
      currency: _currency,
      taxPercentage: _taxPercentage,
      logoPath: _businessProfile['logoPath'],
      taxId: _businessProfile['taxId'] ?? '',
    );
    final key = '$_invoiceNumber (${_clientCompany.split(' ').first})';
    await Hive.box<InvoiceInfo>('invoiceBox').put(key, info);
    if (mounted) {
      setState(() => _savedToHistory = true);
      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
        SnackBar(content: Text('Saved "$key"')),
      );
    }
  }

  Future<void> _openPreview() async {
    final today = DateTime.now().toString().split(' ')[0];
    final upi = _businessProfile['upiId'] ?? '';
    final bizName = _businessProfile['businessName'] ?? '';
    final totalPaise = (_computeGrandTotal() * 100).round();

    final payload = InvoicePdfPayload(
      businessName: bizName,
      businessAddress: _businessProfile['businessAddress'] ?? '',
      businessEmail: _businessProfile['businessEmail'] ?? '',
      businessPhone: _businessProfile['businessPhone'] ?? '',
      businessGstin: _businessProfile['taxId'] ?? '',
      clientName: '',
      clientCompany: _clientCompany,
      clientAddress: _clientCityStateZip,
      clientEmail: _clientEmail,
      invoiceNumber: _invoiceNumber,
      issueDate: today,
      dueDate: today,
      currencySymbol: _currency,
      taxPercentage: _taxPercentage,
      isEstimate: _isEstimate,
      items: List.of(_items),
      notes: upi.isNotEmpty ? 'UPI ID: $upi' : '',
      upiUri: UpiQrHelper.buildPaymentUri(
        upiId: upi,
        payeeName: bizName,
        amountPaise: totalPaise,
        invoiceNumber: _invoiceNumber,
      ),
      logoBytes: await _readFileBytes(_businessProfile['logoPath']),
      signatureBytes: await _readFileBytes(_businessProfile['signaturePath']),
      stampBytes: await _readFileBytes(_businessProfile['stampPath']),
    );

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InvoicePreviewScreen(
          payload: payload,
          initialTemplate: InvoiceTemplateType.classicGst,
        ),
      ),
    );
  }

  void _handleSubmittedText(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return;
    _inputController.clear();

    switch (_step) {
      case _BotStep.chooseClient:
        _selectClient(name: text);
        break;
      case _BotStep.chooseItem:
        _startCustomItem(text);
        break;
      case _BotStep.chooseQty:
        final qty = double.tryParse(text);
        if (qty != null && qty > 0) _selectQty(qty);
        break;
      case _BotStep.enterPrice:
        final price = double.tryParse(text);
        if (price != null && price >= 0) _enterPrice(price);
        break;
      case _BotStep.chooseDocType:
      case _BotStep.chooseGst:
      case _BotStep.ready:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final showTextInput = _step == _BotStep.chooseClient ||
        _step == _BotStep.chooseItem ||
        _step == _BotStep.chooseQty ||
        _step == _BotStep.enterPrice;

    final hintText = switch (_step) {
      _BotStep.chooseClient => 'Type customer name...',
      _BotStep.chooseItem => 'Type item name...',
      _BotStep.chooseQty => 'Type quantity (e.g. 2)...',
      _BotStep.enterPrice => 'Type price in $_currency (e.g. 500)...',
      _ => '',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Bill Bot',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            Text(
              'Offline guided billing',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Restart',
            onPressed: () => setState(_initConversation),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                return Align(
                  alignment:
                      m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    decoration: BoxDecoration(
                      color: m.isUser
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(14),
                      border: m.isUser
                          ? null
                          : Border.all(color: colorScheme.outline),
                    ),
                    child: Text(
                      m.text,
                      style: TextStyle(
                        color: m.isUser
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                        fontSize: 14,
                        height: 1.38,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Quick-Reply Action Chips
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              border: Border(top: BorderSide(color: colorScheme.outline)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildQuickReplies(colorScheme),
                  if (showTextInput) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inputController,
                            keyboardType: (_step == _BotStep.chooseQty ||
                                    _step == _BotStep.enterPrice)
                                ? const TextInputType.numberWithOptions(
                                    decimal: true,
                                  )
                                : TextInputType.text,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _handleSubmittedText,
                            decoration: InputDecoration(
                              hintText: hintText,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: () =>
                              _handleSubmittedText(_inputController.text),
                          icon: const Icon(Icons.send_rounded, size: 19),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickReplies(ColorScheme colorScheme) {
    switch (_step) {
      case _BotStep.chooseDocType:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _chip('Tax Invoice', () => _selectDocType(false), primary: true),
            _chip('Estimate / Quote', () => _selectDocType(true)),
          ],
        );

      case _BotStep.chooseClient:
        final clients = _getSavedClients();
        if (clients.isEmpty) {
          return Text(
            'Type your customer\'s name below to continue.',
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          );
        }
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: clients
              .map(
                (c) => _chip(
                  c.clientCompany,
                  () => _selectClient(
                    name: c.clientCompany,
                    email: c.clientEmail,
                    city: c.clientCityStateZip,
                    country: c.clientCountry,
                  ),
                ),
              )
              .toList(),
        );

      case _BotStep.chooseItem:
        final catalog = AppSettingsController.getCatalogItems().take(5).toList();
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (_items.isNotEmpty)
              _chip(
                'Done (${_items.length} items) ✓',
                _finishItems,
                primary: true,
              ),
            ...catalog.map((item) {
              final name = item['name'].toString();
              final price = (item['price'] as num?)?.toDouble() ?? 0.0;
              return _chip(
                '$name ($_currency${price.toStringAsFixed(0)})',
                () => _selectCatalogItem(name, price),
              );
            }),
          ],
        );

      case _BotStep.chooseQty:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [1.0, 2.0, 3.0, 5.0, 10.0]
              .map((q) => _chip('${q.toInt()}', () => _selectQty(q)))
              .toList(),
        );

      case _BotStep.enterPrice:
        return Text(
          'Enter the price per unit below and tap Send.',
          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
        );

      case _BotStep.chooseGst:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _chip('No GST (0%)', () => _selectGst(0)),
            _chip('5% GST', () => _selectGst(5)),
            _chip('12% GST', () => _selectGst(12)),
            _chip('18% GST', () => _selectGst(18), primary: true),
          ],
        );

      case _BotStep.ready:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _savedToHistory ? null : _saveToHistory,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                ),
                icon: Icon(
                  _savedToHistory
                      ? Icons.check_circle_outline
                      : Icons.save_outlined,
                  size: 18,
                ),
                label: Text(_savedToHistory ? 'Saved' : 'Save'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _openPreview,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('Preview & Share PDF'),
              ),
            ),
          ],
        );
    }
  }

  Widget _chip(String label, VoidCallback onTap, {bool primary = false}) {
    final colorScheme = Theme.of(context).colorScheme;
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: primary ? colorScheme.onPrimary : colorScheme.onSurface,
        ),
      ),
      backgroundColor:
          primary ? colorScheme.primary : colorScheme.surfaceContainerLow,
      side: BorderSide(
        color: primary ? colorScheme.primary : colorScheme.outline,
      ),
      onPressed: onTap,
    );
  }
}
