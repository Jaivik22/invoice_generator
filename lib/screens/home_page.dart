import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../core/debug/debug_seed_helper.dart';
import '../core/theme/theme_controller.dart';
import '../core/utils/payment_reminder_helper.dart';
import '../features/chat_bill/presentation/quick_bill_bot_screen.dart';
import '../features/invoice/domain/invoice_template.dart';
import '../features/invoice/presentation/widgets/template_picker_sheet.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../model/invoice_info.dart';
import 'invoice_generator_app.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with WidgetsBindingObserver, RouteAware {
  List<dynamic> _savedKeys = [];
  String _searchQuery = '';
  String _statusFilter = 'all'; // 'all', 'paid', 'unpaid'
  bool _isReady = false;
  final TextEditingController _searchController = TextEditingController();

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
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isReady = true);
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
    await SharePlus.instance.share(ShareParams(text: msg));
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

    final filteredKeys = _savedKeys.where((k) {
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

    final paidCount = _savedKeys
        .where((k) => AppSettingsController.isInvoicePaid(k.toString()))
        .length;
    final unpaidCount = _savedKeys.length - paidCount;

    return Scaffold(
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
            const Text(
              'Biller Pro',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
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
                savedCount: _savedKeys.length,
                paidCount: paidCount,
                unpaidCount: unpaidCount,
                onCreateTap: _openChatBot,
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
    required this.onCreateTap,
  });

  final int savedCount;
  final int paidCount;
  final int unpaidCount;
  final VoidCallback onCreateTap;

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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.outline),
                  ),
                  child: Text(
                    '5 Templates • GST',
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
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
