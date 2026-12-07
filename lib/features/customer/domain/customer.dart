/// Reusable customer record for inline creation and autocomplete.
class Customer {
  final String id;
  final String name;
  final String company;
  final String phone;
  final String email;
  final String gstin;
  final String stateCode;
  final String address;

  const Customer({
    required this.id,
    required this.name,
    this.company = '',
    this.phone = '',
    this.email = '',
    this.gstin = '',
    this.stateCode = '27',
    this.address = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'company': company,
        'phone': phone,
        'email': email,
        'gstin': gstin,
        'stateCode': stateCode,
        'address': address,
      };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: json['id'] as String,
        name: json['name'] as String,
        company: (json['company'] as String?) ?? '',
        phone: (json['phone'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        gstin: (json['gstin'] as String?) ?? '',
        stateCode: (json['stateCode'] as String?) ?? '27',
        address: (json['address'] as String?) ?? '',
      );
}
