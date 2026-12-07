import 'package:flutter/material.dart';

/// The 5 built-in invoice templates tailored for Indian GST & global billing.
enum InvoiceTemplateType {
  classicGst,
  modernMinimal,
  corporatePro,
  compactRetail,
  creativeBranded,
}

class InvoiceTemplateMeta {
  const InvoiceTemplateMeta({
    required this.type,
    required this.name,
    required this.subtitle,
    required this.badge,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final InvoiceTemplateType type;
  final String name;
  final String subtitle;
  final String badge;
  final Color primaryColor;
  final Color secondaryColor;
}

const List<InvoiceTemplateMeta> kInvoiceTemplates = [
  InvoiceTemplateMeta(
    type: InvoiceTemplateType.classicGst,
    name: 'Classic GST',
    subtitle: 'Formal Indian tax invoice with CGST/SGST & signatory block',
    badge: 'GST Ready',
    primaryColor: Color(0xFF17365D),
    secondaryColor: Color(0xFFF1F5F9),
  ),
  InvoiceTemplateMeta(
    type: InvoiceTemplateType.modernMinimal,
    name: 'Modern Minimal',
    subtitle: 'Teal accent header, clean whitespace & borderless table',
    badge: 'Popular',
    primaryColor: Color(0xFF16A085),
    secondaryColor: Color(0xFFF0FDF9),
  ),
  InvoiceTemplateMeta(
    type: InvoiceTemplateType.corporatePro,
    name: 'Corporate Pro',
    subtitle: 'Enterprise navy banner, structured B2B grid & footer',
    badge: 'B2B',
    primaryColor: Color(0xFF142D4E),
    secondaryColor: Color(0xFFF1F5F9),
  ),
  InvoiceTemplateMeta(
    type: InvoiceTemplateType.compactRetail,
    name: 'Compact Retail',
    subtitle: 'High-density single-page layout for shops & quick billing',
    badge: 'Compact',
    primaryColor: Color(0xFF334155),
    secondaryColor: Color(0xFFF8FAFC),
  ),
  InvoiceTemplateMeta(
    type: InvoiceTemplateType.creativeBranded,
    name: 'Creative Branded',
    subtitle: 'Editorial charcoal & bronze studio strip with modern type',
    badge: 'Studio',
    primaryColor: Color(0xFF18181B),
    secondaryColor: Color(0xFFF4F4F5),
  ),
];

InvoiceTemplateMeta getTemplateMeta(InvoiceTemplateType type) {
  return kInvoiceTemplates.firstWhere(
    (t) => t.type == type,
    orElse: () => kInvoiceTemplates.first,
  );
}
