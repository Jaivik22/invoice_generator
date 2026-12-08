import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/debug/debug_seed_helper.dart';
import '../core/theme/theme_controller.dart';
import '../core/utils/payment_reminder_helper.dart';
import '../features/chat_bill/presentation/quick_bill_bot_screen.dart';
import '../features/invoice/domain/invoice_template.dart';
import '../features/invoice/presentation/widgets/template_picker_sheet.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../model/invoice_info.dart';
import '../services/backup_service.dart';
import '../services/daily_reminder_service.dart';
import 'invoice_generator_app.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with WidgetsBindingObserver, RouteAware {
  List<dynamic> _savedKeys = [];
  String _overviewPeriod = 'All';
  String _searchQuery = '';
  String _statusFilter = 'all'; // 'all', 'paid', 'unpaid'
  bool _isReady = false;
  DateTime? _lastBackPress;
  final TextEditingController _searchController = TextEditingController();

  Future<void> _configureEveningReminder({
    required int totalCount,
    required int paidCount,
    required int unpaidCount,
  }) async {
    final settingsBox = Hive.isBoxOpen('appSettings')
        ? Hive.box('appSettings')
        : null;
    bool dailyEnabled = settingsBox?.get('dailyReminderEnabled', defaultValue: false) == true;
    bool weeklyEnabled = settingsBox?.get('weeklySummaryEnabled', defaultValue: false) == true;
    int hour = (settingsBox?.get('dailyReminderHour', defaultValue: 18) as int?) ?? 18;
    int minute = (settingsBox?.get('dailyReminderMinute', defaultValue: 0) as int?) ?? 0;
    int weeklyDay = (settingsBox?.get('weeklyReminderWeekday', defaultValue: DateTime.sunday) as int?) ?? DateTime.sunday;
    int weeklyHour = (settingsBox?.get('weeklyReminderHour', defaultValue: 10) as int?) ?? 10;
    int weeklyMinute = (settingsBox?.get('weeklyReminderMinute', defaultValue: 0) as int?) ?? 0;
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    bool permissionGranted = await DailyReminderService.hasPermission();

    Future<void> askGentlyIfDenied(BuildContext dialogCtx) async {
      if (permissionGranted || !dialogCtx.mounted) return;
      final allow = await showDialog<bool>(
        context: dialogCtx,
        builder: (dCtx) => AlertDialog(
          title: const Text('Enable Notifications?'),
          content: const Text(
            'Your reminder is saved, but device notifications are off. Allow notifications so you get alerted on time.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx, false),
              child: const Text('Skip'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dCtx, true),
              child: const Text('Allow'),
            ),
          ],
        ),
      );
      if (allow == true) {
        permissionGranted = await DailyReminderService.requestPermission();
      }
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!permissionGranted)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.notifications_off_outlined, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Notifications are off in device settings. Reminders are saved, but alerts won\'t show until enabled.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                SwitchListTile(
                  title: const Text('Daily Evening Unpaid Reminder'),
                  subtitle: Text(
                    'At ${TimeOfDay(hour: hour, minute: minute).format(ctx)} (only if unpaid > 0)',
                  ),
                  value: dailyEnabled,
                  onChanged: (val) async {
                    if (val) {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay(hour: hour, minute: minute),
                      );
                      if (picked != null) {
                        hour = picked.hour;
                        minute = picked.minute;
                        await settingsBox?.put('dailyReminderHour', hour);
                        await settingsBox?.put('dailyReminderMinute', minute);
                      }
                      await DailyReminderService.scheduleDailyEvening(
                        hour: hour,
                        minute: minute,
                        unpaidCount: unpaidCount,
                      );
                    } else {
                      await DailyReminderService.cancelDaily();
                    }
                    await settingsBox?.put('dailyReminderEnabled', val);
                    setSheetState(() => dailyEnabled = val);
                    if (val && ctx.mounted) {
                      await askGentlyIfDenied(ctx);
                      setSheetState(() {});
                    }
                  },
                ),
                SwitchListTile(
                  title: const Text('Preview reminder message'),
                  subtitle: const Text('Show text template before sending'),
                  value: settingsBox?.get('skipReminderPreview', defaultValue: false) != true,
                  onChanged: (val) async {
                    await settingsBox?.put('skipReminderPreview', !val);
                    setSheetState(() {});
                  },
                ),
                SwitchListTile(
                  title: const Text('Weekly Summary'),
                  subtitle: Text(
                    'Every ${dayLabels[weeklyDay - 1]} at ${TimeOfDay(hour: weeklyHour, minute: weeklyMinute).format(ctx)}',
                  ),
                  value: weeklyEnabled,
                  onChanged: (val) async {
                    if (val) {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay(
                          hour: weeklyHour,
                          minute: weeklyMinute,
                        ),
                      );
                      if (picked != null) {
                        weeklyHour = picked.hour;
                        weeklyMinute = picked.minute;
                        await settingsBox?.put('weeklyReminderHour', weeklyHour);
                        await settingsBox?.put('weeklyReminderMinute', weeklyMinute);
                      }
                      await DailyReminderService.scheduleSundaySummary(
                        totalCount: totalCount,
                        paidCount: paidCount,
                        unpaidCount: unpaidCount,
                        weekday: weeklyDay,
                        hour: weeklyHour,
                        minute: weeklyMinute,
                      );
                    } else {
                      await DailyReminderService.cancelWeekly();
                    }
                    await settingsBox?.put('weeklySummaryEnabled', val);
                    setSheetState(() => weeklyEnabled = val);
                    if (val && ctx.mounted) {
                      await askGentlyIfDenied(ctx);
                      setSheetState(() {});
                    }
                  },
                ),
                
                if (weeklyEnabled)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (int d = 1; d <= 7; d++)
                          ChoiceChip(
                            label: Text(dayLabels[d - 1]),
                            selected: weeklyDay == d,
                            onSelected: (_) async {
                              weeklyDay = d;
                              await settingsBox?.put('weeklyReminderWeekday', d);
                              await DailyReminderService.scheduleSundaySummary(
                                totalCount: totalCount,
                                paidCount: paidCount,
                                unpaidCount: unpaidCount,
                                weekday: weeklyDay,
                                hour: weeklyHour,
                                minute: weeklyMinute,
                              );
                              setSheetState(() {});
                            },
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.access_time, size: 16),
                          label: Text(
                            TimeOfDay(hour: weeklyHour, minute: weeklyMinute)
                                .format(ctx),
                          ),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                hour: weeklyHour,
                                minute: weeklyMinute,
                              ),
                            );
                            if (picked == null) return;
                            weeklyHour = picked.hour;
                            weeklyMinute = picked.minute;
                            await settingsBox?.put('weeklyReminderHour', weeklyHour);
                            await settingsBox?.put('weeklyReminderMinute', weeklyMinute);
                            await DailyReminderService.scheduleSundaySummary(
                              totalCount: totalCount,
                              paidCount: paidCount,
                              unpaidCount: unpaidCount,
                              weekday: weeklyDay,
                              hour: weeklyHour,
                              minute: weeklyMinute,
                            );
                            setSheetState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                if (unpaidCount > 0) ...[
                  const Divider(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: Text('Remind All Unpaid ($unpaidCount)'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openRemindQueue();
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _exportCsvReport() async {
    if (!Hive.isBoxOpen('invoiceBox')) return;
    final invoices = Hive.box<InvoiceInfo>('invoiceBox').values.toList();
    if (invoices.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No invoices to export yet.')),
        );
      }
      return;
    }
    final csv = BackupService.exportInvoicesCsv(invoices);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/biller_pro_report.csv');
    await file.writeAsString(csv);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'Biller Pro CSV Report'),
    );
  }

  Future<void> _promptBusinessNameIfNeeded() async {
    if (!mounted) return;
    final settingsBox =
        Hive.isBoxOpen('appSettings') ? Hive.box('appSettings') : null;
    if (settingsBox?.get('skippedBusinessNamePrompt', defaultValue: false) ==
        true) {
      return;
    }
    final profile = AppSettingsController.getDefaultBusinessProfile();
    if ((profile['businessName'] ?? '').trim().isNotEmpty) return;

    final ctrl = TextEditingController();
    final save = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Your Business or Name'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'e.g. Acme Studio or Your Name',
            helperText: 'Shown in app & payment reminders',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Skip'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final name = ctrl.text.trim();
    Future.delayed(const Duration(milliseconds: 400), ctrl.dispose);
    if (save == true && name.isNotEmpty) {
      await AppSettingsController.saveDefaultBusinessProfile({
        ...profile,
        'businessName': name,
      });
      if (mounted) setState(() {});
    } else if (save == false) {
      await settingsBox?.put('skippedBusinessNamePrompt', true);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      await Hive.openBox<InvoiceInfo>('invoiceBox');
      _loadSavedKeys();
      if (mounted) {
        setState(() => _isReady = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _promptBusinessNameIfNeeded();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isReady = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _promptBusinessNameIfNeeded();
        });
      }
    }
  }

  @override
  void didPopNext() {
    _loadSavedKeys();
  }

  void _loadSavedKeys() {
    if (!Hive.isBoxOpen('invoiceBox')) return;
    final box = Hive.box<InvoiceInfo>('invoiceBox');
    setState(() {
      _savedKeys = box.keys.toList().reversed.toList();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  Future<void> _deleteInvoice(String key) async {
    final box = Hive.box<InvoiceInfo>('invoiceBox');
    await box.delete(key);
    setState(() {
      _savedKeys.remove(key);
    });
  }

  Future<void> _duplicateInvoice(String key) async {
    final box = Hive.box<InvoiceInfo>('invoiceBox');
    final original = box.get(key);
    if (original == null) return;

    final copyKey = '${key}_copy_${DateTime.now().millisecondsSinceEpoch % 1000}';
    final copy = InvoiceInfo(
      businessName: original.businessName,
      businessAddress: original.businessAddress,
      clientEmail: original.clientEmail,
      yourName: original.yourName,
      companyCityStateZip: original.companyCityStateZip,
      companyCountry: original.companyCountry,
      clientCompany: original.clientCompany,
      clientCityStateZip: original.clientCityStateZip,
      clientCountry: original.clientCountry,
      invoiceNumber: '${original.invoiceNumber}-COPY',
      invoiceDate: DateTime.now().toString().split(' ')[0],
      dueDate: original.dueDate,
      currency: original.currency,
      taxPercentage: original.taxPercentage,
      logoPath: original.logoPath,
      taxId: original.taxId,
    );
    await box.put(copyKey, copy);
    _loadSavedKeys();
    if (!mounted) return;
    (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
      SnackBar(content: Text('Duplicated as "$copyKey"')),
    );
  }

  void _openChatBot() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QuickBillBotScreen()),
    ).then((_) => _loadSavedKeys());
  }

  void _openInvoice([String key = '']) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InvoiceHomePage(
          invoiceKey: key,
          showInterstitialOnLoad: false,
        ),
      ),
    );
  }

  Future<void> _sendReminder(String key, InvoiceInfo? info) async {
    final profile = AppSettingsController.getDefaultBusinessProfile();
    final msg = PaymentReminderHelper.buildReminderMessage(
      clientName: info?.clientCompany ?? key,
      businessName: info?.businessName ?? profile['businessName'] ?? '',
      invoiceNumber: info?.invoiceNumber ?? key,
      dueDate: info?.dueDate ?? '',
      upiId: profile['upiId'],
    );
    final settingsBox =
        Hive.isBoxOpen('appSettings') ? Hive.box('appSettings') : null;
    bool skipPreview =
        settingsBox?.get('skipReminderPreview', defaultValue: false) == true;

    String textToSend = msg;
    String sendMode = 'share';
    String phoneDigits = '';
    if (!skipPreview && mounted) {
      final controller = TextEditingController(text: msg);
      final phoneCtrl = TextEditingController(
        text: AppSettingsController.getClientPhone(key),
      );
      final mode = await showDialog<String>(
        context: context,
        builder: (dCtx) => StatefulBuilder(
          builder: (dCtx, setDialogState) {
            final hasPhone =
                phoneCtrl.text.replaceAll(RegExp(r'\D'), '').isNotEmpty;
            final cs = Theme.of(dCtx).colorScheme;
            return AlertDialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    size: 22,
                    color: cs.primary,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Reminder Preview',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: controller,
                        minLines: 4,
                        maxLines: 6,
                        style: const TextStyle(fontSize: 13, height: 1.4),
                        decoration: InputDecoration(
                          labelText: 'Message',
                          alignLabelWithHint: true,
                          filled: true,
                          fillColor: cs.surfaceContainerLowest,
                          contentPadding: const EdgeInsets.all(12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(fontSize: 13),
                        onChanged: (_) => setDialogState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'WhatsApp Number (optional)',
                          hintText: 'e.g. 919876543210',
                          prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                          suffixIcon: hasPhone
                              ? IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () {
                                    phoneCtrl.clear();
                                    setDialogState(() {});
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Skip preview next time',
                          style: TextStyle(fontSize: 13),
                        ),
                        value: skipPreview,
                        onChanged: (val) async {
                          skipPreview = val;
                          await settingsBox?.put('skipReminderPreview', val);
                          setDialogState(() {});
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dCtx),
                  child: const Text('Cancel'),
                ),
                if (hasPhone) ...[
                  OutlinedButton(
                    onPressed: () => Navigator.pop(dCtx, 'share'),
                    child: const Text('Share'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dCtx, 'whatsapp'),
                    child: const Text('WhatsApp'),
                  ),
                ] else
                  FilledButton(
                    onPressed: () => Navigator.pop(dCtx, 'share'),
                    child: const Text('Send'),
                  ),
              ],
            );
          },
        ),
      );
      final edited = controller.text.trim();
      phoneDigits = phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
      Future.delayed(const Duration(milliseconds: 400), () {
        controller.dispose();
        phoneCtrl.dispose();
      });
      if (mode == null) return;
      sendMode = mode;
      if (edited.isNotEmpty) textToSend = edited;
    }

    if (sendMode == 'whatsapp') {
      if (phoneDigits.isEmpty) {
        if (mounted) {
          (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
            const SnackBar(content: Text('Enter a WhatsApp number first')),
          );
        }
        return;
      }
      final uri = Uri.parse(
        'https://wa.me/$phoneDigits?text=${Uri.encodeComponent(textToSend)}',
      );
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp')),
        );
      }
      return;
    }

    await SharePlus.instance.share(ShareParams(text: textToSend));
  }

  Future<void> _openRemindQueue() async {
    if (!mounted) return;
    final profile = AppSettingsController.getDefaultBusinessProfile();
    final biz = (profile['businessName'] ?? '').trim();
    final upi = (profile['upiId'] ?? '').trim();
    final defaultMsg = [
      'Hi, gentle reminder for your pending invoice payment.',
      if (upi.isNotEmpty) 'UPI ID: $upi',
      if (biz.isNotEmpty) 'Thank you,\n$biz' else 'Thank you!',
    ].join('\n');

    final ctrl = TextEditingController(text: defaultMsg);
    final send = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Bulk Reminder'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          style: const TextStyle(fontSize: 13),
          decoration: const InputDecoration(
            labelText: 'Common message',
            helperText: 'Select multiple contacts in WhatsApp after tapping Share',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.share_rounded, size: 18),
            label: const Text('Share'),
            onPressed: () => Navigator.pop(dCtx, true),
          ),
        ],
      ),
    );
    final text = ctrl.text.trim();
    Future.delayed(const Duration(milliseconds: 400), ctrl.dispose);
    if (send == true && text.isNotEmpty) {
      await SharePlus.instance.share(ShareParams(text: text));
    }
  }

  Future<void> _seedDebugInvoices() async {
    final box = Hive.box<InvoiceInfo>('invoiceBox');
    final samples = buildSampleInvoices();
    await box.putAll(samples);
    _loadSavedKeys();
    if (!mounted) return;
    (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
      SnackBar(content: Text('Seeded ${samples.length} sample invoices')),
    );
  }

  Future<void> _browseTemplates() async {
    final picked = await TemplatePickerSheet.show(
      context,
      currentTemplate: InvoiceTemplateType.classicGst,
    );
    if (picked != null && mounted) {
      _openInvoice();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final box = Hive.isBoxOpen('invoiceBox')
        ? Hive.box<InvoiceInfo>('invoiceBox')
        : null;

    final now = DateTime.now();
    bool matchesPeriod(InvoiceInfo inv) {
      if (_overviewPeriod == 'All') return true;
      final dt = DateTime.tryParse(inv.invoiceDate.trim());
      if (dt == null) return false;
      return switch (_overviewPeriod) {
        'Today' => dt.year == now.year && dt.month == now.month && dt.day == now.day,
        'Week' => now.difference(dt).inDays <= 7 && !dt.isAfter(now),
        'Month' => dt.year == now.year && dt.month == now.month,
        'Year' => dt.year == now.year,
        _ => true,
      };
    }

    final periodKeys = _savedKeys.where((k) {
      final inv = box?.get(k);
      return inv != null && matchesPeriod(inv);
    }).toList();

    final filteredKeys = periodKeys.where((k) {
      final keyStr = k.toString();
      final isPaid = AppSettingsController.isInvoicePaid(keyStr);
      if (_statusFilter == 'paid' && !isPaid) return false;
      if (_statusFilter == 'unpaid' && isPaid) return false;

      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      final info = box?.get(k);
      final keyMatch = keyStr.toLowerCase().contains(q);
      final clientMatch =
          (info?.clientCompany ?? '').toLowerCase().contains(q);
      final numMatch =
          (info?.invoiceNumber ?? '').toLowerCase().contains(q);
      return keyMatch || clientMatch || numMatch;
    }).toList();

    final overviewTotal = periodKeys.length;
    final overviewPaid = periodKeys
        .where((k) => AppSettingsController.isInvoicePaid(k.toString()))
        .length;
    final overviewUnpaid = overviewTotal - overviewPaid;

    final paidCount = overviewPaid;
    final unpaidCount = overviewUnpaid;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackPress != null &&
            now.difference(_lastBackPress!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPress = now;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Press back again to exit'),
              duration: Duration(seconds: 2),
            ),
          );
      },
      child: Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/app_logo.png',
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
            ),
            // const SizedBox(width: 10),
            Expanded(
              child: Text(
                (AppSettingsController.getDefaultBusinessProfile()['businessName'] ??
                            '')
                        .trim()
                        .isNotEmpty
                    ? AppSettingsController.getDefaultBusinessProfile()['businessName']!
                        .trim()
                    : 'Biller Pro',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Demo: Seed 18 Invoices',
            onPressed: _seedDebugInvoices,
            icon: const Icon(Icons.bug_report_outlined),
          ),
          // IconButton(
          //   tooltip: 'Browse 5 Templates',
          //   onPressed: _browseTemplates,
          //   icon: const Icon(Icons.style_outlined),
          // ),
          IconButton(
            tooltip: 'Reminders',
            onPressed: () => _configureEveningReminder(
              totalCount: _savedKeys.length,
              paidCount: paidCount,
              unpaidCount: unpaidCount,
            ),
            icon: const Icon(Icons.notifications_active_outlined),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            onPressed: AppSettingsController.toggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          // IconButton(
          //   tooltip: 'App Tour',
          //   onPressed: () {
          //     Navigator.pushReplacement(
          //       context,
          //       MaterialPageRoute(builder: (_) => const OnboardingScreen()),
          //     );
          //   },
          //   icon: const Icon(Icons.help_outline_rounded),
          // ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Surface-stepped Overview Card (no gradients, hairline border)
              _OverviewCard(
                savedCount: overviewTotal,
                paidCount: overviewPaid,
                unpaidCount: overviewUnpaid,
                selectedPeriod: _overviewPeriod,
                onPeriodChanged: (p) => setState(() => _overviewPeriod = p),
                onCreateTap: _openChatBot,
                onExportCsv: _exportCsvReport,
              ),
              const SizedBox(height: 12),

              // Clean Search Bar
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Search invoice, client or #...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  fillColor: colorScheme.surfaceContainerLowest,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final entry in [
                    ('all', 'All (${_savedKeys.length})'),
                    ('paid', 'Paid ($paidCount)'),
                    ('unpaid', 'Unpaid ($unpaidCount)'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: _statusFilter == entry.$1,
                        showCheckmark: false,
                        selectedColor: colorScheme.primary,
                        backgroundColor: colorScheme.surfaceContainerLowest,
                        side: BorderSide(
                          color: _statusFilter == entry.$1
                              ? colorScheme.primary
                              : colorScheme.outline,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _statusFilter == entry.$1
                              ? colorScheme.onPrimary
                              : colorScheme.onSurface,
                        ),
                        onSelected: (_) =>
                            setState(() => _statusFilter = entry.$1),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              Expanded(
                child: !_isReady
                    ? const Center(child: CircularProgressIndicator())
                    : filteredKeys.isEmpty
                        ? _EmptyInvoicesState(
                            hasSearch: _searchQuery.isNotEmpty ||
                                _statusFilter != 'all',
                            onCreateTap: () => _openInvoice(),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 92),
                            itemCount: filteredKeys.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final key = filteredKeys[index].toString();
                              final info = box?.get(key);
                              final isPaid =
                                  AppSettingsController.isInvoicePaid(key);
                              return _InvoiceListCard(
                                invoiceKey: key,
                                info: info,
                                isPaid: isPaid,
                                onToggleStatus: () async {
                                  await AppSettingsController.toggleInvoicePaid(
                                    key,
                                  );
                                  if (mounted) setState(() {});
                                },
                                onRemind: isPaid
                                    ? null
                                    : () => _sendReminder(key, info),
                                onTap: () => _openInvoice(key),
                                onDuplicate: () => _duplicateInvoice(key),
                                onDelete: () => _confirmDelete(key),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openInvoice(),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Invoice',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      ),
    );
  }

  Future<void> _confirmDelete(String key) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $key?'),
        content: const Text('This will permanently delete the invoice data.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _deleteInvoice(key);
    }
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.savedCount,
    required this.paidCount,
    required this.unpaidCount,
    required this.selectedPeriod,
    required this.onPeriodChanged,
    required this.onCreateTap,
    required this.onExportCsv,
  });

  final int savedCount;
  final int paidCount;
  final int unpaidCount;
  final String selectedPeriod;
  final ValueChanged<String> onPeriodChanged;
  final VoidCallback onCreateTap;
  final VoidCallback onExportCsv;

  String _periodLabel(String period) {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    String fmt(DateTime d) => '${d.day} ${months[d.month - 1]} ${d.year}';
    return switch (period) {
      'Today' => fmt(now),
      'Week' => '${fmt(now.subtract(const Duration(days: 7)))} – ${fmt(now)}',
      'Month' => '${months[now.month - 1]} ${now.year}',
      'Year' => '${now.year}',
      _ => 'All time',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Overview',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                FilledButton(
                  onPressed: onExportCsv,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Export CSV',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Today', 'Week', 'Month', 'Year'].map((p) {
                  final selected = selectedPeriod == p;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(p),
                      selected: selected,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                      ),
                      selectedColor: colorScheme.primary,
                      backgroundColor: colorScheme.surfaceContainerLow,
                      side: BorderSide(
                        color: selected
                            ? colorScheme.primary
                            : colorScheme.outline,
                      ),
                      onSelected: (_) => onPeriodChanged(p),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _periodLabel(selectedPeriod),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _statItem(context, '$savedCount', 'Total'),
                _divider(colorScheme.outline),
                _statItem(context, '$paidCount', 'Paid'),
                _divider(colorScheme.outline),
                _statItem(context, '$unpaidCount', 'Unpaid'),
                const Spacer(),
                FilledButton.icon(
                  onPressed: onCreateTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: const Text(
                    'Chat Bill',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(BuildContext context, String value, String label) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _divider(Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      width: 1,
      height: 24,
      color: color,
    );
  }
}

class _InvoiceListCard extends StatelessWidget {
  const _InvoiceListCard({
    required this.invoiceKey,
    required this.info,
    required this.isPaid,
    required this.onToggleStatus,
    this.onRemind,
    required this.onTap,
    required this.onDuplicate,
    required this.onDelete,
  });

  final String invoiceKey;
  final InvoiceInfo? info;
  final bool isPaid;
  final VoidCallback onToggleStatus;
  final VoidCallback? onRemind;
  final VoidCallback onTap;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final clientTitle = (info?.clientCompany.isNotEmpty ?? false)
        ? info!.clientCompany
        : invoiceKey;
    final subtitle = (info?.clientEmail.isNotEmpty ?? false)
        ? info!.clientEmail
        : (info?.businessName.isNotEmpty ?? false)
            ? info!.businessName
            : 'Tap to edit or export PDF';
    final invNumber = (info?.invoiceNumber.isNotEmpty ?? false)
        ? '#${info!.invoiceNumber}'
        : '#—';
    final date = (info?.invoiceDate.isNotEmpty ?? false)
        ? info!.invoiceDate
        : '—';
    final currency = info?.currency ?? '₹';

    final initials = clientTitle
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    final dueStatus = PaymentReminderHelper.evaluateDueStatus(
      isPaid: isPaid,
      dueDateStr: info?.dueDate ?? '',
    );

    final statusLabel = switch (dueStatus) {
      InvoiceDueStatus.paid => 'Paid',
      InvoiceDueStatus.overdue => 'Overdue',
      InvoiceDueStatus.dueToday => 'Due Today',
      InvoiceDueStatus.upcoming => 'Unpaid',
    };

    final statusColor = switch (dueStatus) {
      InvoiceDueStatus.paid => colorScheme.primary,
      InvoiceDueStatus.overdue => const Color(0xFFDC2626),
      InvoiceDueStatus.dueToday ||
      InvoiceDueStatus.upcoming =>
        const Color(0xFFB45309),
    };

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: colorScheme.surfaceContainerLow,
                    foregroundColor: colorScheme.onSurface,
                    child: Text(
                      initials.isEmpty ? 'IN' : initials,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          clientTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      onToggleStatus();
                      (ScaffoldMessenger.of(context)..clearSnackBars()).showSnackBar(
                        SnackBar(
                          content: Text(
                            isPaid
                                ? 'Marked as Unpaid'
                                : 'Marked as Paid',
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPaid
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 13,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (onRemind != null)
                    IconButton(
                      tooltip: 'Send Payment Reminder',
                      icon: Icon(
                        Icons.notifications_active_outlined,
                        size: 18,
                        color: statusColor,
                      ),
                      onPressed: onRemind,
                      visualDensity: VisualDensity.compact,
                    ),
                  PopupMenuButton<String>(
                    tooltip: 'Invoice actions',
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onSelected: (value) {
                      if (value == 'toggle') {
                        onToggleStatus();
                      } else if (value == 'remind' && onRemind != null) {
                        onRemind!();
                      } else if (value == 'duplicate') {
                        onDuplicate();
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'toggle',
                        child: ListTile(
                          leading: Icon(
                            isPaid
                                ? Icons.radio_button_unchecked_rounded
                                : Icons.check_circle_outline_rounded,
                          ),
                          title: Text(
                            isPaid ? 'Mark as Unpaid' : 'Mark as Paid',
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      if (onRemind != null)
                        const PopupMenuItem(
                          value: 'remind',
                          child: ListTile(
                            leading: Icon(Icons.notifications_active_outlined),
                            title: Text('Send Payment Reminder'),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'duplicate',
                        child: ListTile(
                          leading: Icon(Icons.copy_rounded),
                          title: Text('Duplicate Invoice'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          leading: Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.red,
                          ),
                          title: Text(
                            'Delete',
                            style: TextStyle(color: Colors.red),
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _metaColumn(context, 'Currency', currency),
                    _metaColumn(context, 'No', invNumber),
                    _metaColumn(context, 'Date', date),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaColumn(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _EmptyInvoicesState extends StatelessWidget {
  const _EmptyInvoicesState({
    required this.hasSearch,
    required this.onCreateTap,
  });

  final bool hasSearch;
  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              shape: BoxShape.circle,
              border: Border.all(color: colorScheme.outline),
            ),
            child: Icon(
              hasSearch
                  ? Icons.search_off_rounded
                  : Icons.description_outlined,
              size: 28,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasSearch ? 'No matching invoices' : 'No Invoices Yet',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasSearch
                ? 'Try a different client name or invoice number.'
                : 'Create your first GST or global invoice in seconds.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (!hasSearch) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreateTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create Invoice'),
            ),
          ],
        ],
      ),
    );
  }
}
