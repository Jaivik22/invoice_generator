import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:image_picker/image_picker.dart';
import 'package:animate_do/animate_do.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image/image.dart' as img;
import 'package:share_plus/share_plus.dart';
import 'dart:typed_data' show Uint8List;

import '../core/calculation/invoice_calculator.dart';
import '../core/debug/debug_seed_helper.dart';
import '../core/india/gst_state_codes.dart';
import '../core/india/upi_qr_helper.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../features/invoice/data/invoice_pdf_builder.dart';
import '../features/invoice/domain/invoice_template.dart';
import '../features/invoice/presentation/invoice_preview_screen.dart';
import '../features/invoice/presentation/widgets/signature_pad_dialog.dart';
import '../features/invoice/presentation/widgets/sticky_total_bar.dart';
import '../features/invoice/presentation/widgets/template_picker_sheet.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../model/invoice_info.dart';
import '../services/Admob_service.dart';
import 'home_page.dart';

void main() {
  runApp(const InvoiceGeneratorApp());
}

/// define the observer
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

class InvoiceGeneratorApp extends StatelessWidget {
  const InvoiceGeneratorApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppSettingsController.themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          navigatorObservers: [routeObserver],
          home: AppSettingsController.isOnboardingDone
              ? const HomePage()
              : const OnboardingScreen(),
        );
      },
    );
  }
}

class InvoiceHomePage extends StatefulWidget {
  final String? invoiceKey; // Add invoiceKey parameter
  final bool showInterstitialOnLoad;

  const InvoiceHomePage({
    super.key,
    this.invoiceKey,
    this.showInterstitialOnLoad = false,
  });

  @override
  _InvoiceHomePageState createState() => _InvoiceHomePageState();
}

class _InvoiceHomePageState extends State<InvoiceHomePage>
    with WidgetsBindingObserver {
  final AdController adController = Get.put(AdController());
  bool _adFinished = true;

  final _formKey = GlobalKey<FormState>();
  String _selectedColor = 'Blue';
  String _selectedLayout = 'Professional';
  File? _logoFile;
  File? _signatureFile;
  File? _stampFile;
  final ImagePicker _picker = ImagePicker();

  final Map<String, Color> _colorOptions = {
    'Blue': Colors.blue,
    'Green': Colors.green,
    'Purple': Colors.purple,
    'Red': Colors.red,
  };
  final List<String> _layoutOptions = [
    'Professional',
    'Modern',
    'Minimal',
    'Elegant',
    'Compact',
  ];

  String _businessName = '';
  String _businessAddress = '';

  String _clientEmail = '';
  List<Map<String, dynamic>> _items = [
    {'description': '', 'quantity': 1.0, 'price': 0.0},
  ];

  String _selectedCurrency = '₹'; // India-first default (INR)
  InvoiceTemplateType _selectedTemplate = InvoiceTemplateType.classicGst;
  final Map<String, String> _currencyOptions = {
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
    'INR': '₹',
    'JPY': '¥',
  };

  // New state variables
  String _yourName = '';
  String _companyCityStateZip = '';
  String _companyCountry = '';
  String _taxId = '';

  String _clientCompany = '';

  // String _clientAddress = '';
  String _clientCityStateZip = '';
  String _clientCountry = '';
  String _invoiceNumber = '';
  String _invoiceDate =
      DateTime.now().toString().split(' ')[0]; // Default to today (2025-07-03)
  String _dueDate = DateTime.now().toString().split(' ')[0]; // Default to today
  double _taxPercentage = 0.0; // Add this line
  final _taxController = TextEditingController(); // Add this line
  String keyName = '';

  // Existing controllers...
  final TextEditingController _businessNameController = TextEditingController();
  final TextEditingController _businessAddressController =
      TextEditingController();

  // final TextEditingController _clientNameController = TextEditingController();
  final TextEditingController _clientEmailController = TextEditingController();

  // New controllers
  final TextEditingController _yourNameController = TextEditingController();
  final TextEditingController _companyCityStateZipController =
      TextEditingController();
  final TextEditingController _companyCountryController =
      TextEditingController();
  final TextEditingController _taxIdController = TextEditingController();

  final TextEditingController _clientCompanyController =
      TextEditingController();
  final TextEditingController _clientPhoneController = TextEditingController();
  final TextEditingController _clientGstinController =
      TextEditingController();
  final TextEditingController _clientCityStateZipController =
      TextEditingController();
  final TextEditingController _clientCountryController =
      TextEditingController();
  final TextEditingController _invoiceNumberController =
      TextEditingController();
  final TextEditingController _invoiceDateController = TextEditingController();
  final TextEditingController _dueDateController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _businessEmailController =
      TextEditingController();
  final TextEditingController _businessPhoneController =
      TextEditingController();
  final TextEditingController _upiIdController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  double _discountPercentage = 0.0;
  bool _isEstimate = false;
  List<Map<String, TextEditingController>> _itemControllers = [];

  @override
  void initState() {
    super.initState();
    // Initialize item controllers for the default item

    // Ads disabled for now
    _adFinished = true;
    _itemControllers.add({
      'description': TextEditingController(),
      'quantity': TextEditingController(text: '1'),
      'price': TextEditingController(),
    });
    // Initialize date controllers with default values
    _invoiceDateController.text = _invoiceDate;
    _dueDateController.text = _dueDate;

    if (widget.invoiceKey != null && widget.invoiceKey!.isNotEmpty) {
      _clientPhoneController.text =
          AppSettingsController.getClientPhone(widget.invoiceKey!);
      _loadSavedInfo();
    } else {
      _applyDefaultBusinessAndNextNumber();
    }
  }

  void _applyDefaultBusinessAndNextNumber() {
    final profile = AppSettingsController.getDefaultBusinessProfile();
    if (profile.isNotEmpty) {
      _businessName = profile['businessName'] ?? '';
      _yourName = profile['yourName'] ?? '';
      _businessAddress = profile['businessAddress'] ?? '';
      _companyCityStateZip = profile['companyCityStateZip'] ?? '';
      _companyCountry = profile['companyCountry'] ?? '';
      _taxId = profile['taxId'] ?? '';

      _businessNameController.text = _businessName;
      _yourNameController.text = _yourName;
      _businessAddressController.text = _businessAddress;
      _companyCityStateZipController.text = _companyCityStateZip;
      _companyCountryController.text = _companyCountry;
      _taxIdController.text = _taxId;
      _businessPhoneController.text = profile['businessPhone'] ?? '';
      _businessEmailController.text = profile['businessEmail'] ?? '';
      _upiIdController.text = profile['upiId'] ?? '';

      final savedCurrency = profile['currency'];
      if (savedCurrency != null && _currencyOptions.values.contains(savedCurrency)) {
        _selectedCurrency = savedCurrency;
      }

      final logoPath = profile['logoPath'] ?? '';
      if (logoPath.isNotEmpty && File(logoPath).existsSync()) {
        _logoFile = File(logoPath);
      }
      final sigPath = profile['signaturePath'] ?? '';
      if (sigPath.isNotEmpty && File(sigPath).existsSync()) {
        _signatureFile = File(sigPath);
      }
      final stampPath = profile['stampPath'] ?? '';
      if (stampPath.isNotEmpty && File(stampPath).existsSync()) {
        _stampFile = File(stampPath);
      }
    }

    // Auto-increment invoice number based on saved count
    if (Hive.isBoxOpen('invoiceBox')) {
      final count = Hive.box<InvoiceInfo>('invoiceBox').length + 1;
      _invoiceNumber = 'INV-${count.toString().padLeft(3, '0')}';
      _invoiceNumberController.text = _invoiceNumber;
    }
  }

  void _applyDebugScenario(DebugInvoiceScenario s) {
    for (final cMap in _itemControllers) {
      cMap['description']?.dispose();
      cMap['quantity']?.dispose();
      cMap['price']?.dispose();
    }

    setState(() {
      _businessName = s.businessName;
      _yourName = s.yourName;
      _businessAddress = s.businessAddress;
      _companyCityStateZip = s.companyCityStateZip;
      _companyCountry = s.companyCountry;
      _taxId = s.taxId;

      _businessNameController.text = s.businessName;
      _yourNameController.text = s.yourName;
      _businessAddressController.text = s.businessAddress;
      _companyCityStateZipController.text = s.companyCityStateZip;
      _companyCountryController.text = s.companyCountry;
      _taxIdController.text = s.taxId;
      _businessPhoneController.text = s.businessPhone;
      _businessEmailController.text = s.businessEmail;
      _upiIdController.text = s.upiId;

      _clientCompany = s.clientCompany;
      _clientEmail = s.clientEmail;
      _clientCityStateZip = s.clientCityStateZip;
      _clientCountry = s.clientCountry;

      _clientCompanyController.text = s.clientCompany;
      _clientEmailController.text = s.clientEmail;
      _clientCityStateZipController.text = s.clientCityStateZip;
      _clientCountryController.text = s.clientCountry;

      _invoiceNumber = s.invoiceNumber;
      _invoiceNumberController.text = s.invoiceNumber;
      _selectedCurrency = s.currency;
      _taxPercentage = s.taxPercentage;
      _taxController.text = s.taxPercentage.toString();
      _discountPercentage = s.discountPercentage;
      _discountController.text =
          s.discountPercentage > 0 ? s.discountPercentage.toString() : '';
      _notesController.text = s.notes;

      _items = s.items
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      _itemControllers = _items
          .map(
            (item) => {
              'description': TextEditingController(
                text: item['description'].toString(),
              ),
              'quantity': TextEditingController(
                text: item['quantity'].toString(),
              ),
              'price': TextEditingController(
                text: item['price'].toString(),
              ),
            },
          )
          .toList();
    });

    (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
      SnackBar(content: Text('Loaded scenario: ${s.label}')),
    );
  }

  Future<void> _saveDefaultBusiness() async {
    await AppSettingsController.saveDefaultBusinessProfile({
      'businessName': _businessNameController.text.trim(),
      'yourName': _yourNameController.text.trim(),
      'businessAddress': _businessAddressController.text.trim(),
      'companyCityStateZip': _companyCityStateZipController.text.trim(),
      'companyCountry': _companyCountryController.text.trim(),
      'taxId': _taxIdController.text.trim(),
      'businessPhone': _businessPhoneController.text.trim(),
      'businessEmail': _businessEmailController.text.trim(),
      'upiId': _upiIdController.text.trim(),
      'currency': _selectedCurrency,
      'logoPath': _logoFile?.path ?? '',
      'signaturePath': _signatureFile?.path ?? '',
      'stampPath': _stampFile?.path ?? '',
    });
    if (!mounted) return;
    (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
      const SnackBar(
        content: Text('Business profile saved for future invoices'),
      ),
    );
  }

  Future<void> _pickSavedClient() async {
    if (!Hive.isBoxOpen('invoiceBox')) return;
    final box = Hive.box<InvoiceInfo>('invoiceBox');
    final seen = <String>{};
    final clients = <InvoiceInfo>[];
    for (final item in box.values) {
      final name = item.clientCompany.trim();
      if (name.isNotEmpty && seen.add(name.toLowerCase())) {
        clients.add(item);
      }
    }

    if (clients.isEmpty) {
      if (!mounted) return;
      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
        const SnackBar(content: Text('No saved clients yet — save an invoice first')),
      );
      return;
    }

    final picked = await showModalBottomSheet<InvoiceInfo>(
      context: context,
      useSafeArea: true,
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Select Saved Client',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: clients.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final c = clients[index];
                  return ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(c.clientCompany),
                    subtitle: Text(
                      [
                        if (c.clientEmail.isNotEmpty) c.clientEmail,
                        if (c.clientCityStateZip.isNotEmpty) c.clientCityStateZip,
                      ].join(' • '),
                    ),
                    onTap: () => Navigator.of(context).pop(c),
                  );
                },
              ),
            ),
          ],
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _clientCompany = picked.clientCompany;
        _clientEmail = picked.clientEmail;
        _clientCityStateZip = picked.clientCityStateZip;
        _clientCountry = picked.clientCountry;

        _clientCompanyController.text = _clientCompany;
        _clientEmailController.text = _clientEmail;
        _clientCityStateZipController.text = _clientCityStateZip;
        _clientCountryController.text = _clientCountry;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Ads disabled for now
      // adController.checkAndLoadAdsIfNeeded();
    }
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _businessAddressController.dispose();
    // _clientNameController.dispose();
    _clientEmailController.dispose();
    _yourNameController.dispose();
    _companyCityStateZipController.dispose();
    _companyCountryController.dispose();
    _taxIdController.dispose();
    _clientCompanyController.dispose();
    _clientPhoneController.dispose();
    _clientGstinController.dispose();
    _clientCityStateZipController.dispose();
    _clientCountryController.dispose();
    _invoiceNumberController.dispose();
    _invoiceDateController.dispose();
    _dueDateController.dispose();
    _discountController.dispose();
    _businessEmailController.dispose();
    _businessPhoneController.dispose();
    _upiIdController.dispose();
    _notesController.dispose();
    for (var controllerMap in _itemControllers) {
      controllerMap['description']?.dispose();
      controllerMap['quantity']?.dispose();
      controllerMap['price']?.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSavedInfo() async {
    final loaded = loadInvoice();

    if (loaded != null) {
      _businessName = loaded.businessName;
      _businessAddress = loaded.businessAddress;
      _clientEmail = loaded.clientEmail;
      _yourName = loaded.yourName;
      _companyCityStateZip = loaded.clientCityStateZip;
      _companyCountry = loaded.companyCountry;
      _taxId = loaded.taxId;
      _clientCompany = loaded.clientCompany;
      _clientCityStateZip = loaded.clientCityStateZip;
      _clientCountry = loaded.clientCountry;
      _invoiceNumber = loaded.invoiceNumber;
      _invoiceDate = loaded.invoiceDate;
      _dueDate = loaded.dueDate;
      _selectedCurrency = loaded.currency ?? '\$'; // Load currency
      _logoFile =
          loaded.logoPath != null && File(loaded.logoPath!).existsSync()
              ? File(loaded.logoPath!)
              : null;

      _taxPercentage = loaded.taxPercentage ?? 0.0;
      _taxController.text = _taxPercentage.toString();
    }

    setState(() {
      // Update TextEditingControllers
      _businessNameController.text = _businessName;
      _businessAddressController.text = _businessAddress;
      _clientEmailController.text = _clientEmail;
      _yourNameController.text = _yourName;
      _companyCityStateZipController.text = _companyCityStateZip;
      _companyCountryController.text = _companyCountry;
      _taxIdController.text = _taxId;
      _clientCompanyController.text = _clientCompany;
      _clientCityStateZipController.text = _clientCityStateZip;
      _clientCountryController.text = _clientCountry;
      _invoiceNumberController.text = _invoiceNumber;
      _invoiceDateController.text = _invoiceDate;
      _dueDateController.text = _dueDate;
    });
  }

  Future<void> _saveInfo(String keyName) async {
    await AppSettingsController.setClientPhone(
      keyName,
      _clientPhoneController.text,
    );
    final invoice = InvoiceInfo(
      businessName: _businessName,
      businessAddress: _businessAddress,
      clientEmail: _clientEmail,
      yourName: _yourName,
      companyCityStateZip: _companyCityStateZip,
      companyCountry: _companyCountry,
      clientCompany: _clientCompany,
      clientCityStateZip: _clientCityStateZip,
      clientCountry: _clientCountry,
      invoiceNumber: _invoiceNumber,
      invoiceDate: _invoiceDate,
      dueDate: _dueDate,
      currency: _selectedCurrency,
      taxPercentage: _taxPercentage,
      logoPath: _logoFile != null ? _logoFile!.path : "",
      taxId: _taxId,
    );

    final result = await saveInvoice(invoice, keyName);

    if (result) {
      // print("Invoice saved successfully.");
      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(SnackBar(content: Text('Invoice saved successfully.')));
    } else {
      // print("An invoice with this key already exists!");
      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(SnackBar(content: Text('Please use diff key to save.')));
    }
  }

  Future<void> _pickLogo() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _logoFile = File(pickedFile.path);
      });
    }
  }

  Future<bool> saveInvoice(InvoiceInfo info, String keyName) async {
    final box = Hive.box<InvoiceInfo>('invoiceBox');

    if (box.containsKey(keyName)) {
      if (widget.invoiceKey != null && widget.invoiceKey!.isNotEmpty) {
      _clientPhoneController.text =
          AppSettingsController.getClientPhone(widget.invoiceKey!);
        await box.put(keyName, info);
        return true;
      } else {
        return false;
      }
    }

    await box.put(keyName, info);
    return true;
  }

  InvoiceInfo? loadInvoice() {
    final box = Hive.box<InvoiceInfo>('invoiceBox');
    return box.get(widget.invoiceKey);
  }

  Future<void> _generatePDF() async {
    final pdf = pw.Document();
    final themeColor = _colorOptions[_selectedColor]!;
    pw.MemoryImage? logoImage;
    if (_logoFile != null && _logoFile!.existsSync()) {
      logoImage = pw.MemoryImage(_logoFile!.readAsBytesSync());
    }

    // Load Roboto font
    final fontData = await DefaultAssetBundle.of(
      context,
    ).load('assets/fonts/Roboto-Regular.ttf');
    final robotoFont = pw.Font.ttf(fontData);

    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) {
          switch (_selectedLayout) {
            case 'Modern':
              return _buildModernLayout(themeColor, logoImage, robotoFont);
            case 'Minimal':
              return _buildMinimalLayout(themeColor, logoImage, robotoFont);
            case 'Elegant':
              return _buildElegantLayout(themeColor, logoImage, robotoFont);
            case 'Compact':
              return _buildCompactLayout(themeColor, logoImage, robotoFont);
            default:
              return _buildProfessionalLayout(
                themeColor,
                logoImage,
                robotoFont,
              );
          }
        },
      ),
    );

    final output = await getTemporaryDirectory();
    final file = File(
      '${output.path}/invoice_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(await pdf.save());
    await OpenFile.open(file.path);
  }

  Future<void> _generateAndSharePdf() async {
    final pdf = pw.Document();
    final themeColor = _colorOptions[_selectedColor]!;
    pw.MemoryImage? logoImage;
    if (_logoFile != null && _logoFile!.existsSync()) {
      logoImage = pw.MemoryImage(_logoFile!.readAsBytesSync());
    }

    // Load Roboto font
    final fontData = await DefaultAssetBundle.of(
      context,
    ).load('assets/fonts/Roboto-Regular.ttf');
    final robotoFont = pw.Font.ttf(fontData);

    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) {
          switch (_selectedLayout) {
            case 'Modern':
              return _buildModernLayout(themeColor, logoImage, robotoFont);
            case 'Minimal':
              return _buildMinimalLayout(themeColor, logoImage, robotoFont);
            case 'Elegant':
              return _buildElegantLayout(themeColor, logoImage, robotoFont);
            case 'Compact':
              return _buildCompactLayout(themeColor, logoImage, robotoFont);
            default:
              return _buildProfessionalLayout(
                themeColor,
                logoImage,
                robotoFont,
              );
          }
        },
      ),
    );

    final output = await getTemporaryDirectory();
    final file = File(
      '${output.path}/invoice_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(await pdf.save());
    // Share the PDF
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      text: 'Invoice #$_invoiceNumber',
      subject: 'Invoice from $_businessName',
    );
  }

  List<pw.Widget> _buildProfessionalLayout(
    Color themeColor,
    pw.MemoryImage? logoImage,
    pw.Font robotoFont,
  ) {
    return [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          logoImage != null
              ? pw.Image(logoImage, width: 100, height: 100)
              : pw.SizedBox(width: 100, height: 100),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Container(
                color: PdfColor.fromInt(themeColor.value),
                padding: const pw.EdgeInsets.all(16),
                child: pw.Text(
                  'INVOICE',
                  style: pw.TextStyle(
                    fontSize: 24,
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    font: robotoFont,
                  ),
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'Invoice #$_invoiceNumber',
                style: pw.TextStyle(fontSize: 14, font: robotoFont),
              ),
              pw.Text(
                'GST/Tax Number: $_taxId',
                style: pw.TextStyle(fontSize: 14, font: robotoFont),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 20),
      pw.Text(
        'From:',
        style: pw.TextStyle(
          fontSize: 16,
          fontWeight: pw.FontWeight.bold,
          font: robotoFont,
        ),
      ),
      pw.Text(_businessName, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_yourName, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_businessAddress, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_companyCityStateZip, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_companyCountry, style: pw.TextStyle(font: robotoFont)),
      pw.SizedBox(height: 20),
      pw.Text(
        'Bill to:',
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: robotoFont),
      ),
      pw.Text(_clientCompany, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientCityStateZip, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientCountry, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientEmail, style: pw.TextStyle(font: robotoFont)),
      pw.SizedBox(height: 20),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Invoice Date: $_invoiceDate',
            style: pw.TextStyle(font: robotoFont),
          ),
          pw.Text('Due Date: $_dueDate', style: pw.TextStyle(font: robotoFont)),
        ],
      ),
      pw.SizedBox(height: 20),
      pw.Table.fromTextArray(
        headers: ['Description', 'Quantity', 'Price', 'Total'],
        headerStyle: pw.TextStyle(
          font: robotoFont,
          fontWeight: pw.FontWeight.bold,
        ),
        cellStyle: pw.TextStyle(font: robotoFont),
        data:
            _items
                .map(
                  (item) => [
                    item['description'],
                    item['quantity'].toString(),
                    '$_selectedCurrency${item['price'].toStringAsFixed(2)}',
                    '$_selectedCurrency${(item['quantity'] * item['price']).toStringAsFixed(2)}',
                  ],
                )
                .toList(),
      ),
      pw.SizedBox(height: 20),
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Subtotal: $_selectedCurrency${_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']).toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 14, font: robotoFont),
          ),
          pw.Text(
            'Tax (${_taxPercentage.toStringAsFixed(1)}%): $_selectedCurrency${(_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']) * (_taxPercentage / 100)).toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 14, font: robotoFont),
          ),
          pw.Text(
            'Total: $_selectedCurrency${calculateTotal().toStringAsFixed(2)}',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              font: robotoFont,
            ),
          ),
        ],
      ),
    ];
  }

  //
  List<pw.Widget> _buildModernLayout(
    Color themeColor,
    pw.MemoryImage? logoImage,
    pw.Font robotoFont,
  ) {
    return [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          logoImage != null
              ? pw.Image(logoImage, width: 80, height: 80)
              : pw.SizedBox(width: 80, height: 80),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'INVOICE',
                style: pw.TextStyle(
                  fontSize: 28,
                  color: PdfColor.fromInt(themeColor.value),
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'Invoice #$_invoiceNumber',
                style: pw.TextStyle(fontSize: 14, font: robotoFont),
              ),
              pw.Text(
                'GST/Tax Number: $_taxId',
                style: pw.TextStyle(fontSize: 14, font: robotoFont),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 20),
      pw.Divider(color: PdfColor.fromInt(themeColor.value)),
      pw.SizedBox(height: 20),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'From:',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
              pw.Text(_businessName, style: pw.TextStyle(font: robotoFont)),
              pw.Text(_yourName, style: pw.TextStyle(font: robotoFont)),
              pw.Text(_businessAddress, style: pw.TextStyle(font: robotoFont)),
              pw.Text(
                _companyCityStateZip,
                style: pw.TextStyle(font: robotoFont),
              ),
              pw.Text(_companyCountry, style: pw.TextStyle(font: robotoFont)),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Bill to:',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
              pw.Text(_clientCompany, style: pw.TextStyle(font: robotoFont)),
              pw.Text(
                _clientCityStateZip,
                style: pw.TextStyle(font: robotoFont),
              ),
              pw.Text(_clientCountry, style: pw.TextStyle(font: robotoFont)),
              pw.Text(_clientEmail, style: pw.TextStyle(font: robotoFont)),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 20),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Invoice Date: $_invoiceDate',
            style: pw.TextStyle(font: robotoFont),
          ),
          pw.Text('Due Date: $_dueDate', style: pw.TextStyle(font: robotoFont)),
        ],
      ),
      pw.SizedBox(height: 20),
      pw.Table.fromTextArray(
        headers: ['Item', 'Qty', 'Price', 'Total'],
        headerStyle: pw.TextStyle(
          font: robotoFont,
          fontWeight: pw.FontWeight.bold,
        ),
        cellStyle: pw.TextStyle(font: robotoFont),
        data:
            _items
                .map(
                  (item) => [
                    item['description'],
                    item['quantity'].toString(),
                    '$_selectedCurrency${item['price'].toStringAsFixed(2)}',
                    '$_selectedCurrency${(item['quantity'] * item['price']).toStringAsFixed(2)}',
                  ],
                )
                .toList(),
      ),
      pw.SizedBox(height: 20),
      pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Subtotal: $_selectedCurrency${_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']).toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 14, font: robotoFont),
            ),
            pw.Text(
              'Tax (${_taxPercentage.toStringAsFixed(1)}%): $_selectedCurrency${(_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']) * (_taxPercentage / 100)).toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 14, font: robotoFont),
            ),
            pw.Text(
              'Total: $_selectedCurrency${calculateTotal().toStringAsFixed(2)}',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                font: robotoFont,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<pw.Widget> _buildMinimalLayout(
    Color themeColor,
    pw.MemoryImage? logoImage,
    pw.Font robotoFont,
  ) {
    return [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          logoImage != null
              ? pw.Image(logoImage, width: 60, height: 60)
              : pw.SizedBox(width: 60, height: 60),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'INVOICE',
                style: pw.TextStyle(
                  fontSize: 20,
                  color: PdfColor.fromInt(themeColor.value),
                  font: robotoFont,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'Invoice #$_invoiceNumber',
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
              pw.Text(
                'GST/Tax Number: $_taxId',
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 20),
      pw.Text(
        'From:',
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: robotoFont),
      ),
      pw.Text(_businessName, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_yourName, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_businessAddress, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_companyCityStateZip, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_companyCountry, style: pw.TextStyle(font: robotoFont)),
      pw.SizedBox(height: 10),
      pw.Text(
        'Bill to:',
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: robotoFont),
      ),
      pw.Text(_clientCompany, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientCityStateZip, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientCountry, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientEmail, style: pw.TextStyle(font: robotoFont)),
      pw.SizedBox(height: 20),
      pw.Text(
        'Invoice Date: $_invoiceDate',
        style: pw.TextStyle(font: robotoFont),
      ),
      pw.Text('Due Date: $_dueDate', style: pw.TextStyle(font: robotoFont)),
      pw.SizedBox(height: 20),
      pw.Table.fromTextArray(
        headers: ['Description', 'Total'],
        headerStyle: pw.TextStyle(
          font: robotoFont,
          fontWeight: pw.FontWeight.bold,
        ),
        cellStyle: pw.TextStyle(font: robotoFont),
        data:
            _items
                .map(
                  (item) => [
                    item['description'],
                    '$_selectedCurrency${(item['quantity'] * item['price']).toStringAsFixed(2)}',
                  ],
                )
                .toList(),
      ),
      pw.SizedBox(height: 20),
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Subtotal: $_selectedCurrency${_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']).toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 12, font: robotoFont),
          ),
          pw.Text(
            'Tax (${_taxPercentage.toStringAsFixed(1)}%): $_selectedCurrency${(_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']) * (_taxPercentage / 100)).toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 12, font: robotoFont),
          ),
          pw.Text(
            'Total: $_selectedCurrency${calculateTotal().toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 14, font: robotoFont),
          ),
        ],
      ),
    ];
  }

  List<pw.Widget> _buildElegantLayout(
    Color themeColor,
    pw.MemoryImage? logoImage,
    pw.Font robotoFont,
  ) {
    return [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          logoImage != null
              ? pw.Image(logoImage, width: 120, height: 120)
              : pw.SizedBox(width: 120, height: 120),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'INVOICE',
                style: pw.TextStyle(
                  fontSize: 30,
                  color: PdfColor.fromInt(themeColor.value),
                  fontWeight: pw.FontWeight.bold,
                  fontStyle: pw.FontStyle.italic,
                  font: robotoFont,
                ),
              ),
              pw.Text(
                'Invoice #$_invoiceNumber',
                style: pw.TextStyle(fontSize: 14, font: robotoFont),
              ),
              pw.Text(
                'Invoice Date: $_invoiceDate',
                style: pw.TextStyle(font: robotoFont),
              ),
              pw.Text(
                'Due Date: $_dueDate',
                style: pw.TextStyle(font: robotoFont),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 20),
      pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(
              color: PdfColor.fromInt(themeColor.value),
              width: 2,
            ),
          ),
        ),
        child: pw.Text(
          _businessName,
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            font: robotoFont,
          ),
        ),
      ),
      pw.Container(
        padding: const pw.EdgeInsets.all(8),
        child: pw.Text(
          'GST/Tax Number: $_taxId',
          style: pw.TextStyle(fontSize: 14, font: robotoFont),
        ),
      ),
      pw.Text(_yourName, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_businessAddress, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_companyCityStateZip, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_companyCountry, style: pw.TextStyle(font: robotoFont)),
      pw.SizedBox(height: 20),
      pw.Text(
        'Bill to:',
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: robotoFont),
      ),
      pw.Text(_clientCompany, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientCityStateZip, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientCountry, style: pw.TextStyle(font: robotoFont)),
      pw.Text(_clientEmail, style: pw.TextStyle(font: robotoFont)),
      pw.SizedBox(height: 20),
      pw.Table.fromTextArray(
        headers: ['Description', 'Qty', 'Price', 'Total'],
        headerStyle: pw.TextStyle(
          fontWeight: pw.FontWeight.bold,
          color: PdfColor.fromInt(themeColor.value),
          font: robotoFont,
        ),
        cellStyle: pw.TextStyle(fontSize: 12, font: robotoFont),
        data:
            _items
                .map(
                  (item) => [
                    item['description'],
                    item['quantity'].toString(),
                    '$_selectedCurrency${item['price'].toStringAsFixed(2)}',
                    '$_selectedCurrency${(item['quantity'] * item['price']).toStringAsFixed(2)}',
                  ],
                )
                .toList(),
      ),
      pw.SizedBox(height: 20),
      pw.Container(
        alignment: pw.Alignment.centerRight,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Subtotal: $_selectedCurrency${_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']).toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 14, font: robotoFont),
            ),
            pw.Text(
              'Tax (${_taxPercentage.toStringAsFixed(1)}%): $_selectedCurrency${(_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']) * (_taxPercentage / 100)).toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 14, font: robotoFont),
            ),
            pw.Text(
              'Total: $_selectedCurrency${calculateTotal().toStringAsFixed(2)}',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                font: robotoFont,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<pw.Widget> _buildCompactLayout(
    Color themeColor,
    pw.MemoryImage? logoImage,
    pw.Font robotoFont,
  ) {
    return [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          logoImage != null
              ? pw.Image(logoImage, width: 60, height: 60)
              : pw.SizedBox(width: 60, height: 60),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'INVOICE',
                style: pw.TextStyle(
                  fontSize: 20,
                  color: PdfColor.fromInt(themeColor.value),
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'Invoice #$_invoiceNumber',
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
              pw.Text(
                'GST/Tax Number: $_taxId',
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 10),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'From:',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
              pw.Text(
                _businessName,
                style: pw.TextStyle(fontSize: 14, font: robotoFont),
              ),
              pw.Text(
                _yourName,
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
              pw.Text(
                _businessAddress,
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
              pw.Text(
                _companyCityStateZip,
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
              pw.Text(
                _companyCountry,
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Bill to:',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
              pw.Text(
                _clientCompany,
                style: pw.TextStyle(fontSize: 14, font: robotoFont),
              ),
              pw.Text(
                _clientCityStateZip,
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
              pw.Text(
                _clientCountry,
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
              pw.Text(
                _clientEmail,
                style: pw.TextStyle(fontSize: 12, font: robotoFont),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 10),
      pw.Text(
        'Invoice Date: $_invoiceDate',
        style: pw.TextStyle(fontSize: 12, font: robotoFont),
      ),
      pw.Text(
        'Due Date: $_dueDate',
        style: pw.TextStyle(fontSize: 12, font: robotoFont),
      ),
      pw.SizedBox(height: 10),
      pw.Table.fromTextArray(
        headers: ['Item', 'Total'],
        headerStyle: pw.TextStyle(
          fontWeight: pw.FontWeight.bold,
          color: PdfColor.fromInt(themeColor.value),
          font: robotoFont,
        ),
        cellStyle: pw.TextStyle(fontSize: 10, font: robotoFont),
        data:
            _items
                .map(
                  (item) => [
                    item['description'],
                    '$_selectedCurrency${(item['quantity'] * item['price']).toStringAsFixed(2)}',
                  ],
                )
                .toList(),
      ),
      pw.SizedBox(height: 10),
      pw.Container(
        alignment: pw.Alignment.centerRight,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Subtotal: $_selectedCurrency${_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']).toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 10, font: robotoFont),
            ),
            pw.Text(
              'Tax (${_taxPercentage.toStringAsFixed(1)}%): $_selectedCurrency${(_items.fold<double>(0.0, (sum, item) => sum + item['quantity'] * item['price']) * (_taxPercentage / 100)).toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 10, font: robotoFont),
            ),
            pw.Text(
              'Total: $_selectedCurrency${calculateTotal().toStringAsFixed(2)}',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                font: robotoFont,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _sectionHeader(BuildContext context, IconData icon, String title) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 17, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Future<void> _drawSignature() async {
    final file = await SignaturePadDialog.show(context);
    if (file != null) {
      await AppSettingsController.addSavedSignature(file.path);
      if (mounted) {
        setState(() => _signatureFile = file);
      }
    }
  }

  Future<void> _pickSignatureImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      await AppSettingsController.addSavedSignature(picked.path);
      if (mounted) {
        setState(() => _signatureFile = File(picked.path));
      }
    }
  }

  Future<void> _pickStampImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      await AppSettingsController.addSavedStamp(picked.path);
      if (mounted) {
        setState(() => _stampFile = File(picked.path));
      }
    }
  }

  Widget _savedMediaStrip({
    required String label,
    required List<String> paths,
    required String? selectedPath,
    required ValueChanged<File> onSelect,
    required Future<void> Function(String) onRemove,
  }) {
    final existing = paths.where((p) => File(p).existsSync()).toList();
    if (existing.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: existing.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final path = existing[index];
              final isSelected = path == selectedPath;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  InkWell(
                    onTap: () => onSelect(File(path)),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 72,
                      height: 50,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.outline,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Image.file(
                        File(path),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  Positioned(
                    top: -4,
                    right: -4,
                    child: GestureDetector(
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(
                              label.toLowerCase().contains('stamp')
                                  ? 'Delete Saved Stamp?'
                                  : 'Delete Saved Signature?',
                            ),
                            content: const Text(
                              'This will remove it from your saved collection.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(ctx).pop(true),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await onRemove(path);
                          if (mounted) {
                            setState(() {
                              if (_signatureFile?.path == path) {
                                _signatureFile = null;
                              }
                              if (_stampFile?.path == path) {
                                _stampFile = null;
                              }
                            });
                          }
                        }
                      },
                      child: CircleAvatar(
                        radius: 9,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.close,
                          size: 11,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _openItemCatalog() async {
    final catalog = AppSettingsController.getCatalogItems();
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final currentList = AppSettingsController.getCatalogItems();
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Saved Item Catalog',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          var savedCount = 0;
                          for (final item in _items) {
                            final name = (item['description'] ?? '').toString().trim();
                            final price = (item['price'] as num?)?.toDouble() ?? 0.0;
                            if (name.isNotEmpty) {
                              await AppSettingsController.saveCatalogItem(name, price);
                              savedCount++;
                            }
                          }
                          setSheetState(() {});
                          if (mounted && savedCount > 0) {
                            (ScaffoldMessenger.of(this.context)..clearSnackBars()).showSnackBar(
                              SnackBar(content: Text('Saved $savedCount item(s) to catalog')),
                            );
                          }
                        },
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: const Text('Save Current'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (currentList.isEmpty && catalog.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No saved items yet. Add an item on the invoice and tap "Save Current".',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: currentList.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final entry = currentList[index];
                        final name = entry['name'].toString();
                        final price = (entry['price'] as num?)?.toDouble() ?? 0.0;
                        return ListTile(
                          leading: const Icon(Icons.add_circle_outline),
                          title: Text(name),
                          subtitle: Text('$_selectedCurrency${price.toStringAsFixed(2)}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 19),
                            onPressed: () async {
                              await AppSettingsController.removeCatalogItem(name);
                              setSheetState(() {});
                            },
                          ),
                          onTap: () {
                            setState(() {
                              // Replace first blank item if empty, else append
                              if (_items.length == 1 &&
                                  (_items[0]['description'] ?? '').toString().trim().isEmpty &&
                                  ((_items[0]['price'] as num?)?.toDouble() ?? 0.0) == 0.0) {
                                _items[0] = {
                                  'description': name,
                                  'quantity': 1.0,
                                  'price': price,
                                };
                                _itemControllers[0]['description']!.text = name;
                                _itemControllers[0]['quantity']!.text = '1';
                                _itemControllers[0]['price']!.text = price.toString();
                              } else {
                                _items.add({
                                  'description': name,
                                  'quantity': 1.0,
                                  'price': price,
                                });
                                _itemControllers.add({
                                  'description': TextEditingController(text: name),
                                  'quantity': TextEditingController(text: '1'),
                                  'price': TextEditingController(text: price.toString()),
                                });
                              }
                            });
                            Navigator.of(sheetCtx).pop();
                          },
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openTemplatePicker() async {
    final picked = await TemplatePickerSheet.show(
      context,
      currentTemplate: _selectedTemplate,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTemplate = picked);
    }
  }

  bool get _isInterState {
    final sellerState = GstStateCodes.stateCodeFromGstin(_taxIdController.text);
    final clientState =
        GstStateCodes.stateCodeFromGstin(_clientGstinController.text);
    if (sellerState != null && clientState != null) {
      return sellerState != clientState;
    }
    return false;
  }

  Future<void> _previewSelectedTemplatePdf() async {
    try {
      final upi = _upiIdController.text.trim();
      final notesText = _notesController.text.trim();
      final combinedNotes = [
        if (upi.isNotEmpty) 'UPI ID: $upi',
        if (notesText.isNotEmpty) notesText,
      ].join('\n');

      final payload = InvoicePdfPayload(
        businessName: _businessNameController.text.trim(),
        businessAddress: _businessAddressController.text.trim(),
        businessEmail: _businessEmailController.text.trim(),
        businessPhone: _businessPhoneController.text.trim(),
        businessGstin: _taxIdController.text.trim(),
        clientName: _yourNameController.text.trim(),
        clientCompany: _clientCompanyController.text.trim(),
        clientAddress: _clientCityStateZipController.text.trim(),
        clientEmail: _clientEmailController.text.trim(),
        clientGstin: _clientGstinController.text.trim().toUpperCase(),
        invoiceNumber: _invoiceNumberController.text.trim().isEmpty
            ? (_isEstimate ? 'EST-001' : 'INV-001')
            : _invoiceNumberController.text.trim(),
        issueDate: _invoiceDateController.text.trim(),
        dueDate: _dueDateController.text.trim(),
        currencySymbol: _selectedCurrency,
        taxPercentage: _taxPercentage,
        discountPercentage: _discountPercentage,
        isInterState: _isInterState,
        isEstimate: _isEstimate,
        items: _items
            .map(
              (item) => InvoicePdfLineItem(
                description: (item['description'] ?? '').toString(),
                quantity: (item['quantity'] as num?)?.toDouble() ?? 0.0,
                price: (item['price'] as num?)?.toDouble() ?? 0.0,
              ),
            )
            .toList(),
        notes: combinedNotes,
        upiUri: UpiQrHelper.buildPaymentUri(
          upiId: upi,
          payeeName: _businessNameController.text.trim(),
          amountPaise: calculateDetailedInvoice().grandTotalPaise,
          invoiceNumber: _invoiceNumberController.text.trim().isEmpty
              ? 'INV-001'
              : _invoiceNumberController.text.trim(),
        ),
        logoBytes: _logoFile != null ? await _logoFile!.readAsBytes() : null,
        signatureBytes: _signatureFile != null && _signatureFile!.existsSync()
            ? await _signatureFile!.readAsBytes()
            : null,
        stampBytes: _stampFile != null && _stampFile!.existsSync()
            ? await _stampFile!.readAsBytes()
            : null,
      );

      if (!mounted) return;
      final updatedTemplate = await Navigator.of(context).push<InvoiceTemplateType>(
        MaterialPageRoute(
          builder: (_) => InvoicePreviewScreen(
            payload: payload,
            initialTemplate: _selectedTemplate,
          ),
        ),
      );
      if (updatedTemplate != null && mounted) {
        setState(() => _selectedTemplate = updatedTemplate);
      }
    } catch (e) {
      if (!mounted) return;
      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
        SnackBar(content: Text('Could not open preview: $e')),
      );
    }
  }

  CalculatedInvoice calculateDetailedInvoice({
    DocumentType documentType = DocumentType.taxInvoice,
    String businessStateCode = '27',
    String placeOfSupplyStateCode = '27',
    bool enableRoundOff = false,
  }) {
    final gstRateBps = (_taxPercentage * 100).round();
    final discountBps = (_discountPercentage * 100).round();
    final inputs = _items.map((item) {
      final qty = (item['quantity'] as num?)?.toDouble() ?? 0.0;
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      return InvoiceLineInput(
        name: (item['description'] ?? '').toString(),
        quantityMillis: (qty * 1000).round(),
        ratePaise: (price * 100).round(),
        discountType: DiscountType.percent,
        discountValue: discountBps,
        gstRateBps: gstRateBps,
      );
    }).toList();

    return InvoiceCalculator.calculate(
      items: inputs,
      documentType: documentType,
      businessStateCode: businessStateCode,
      placeOfSupplyStateCode: placeOfSupplyStateCode,
      enableRoundOff: enableRoundOff,
    );
  }

  double calculateTotal() {
    final calculated = calculateDetailedInvoice();
    return calculated.grandTotalPaise / 100.0;
  }

  void _addItem() {
    setState(() {
      _items.add({'description': '', 'quantity': 1.0, 'price': 0.0});
      _itemControllers.add({
        'description': TextEditingController(),
        'quantity': TextEditingController(text: '1'),
        'price': TextEditingController(),
      });
    });
  }

  Future<String?> showKeyNameDialog(BuildContext context) async {
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Enter name to save'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                autofocus: true,
                decoration: InputDecoration(hintText: 'Enter name to save'),
                onChanged: (value) {
                  keyName = value;
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Note: Your business info, client info, and other details will be saved. '
                    'Items in the bill will not be saved.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // cancel
              },
              child: Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (keyName.trim().isNotEmpty) {
                  _saveInfo(keyName);
                  Navigator.of(context).pop(keyName.trim());
                }
              },
              child: Text('OK'),
            ),
          ],
        );
      },
    );
  }


  Future<Uint8List> compressImage(String path) async {
    final image = img.decodeImage(File(path).readAsBytesSync())!;
    final resized = img.copyResize(image, width: 800);
    return Uint8List.fromList(img.encodeJpg(resized, quality: 70));
  }

  // Add this method:
  Future<void> _generateAndSavePDF() async {
    final pdf = pw.Document();
    final themeColor = _colorOptions[_selectedColor]!;
    pw.MemoryImage? logoImage;

    // if (_logoFile != null && _logoFile!.existsSync()) {
    //   logoImage = pw.MemoryImage(_logoFile!.readAsBytesSync());
    // }

    if (_logoFile != null && _logoFile!.existsSync()) {
      final compressedImage = await compressImage(_logoFile!.path);
      logoImage = pw.MemoryImage(compressedImage);
    }

    // Load Roboto font
    final fontData = await DefaultAssetBundle.of(
      context,
    ).load('assets/fonts/Roboto-Regular.ttf');
    final robotoFont = pw.Font.ttf(fontData);

    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) {
          switch (_selectedLayout) {
            case 'Modern':
              return _buildModernLayout(themeColor, logoImage, robotoFont);
            case 'Minimal':
              return _buildMinimalLayout(themeColor, logoImage, robotoFont);
            case 'Elegant':
              return _buildElegantLayout(themeColor, logoImage, robotoFont);
            case 'Compact':
              return _buildCompactLayout(themeColor, logoImage, robotoFont);
            default:
              return _buildProfessionalLayout(
                themeColor,
                logoImage,
                robotoFont,
              );
          }
        },
      ),
    );

    // Request storage permission (needed for Android 10 and below)
    if (Platform.isAndroid) {
      await Permission.storage.request();
    }

    Directory? downloadsDir;

    if (Platform.isAndroid || Platform.isIOS) {
      downloadsDir =
          await getExternalStorageDirectory(); // falls back to app dir
    } else {
      downloadsDir = await getDownloadsDirectory();
    }

    final fileName = 'invoice_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final filePath = '/storage/emulated/0/Download/$fileName';
    final file = File(filePath);

    await file.writeAsBytes(await pdf.save());

    final snackBar = SnackBar(content: Text('PDF saved to ${file.path}'));

    await (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(snackBar).closed;
    await OpenFile.open(file.path);
  }

  void _removeItem(int index) {
    if (_items.length > 1) {
      // Prevent removing the last item
      setState(() {
        _items.removeAt(index);
        _itemControllers.removeAt(index);
      });
    } else {
      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
        const SnackBar(content: Text('At least one item is required')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_adFinished) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      // bottomNavigationBar: Container(child:  Obx(() => adController.getBannerAdWidget2()),),
      bottomNavigationBar: StickyTotalBar(
        grandTotalPaise: calculateDetailedInvoice().grandTotalPaise,
        actionLabel: 'Preview (${getTemplateMeta(_selectedTemplate).name})',
        onAction: _previewSelectedTemplatePdf,
      ),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        // 👈 removes the back button
        title: const Text('New Invoice'),
        centerTitle: false,
        actions: [
          PopupMenuButton<DebugInvoiceScenario>(
            tooltip: 'Demo: Fill Scenario',
            icon: const Icon(Icons.science_outlined),
              onSelected: _applyDebugScenario,
              itemBuilder: (context) => kDebugInvoiceScenarios
                  .map(
                    (s) => PopupMenuItem(
                      value: s,
                      child: ListTile(
                        title: Text(
                          s.label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          s.subtitle,
                          style: const TextStyle(fontSize: 11),
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  )
                  .toList(),
            ),
          IconButton(
            tooltip: 'Choose Template',
            onPressed: _openTemplatePicker,
            icon: const Icon(Icons.style_outlined),
          ),
          IconButton(
            tooltip: 'Save Invoice',
            onPressed: () {
              if (_businessNameController.text.isNotEmpty &&
                  _clientCompanyController.text.isNotEmpty) {
                if (widget.invoiceKey != null &&
                    widget.invoiceKey!.isNotEmpty) {
                  _saveInfo(widget.invoiceKey!);
                } else {
                  showKeyNameDialog(context);
                }
              } else {
                (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
                  const SnackBar(
                    content: Text(
                      "Your company and Client's company are necessary to save form",
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.save_outlined),
          ),
          IconButton(
            tooltip: 'Share PDF',
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                _generateAndSharePdf();
              } else {
                (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
                  const SnackBar(
                    content: Text("Please fill necessary fields"),
                  ),
                );
              }
            },
            icon: const Icon(Icons.share_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'More options',
            onSelected: (value) {
              if (!_formKey.currentState!.validate()) {
                (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
                  const SnackBar(
                    content: Text("Please fill necessary fields"),
                  ),
                );
                return;
              }
              if (value == 'preview') {
                _previewSelectedTemplatePdf();
              } else if (value == 'download') {
                _generateAndSavePDF();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'preview',
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf_outlined),
                  title: Text('Preview Template PDF'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'download',
                child: ListTile(
                  leading: Icon(Icons.download_outlined),
                  title: Text('Download PDF'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
        flexibleSpace: Container(
          color: Theme.of(context).colorScheme.surface,
        ),
      ),
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Active Template Banner (Unslop surface-stepped)
                Builder(
                  builder: (context) {
                    final meta = getTemplateMeta(_selectedTemplate);
                    final colorScheme = Theme.of(context).colorScheme;

                    return Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: colorScheme.outline),
                              ),
                              child: Icon(
                                Icons.description_outlined,
                                size: 20,
                                color: colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          meta.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colorScheme.primary
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          meta.badge,
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    meta.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: _openTemplatePicker,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Change',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                // Brand & Currency (Minimalist)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(
                          context,
                          Icons.tune_outlined,
                          'Brand & Currency',
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            InkWell(
                              onTap: _pickLogo,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: _logoFile != null &&
                                        _logoFile!.existsSync()
                                    ? Image.file(
                                        _logoFile!,
                                        fit: BoxFit.cover,
                                      )
                                    : Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedCurrency,
                                decoration: const InputDecoration(
                                  labelText: 'Currency',
                                  prefixIcon: Icon(Icons.currency_exchange),
                                ),
                                items: _currencyOptions.entries
                                    .map(
                                      (entry) => DropdownMenuItem(
                                        value: entry.value,
                                        child: Text(
                                          '${entry.key} (${entry.value})',
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedCurrency = value!;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Business Info
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _sectionHeader(
                              context,
                              Icons.storefront_outlined,
                              'Your Business',
                            ),
                            TextButton.icon(
                              onPressed: _saveDefaultBusiness,
                              icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                              label: const Text('Save Default'),
                            ),
                          ],
                        ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _businessNameController,
                            decoration: const InputDecoration(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Your Company'),
                                  Text(
                                    ' *',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ],
                              ),
                              prefixIcon: Icon(Icons.business),
                            ),
                            onChanged: (value) => _businessName = value,
                            validator:
                                (value) => value!.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _yourNameController,
                            decoration: const InputDecoration(
                              labelText: 'Your Name',
                              prefixIcon: Icon(Icons.person),
                            ),
                            onChanged: (value) => _yourName = value,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _businessAddressController,
                            decoration: const InputDecoration(
                              labelText: 'Company Address',
                              prefixIcon: Icon(Icons.location_on),
                            ),
                            onChanged: (value) => _businessAddress = value,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _companyCityStateZipController,
                            decoration: const InputDecoration(
                              labelText: 'City, State, Zip',
                              prefixIcon: Icon(Icons.location_city),
                            ),
                            onChanged: (value) => _companyCityStateZip = value,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _companyCountryController,
                            decoration: const InputDecoration(
                              labelText: 'Country',
                              prefixIcon: Icon(Icons.flag),
                            ),
                            onChanged: (value) => _companyCountry = value,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _taxIdController,
                            decoration: const InputDecoration(
                              labelText: 'GST Number/Tax ID',
                              prefixIcon: Icon(Icons.account_balance),
                              hintText:
                                  'Enter GST or other Tax Identification Number',
                            ),
                            onChanged: (value) => _taxId = value,
                          ),
                        ],
                      ),
                    ),
                  ),

                // Client Info
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _sectionHeader(
                              context,
                              Icons.person_outline,
                              'Bill To (Client)',
                            ),
                            TextButton.icon(
                              onPressed: _pickSavedClient,
                              icon: const Icon(Icons.people_outline, size: 17),
                              label: const Text('Pick Client'),
                            ),
                          ],
                        ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _clientCompanyController,
                            decoration: InputDecoration(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Client\'s Company or Name',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    ' *',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ],
                              ),
                              prefixIcon: const Icon(Icons.business),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.contacts_outlined),
                                tooltip: 'Pick from Contacts',
                                onPressed: () async {
                                  try {
                                    final contact =
                                        await FlutterNativeContactPicker()
                                            .selectContact();
                                    if (contact == null || !mounted) return;
                                    final name =
                                        contact.fullName?.trim() ?? '';
                                    final phone =
                                        (contact.phoneNumbers?.isNotEmpty ??
                                                false)
                                            ? contact.phoneNumbers!.first.trim()
                                            : '';
                                    if (name.isNotEmpty || phone.isNotEmpty) {
                                      setState(() {
                                        if (name.isNotEmpty) {
                                          _clientCompany = name;
                                          _clientCompanyController.text = name;
                                        }
                                        if (phone.isNotEmpty) {
                                          _clientPhoneController.text = phone;
                                        }
                                      });
                                    }
                                  } catch (_) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Could not open Contacts on this device',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                            onChanged: (value) => _clientCompany = value,
                            validator:
                                (value) => value!.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _clientEmailController,
                            decoration: const InputDecoration(
                              labelText: 'Client Email',
                              prefixIcon: Icon(Icons.email),
                            ),
                            onChanged: (value) => _clientEmail = value,
                            // validator: (value) => value!.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _clientPhoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Client Mobile / WhatsApp',
                              hintText: 'e.g. 919876543210',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _clientCityStateZipController,
                            decoration: const InputDecoration(
                              labelText: 'City, State, Zip',
                              prefixIcon: Icon(Icons.location_city),
                            ),
                            onChanged: (value) => _clientCityStateZip = value,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _clientCountryController,
                            decoration: const InputDecoration(
                              labelText: 'Country',
                              prefixIcon: Icon(Icons.flag),
                            ),
                            onChanged: (value) => _clientCountry = value,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _clientGstinController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: 'Client GSTIN (Optional)',
                              prefixIcon: const Icon(Icons.verified_user_outlined),
                              helperText: _clientGstinController.text.trim().length >= 2
                                  ? (_isInterState
                                      ? 'Inter-state supply detected -> IGST'
                                      : 'Same state -> CGST + SGST')
                                  : 'Auto-splits CGST+SGST or IGST',
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Ads disabled for now
                // Obx(() => adController.getBannerAdWidget2()),

                // Invoice Details
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(
                          context,
                          Icons.receipt_long_outlined,
                          'Invoice Details',
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<bool>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: false,
                                icon: Icon(Icons.receipt_long_outlined, size: 17),
                                label: Text('Tax Invoice'),
                              ),
                              ButtonSegment(
                                value: true,
                                icon: Icon(Icons.request_quote_outlined, size: 17),
                                label: Text('Estimate / Quote'),
                              ),
                            ],
                            selected: {_isEstimate},
                            onSelectionChanged: (s) {
                              setState(() {
                                _isEstimate = s.first;
                                final cur = _invoiceNumberController.text.trim();
                                if (_isEstimate && cur.startsWith('INV-')) {
                                  _invoiceNumberController.text =
                                      cur.replaceFirst('INV-', 'EST-');
                                  _invoiceNumber = _invoiceNumberController.text;
                                } else if (!_isEstimate &&
                                    cur.startsWith('EST-')) {
                                  _invoiceNumberController.text =
                                      cur.replaceFirst('EST-', 'INV-');
                                  _invoiceNumber = _invoiceNumberController.text;
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _invoiceNumberController,
                          decoration: const InputDecoration(
                            labelText: 'Invoice #',
                            prefixIcon: Icon(Icons.tag),
                          ),
                          onChanged: (value) => _invoiceNumber = value,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _invoiceDateController,
                                decoration: const InputDecoration(
                                  labelText: 'Issue Date',
                                  prefixIcon: Icon(Icons.calendar_today, size: 18),
                                ),
                                readOnly: true,
                                onTap: () async {
                                  DateTime? pickedDate = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.now(),
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100),
                                  );
                                  if (pickedDate != null) {
                                    setState(() {
                                      _invoiceDate =
                                          pickedDate.toString().split(' ')[0];
                                      _invoiceDateController.text =
                                          _invoiceDate;
                                    });
                                  }
                                },
                                onChanged: (value) => _invoiceDate = value,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _dueDateController,
                                decoration: const InputDecoration(
                                  labelText: 'Due Date',
                                  prefixIcon: Icon(Icons.event_outlined, size: 18),
                                ),
                                readOnly: true,
                                onTap: () async {
                                  DateTime? pickedDate = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.now(),
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100),
                                  );
                                  if (pickedDate != null) {
                                    setState(() {
                                      _dueDate =
                                          pickedDate.toString().split(' ')[0];
                                      _dueDateController.text = _dueDate;
                                    });
                                  }
                                },
                                onChanged: (value) => _dueDate = value,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Items
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _sectionHeader(
                              context,
                              Icons.list_alt_outlined,
                              'Line Items',
                            ),
                            TextButton.icon(
                              onPressed: _openItemCatalog,
                              icon: const Icon(Icons.inventory_2_outlined, size: 17),
                              label: const Text('Quick Add'),
                            ),
                          ],
                        ),
                          const SizedBox(height: 12),
                          ..._items.asMap().entries.map((entry) {
                            int index = entry.key;
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller:
                                            _itemControllers[index]['description'],
                                        decoration: const InputDecoration(
                                          label: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text('Description'),
                                              Text(
                                                ' *',
                                                style: TextStyle(color: Colors.red),
                                              ),
                                            ],
                                          ),
                                          prefixIcon: Icon(Icons.description),
                                        ),
                                        onChanged:
                                            (value) =>
                                                _items[index]['description'] =
                                                    value,
                                        validator: (value) {
                                          if (_items.every(
                                            (item) =>
                                                item['description'].isEmpty,
                                          )) {
                                            return index == 0
                                                ? 'At least one item description is required'
                                                : null;
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () => _removeItem(index),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller:
                                            _itemControllers[index]['quantity'],
                                        decoration: const InputDecoration(
                                          labelText: 'Quantity',
                                          prefixIcon: Icon(Icons.numbers),
                                        ),
                                        keyboardType: TextInputType.number,
                                        onChanged: (value) {
                                          setState(() {
                                            _items[index]['quantity'] =
                                                double.tryParse(value) ?? 0.0;
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        controller:
                                            _itemControllers[index]['price'],
                                          decoration: InputDecoration(
                                            labelText: 'Price',
                                            prefixIcon: const Icon(
                                              Icons.payments_outlined,
                                            ),
                                            prefixText: _selectedCurrency,
                                          ),
                                        keyboardType: TextInputType.number,
                                        onChanged: (value) {
                                          setState(() {
                                            _items[index]['price'] =
                                                double.tryParse(value) ?? 0.0;
                                          });
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                              ],
                            );
                          }),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _addItem,
                              icon: const Icon(Icons.add),
                              label: const Text('Add Item'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _taxController,
                                  decoration: const InputDecoration(
                                    labelText: 'GST / Tax (%)',
                                    prefixIcon: Icon(Icons.percent),
                                    suffixText: '%',
                                  ),
                                  keyboardType: TextInputType.number,
                                  onChanged: (value) {
                                    setState(() {
                                      _taxPercentage =
                                          double.tryParse(value) ?? 0.0;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _discountController,
                                  decoration: const InputDecoration(
                                    labelText: 'Discount (%)',
                                    prefixIcon: Icon(Icons.discount_outlined),
                                    suffixText: '%',
                                  ),
                                  keyboardType: TextInputType.number,
                                  onChanged: (value) {
                                    setState(() {
                                      _discountPercentage =
                                          double.tryParse(value) ?? 0.0;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(
                          context,
                          Icons.payments_outlined,
                          'Notes & Payment (Optional)',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _businessPhoneController,
                                decoration: const InputDecoration(
                                  labelText: 'Business Phone',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                ),
                                keyboardType: TextInputType.phone,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _businessEmailController,
                                decoration: const InputDecoration(
                                  labelText: 'Business Email',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                keyboardType: TextInputType.emailAddress,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _upiIdController,
                          decoration: const InputDecoration(
                            labelText: 'UPI ID (e.g. name@upi)',
                            prefixIcon: Icon(Icons.qr_code_2_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Notes / Payment Terms',
                            hintText: 'Thank you for your business! Net 15 days.',
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(
                          context,
                          Icons.draw_outlined,
                          'Signature & Stamp (Optional)',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Theme.of(context).colorScheme.outline,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: _signatureFile != null &&
                                        _signatureFile!.existsSync()
                                    ? Image.file(
                                        _signatureFile!,
                                        height: 54,
                                        fit: BoxFit.contain,
                                      )
                                    : const Text(
                                        'No signature',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.black45,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.outlined(
                              tooltip: 'Draw Signature',
                              onPressed: _drawSignature,
                              icon: const Icon(Icons.draw_outlined, size: 19),
                            ),
                            IconButton.outlined(
                              tooltip: 'Upload Signature PNG',
                              onPressed: _pickSignatureImage,
                              icon: const Icon(Icons.upload_file_outlined, size: 19),
                            ),
                            if (_signatureFile != null)
                              IconButton(
                                tooltip: 'Remove Signature',
                                onPressed: () =>
                                    setState(() => _signatureFile = null),
                                icon: const Icon(Icons.close, size: 18),
                              ),
                          ],
                        ),
                        _savedMediaStrip(
                          label: 'Saved Signatures (Tap to use)',
                          paths: AppSettingsController.getSavedSignatures(),
                          selectedPath: _signatureFile?.path,
                          onSelect: (f) => setState(() => _signatureFile = f),
                          onRemove: AppSettingsController.removeSavedSignature,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 56,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Theme.of(context).colorScheme.outline,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: _stampFile != null &&
                                        _stampFile!.existsSync()
                                    ? Image.file(
                                        _stampFile!,
                                        height: 48,
                                        fit: BoxFit.contain,
                                      )
                                    : const Text(
                                        'No company stamp',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.black45,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: _pickStampImage,
                              icon: const Icon(Icons.approval_outlined, size: 18),
                              label: const Text('Stamp PNG'),
                            ),
                            if (_stampFile != null)
                              IconButton(
                                tooltip: 'Remove Stamp',
                                onPressed: () =>
                                    setState(() => _stampFile = null),
                                icon: const Icon(Icons.close, size: 18),
                              ),
                          ],
                        ),
                        _savedMediaStrip(
                          label: 'Saved Stamps (Tap to use)',
                          paths: AppSettingsController.getSavedStamps(),
                          selectedPath: _stampFile?.path,
                          onSelect: (f) => setState(() => _stampFile = f),
                          onRemove: AppSettingsController.removeSavedStamp,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
