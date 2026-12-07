import '../../model/invoice_info.dart';

class DebugInvoiceScenario {
  const DebugInvoiceScenario({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.businessName,
    required this.yourName,
    required this.businessAddress,
    required this.companyCityStateZip,
    required this.companyCountry,
    required this.taxId,
    required this.businessPhone,
    required this.businessEmail,
    required this.upiId,
    required this.clientCompany,
    required this.clientEmail,
    required this.clientCityStateZip,
    required this.clientCountry,
    required this.invoiceNumber,
    required this.currency,
    required this.taxPercentage,
    required this.discountPercentage,
    required this.notes,
    required this.items,
  });

  final String id;
  final String label;
  final String subtitle;
  final String businessName;
  final String yourName;
  final String businessAddress;
  final String companyCityStateZip;
  final String companyCountry;
  final String taxId;
  final String businessPhone;
  final String businessEmail;
  final String upiId;
  final String clientCompany;
  final String clientEmail;
  final String clientCityStateZip;
  final String clientCountry;
  final String invoiceNumber;
  final String currency;
  final double taxPercentage;
  final double discountPercentage;
  final String notes;
  final List<Map<String, dynamic>> items;
}

const List<DebugInvoiceScenario> kDebugInvoiceScenarios = [
  DebugInvoiceScenario(
    id: 'gst_b2b',
    label: 'Indian GST B2B (18% + 5% Off)',
    subtitle: 'Full GSTIN, UPI, 3 items & discount',
    businessName: 'Apex Tech Solutions Pvt Ltd',
    yourName: 'Aarav Mehta',
    businessAddress: '402 Business Hub, MG Road',
    companyCityStateZip: 'Bengaluru, KA 560001',
    companyCountry: 'India',
    taxId: '29ABCDE1234F1Z5',
    businessPhone: '+91 98765 43210',
    businessEmail: 'billing@apextech.in',
    upiId: 'apextech@okicici',
    clientCompany: 'Sharma Traders & Co.',
    clientEmail: 'accounts@sharmatraders.in',
    clientCityStateZip: 'Mumbai, MH 400001',
    clientCountry: 'India',
    invoiceNumber: 'INV-2026-101',
    currency: '₹',
    taxPercentage: 18.0,
    discountPercentage: 5.0,
    notes: 'Payment due within 15 days. Please quote Invoice # on NEFT/UPI.',
    items: [
      {'description': 'UI/UX Design & Prototype', 'quantity': 1.0, 'price': 25000.0},
      {'description': 'Flutter Mobile App Sprint', 'quantity': 2.0, 'price': 18500.0},
      {'description': 'Cloud Setup & CI/CD', 'quantity': 1.0, 'price': 8000.0},
    ],
  ),
  DebugInvoiceScenario(
    id: 'retail_bill',
    label: 'Retail Store Bill (₹, 5% GST)',
    subtitle: 'Shop billing with 4 items & fractional qty',
    businessName: 'Kiran Electronics & Mart',
    yourName: 'Kiran Patel',
    businessAddress: 'Shop 14, Main Market',
    companyCityStateZip: 'Ahmedabad, GJ 380001',
    companyCountry: 'India',
    taxId: '24XYZAB9876K1Z2',
    businessPhone: '+91 99001 12233',
    businessEmail: 'store@kiranelectronics.in',
    upiId: 'kiranmart@upi',
    clientCompany: 'Walk-in Customer (Rajesh)',
    clientEmail: 'rajesh.k@gmail.com',
    clientCityStateZip: 'Ahmedabad, GJ 380015',
    clientCountry: 'India',
    invoiceNumber: 'BILL-045',
    currency: '₹',
    taxPercentage: 5.0,
    discountPercentage: 0.0,
    notes: '1-year manufacturer warranty applicable. Thank you for shopping!',
    items: [
      {'description': 'USB-C Fast Charger 65W', 'quantity': 2.0, 'price': 1299.0},
      {'description': 'Braided Type-C Cable (1.5m)', 'quantity': 3.0, 'price': 349.0},
      {'description': 'Wireless Mouse', 'quantity': 1.0, 'price': 899.0},
      {'description': 'Screen Guard Installation', 'quantity': 1.0, 'price': 250.0},
    ],
  ),
  DebugInvoiceScenario(
    id: 'freelance_usd',
    label: 'Global Freelancer (USD \$, 0% Tax)',
    subtitle: 'International export of services',
    businessName: 'Studio Nova',
    yourName: 'Neha Kapoor',
    businessAddress: 'Indiranagar 100ft Rd',
    companyCityStateZip: 'Bengaluru, KA 560038',
    companyCountry: 'India',
    taxId: '29STDNV5544L1Z9',
    businessPhone: '+91 98111 22334',
    businessEmail: 'neha@studionova.design',
    upiId: '',
    clientCompany: 'Northstar Labs Inc.',
    clientEmail: 'finance@northstarlabs.io',
    clientCityStateZip: 'San Francisco, CA 94107',
    clientCountry: 'United States',
    invoiceNumber: 'INV-US-019',
    currency: '\$',
    taxPercentage: 0.0,
    discountPercentage: 10.0,
    notes: 'LUT Export of Services without payment of IGST. Wire via Wise.',
    items: [
      {'description': 'Product Design Retainer (Dec)', 'quantity': 1.0, 'price': 2400.0},
      {'description': 'Design System Tokens Audit', 'quantity': 8.0, 'price': 120.0},
    ],
  ),
  DebugInvoiceScenario(
    id: 'long_multipage',
    label: 'Long Invoice (10 Items, MultiPage)',
    subtitle: 'Tests PDF pagination & scrolling',
    businessName: 'Bharat Wholesale Supplies',
    yourName: 'Vikram Singh',
    businessAddress: 'Plot 22, Industrial Area Phase 2',
    companyCityStateZip: 'Pune, MH 411001',
    companyCountry: 'India',
    taxId: '27BHRTS1122M1Z8',
    businessPhone: '+91 97654 32109',
    businessEmail: 'orders@bharatwholesale.in',
    upiId: 'bharatwholesale@sbi',
    clientCompany: 'Metro Supermart Pvt Ltd',
    clientEmail: 'procurement@metrosupermart.in',
    clientCityStateZip: 'Pune, MH 411004',
    clientCountry: 'India',
    invoiceNumber: 'INV-2026-205',
    currency: '₹',
    taxPercentage: 12.0,
    discountPercentage: 2.5,
    notes: 'Delivered via Gate #3. E.&O.E.',
    items: [
      {'description': 'A4 Copier Paper (500 Sheets)', 'quantity': 20.0, 'price': 240.0},
      {'description': 'Gel Pens Box (Blue, 20 pcs)', 'quantity': 10.0, 'price': 180.0},
      {'description': 'Whiteboard Markers (Pack of 4)', 'quantity': 15.0, 'price': 120.0},
      {'description': 'Sticky Notes 3x3 (12 Pads)', 'quantity': 8.0, 'price': 210.0},
      {'description': 'Heavy Duty Stapler', 'quantity': 5.0, 'price': 350.0},
      {'description': 'Lever Arch Files (Pack of 10)', 'quantity': 6.0, 'price': 650.0},
      {'description': 'Packing Tape 2-inch (6 Rolls)', 'quantity': 12.0, 'price': 290.0},
      {'description': 'Thermal Paper Rolls (50 pcs)', 'quantity': 4.0, 'price': 1100.0},
      {'description': 'Desk Organizer Mesh', 'quantity': 7.0, 'price': 420.0},
      {'description': 'Delivery & Handling Charges', 'quantity': 1.0, 'price': 500.0},
    ],
  ),
];

/// Generates 18 realistic sample invoices (with repeat & distinct clients)
/// for testing search, duplicate, client picker, and list scrolling.
Map<String, InvoiceInfo> buildSampleInvoices() {
  final clients = [
    ('Sharma Traders & Co.', 'accounts@sharmatraders.in', 'Mumbai, MH 400001', 'India', '₹', 18.0),
    ('Sharma Traders & Co.', 'accounts@sharmatraders.in', 'Mumbai, MH 400001', 'India', '₹', 18.0),
    ('Sharma Traders & Co.', 'accounts@sharmatraders.in', 'Mumbai, MH 400001', 'India', '₹', 12.0),
    ('Apex Retail Mart', 'billing@apexretail.in', 'Delhi, DL 110001', 'India', '₹', 5.0),
    ('Apex Retail Mart', 'billing@apexretail.in', 'Delhi, DL 110001', 'India', '₹', 5.0),
    ('Northstar Labs Inc.', 'finance@northstarlabs.io', 'San Francisco, CA', 'USA', '\$', 0.0),
    ('Northstar Labs Inc.', 'finance@northstarlabs.io', 'San Francisco, CA', 'USA', '\$', 0.0),
    ('Kiran Electronics', 'kiran@kiranelec.in', 'Ahmedabad, GJ 380001', 'India', '₹', 18.0),
    ('Kiran Electronics', 'kiran@kiranelec.in', 'Ahmedabad, GJ 380001', 'India', '₹', 18.0),
    ('Metro Supermart', 'proc@metrosupermart.in', 'Pune, MH 411001', 'India', '₹', 12.0),
    ('GreenLeaf Organics', 'hello@greenleaf.in', 'Bengaluru, KA 560001', 'India', '₹', 5.0),
    ('BlueSky Logistics', 'ap@bluesky.co.in', 'Chennai, TN 600001', 'India', '₹', 18.0),
    ('PixelCraft Studio', 'pay@pixelcraft.design', 'Hyderabad, TS 500081', 'India', '₹', 18.0),
    ('EuroTech GmbH', 'invoices@eurotech.de', 'Berlin, 10115', 'Germany', '€', 0.0),
    ('Verma Hardware', 'verma.hw@gmail.com', 'Jaipur, RJ 302001', 'India', '₹', 18.0),
    ('Zenith Fitness Club', 'accounts@zenithfit.in', 'Surat, GJ 395007', 'India', '₹', 18.0),
    ('Surya Solar Energy', 'finance@suryasolar.in', 'Nagpur, MH 440001', 'India', '₹', 12.0),
    ('BrightMinds Academy', 'admin@brightminds.edu.in', 'Kochi, KL 682001', 'India', '₹', 0.0),
  ];

  final result = <String, InvoiceInfo>{};
  for (var i = 0; i < clients.length; i++) {
    final c = clients[i];
    final num = 101 + i;
    final day = (i % 28) + 1;
    final date = '2026-11-${day.toString().padLeft(2, '0')}';
    final dueDay = ((i % 20) + 8);
    final dueDate = '2026-12-${dueDay.toString().padLeft(2, '0')}';
    final key = 'INV-$num (${c.$1.split(' ').first})';

    result[key] = InvoiceInfo(
      businessName: 'Apex Tech Solutions Pvt Ltd',
      businessAddress: '402 Business Hub, MG Road',
      clientEmail: c.$2,
      yourName: 'Aarav Mehta',
      companyCityStateZip: 'Bengaluru, KA 560001',
      companyCountry: 'India',
      clientCompany: c.$1,
      clientCityStateZip: c.$3,
      clientCountry: c.$4,
      invoiceNumber: 'INV-$num',
      invoiceDate: date,
      dueDate: dueDate,
      currency: c.$5,
      taxPercentage: c.$6,
      logoPath: null,
      taxId: '29ABCDE1234F1Z5',
    );
  }
  return result;
}
