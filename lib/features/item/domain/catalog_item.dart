/// Reusable item/service catalog entry with HSN/SAC and default GST rate.
class CatalogItem {
  final String id;
  final String name;
  final String hsnSac;
  final String unit;
  final int ratePaise;
  final int gstRateBps;

  const CatalogItem({
    required this.id,
    required this.name,
    this.hsnSac = '',
    this.unit = 'pcs',
    required this.ratePaise,
    this.gstRateBps = 1800,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'hsnSac': hsnSac,
        'unit': unit,
        'ratePaise': ratePaise,
        'gstRateBps': gstRateBps,
      };

  factory CatalogItem.fromJson(Map<String, dynamic> json) => CatalogItem(
        id: json['id'] as String,
        name: json['name'] as String,
        hsnSac: (json['hsnSac'] as String?) ?? '',
        unit: (json['unit'] as String?) ?? 'pcs',
        ratePaise: (json['ratePaise'] as num).toInt(),
        gstRateBps: (json['gstRateBps'] as num?)?.toInt() ?? 1800,
      );
}
