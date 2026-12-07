/// Indian currency formatting (12,34,567.00) and Amount in Words (English & Hindi).
class IndianNumberFormat {
  IndianNumberFormat._();

  /// Formats integer [paise] using Indian numbering system (e.g. `₹12,34,567.00`).
  static String formatPaise(int paise, {String symbol = '₹'}) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remPaise = absPaise % 100;

    final rupeesStr = _groupIndian(rupees.toString());
    final paiseStr = remPaise.toString().padLeft(2, '0');
    final sign = isNegative ? '-' : '';
    return '$sign$symbol$rupeesStr.$paiseStr';
  }

  static String _groupIndian(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final buffer = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) {
        buffer.write(',');
      }
      buffer.write(rest[i]);
    }
    return '${buffer.toString()},$lastThree';
  }

  /// Converts [paise] to Indian English words (e.g. `One Lakh Twenty Three Rupees Only`).
  static String paiseToEnglishWords(int paise) {
    if (paise == 0) return 'Zero Rupees Only';
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remPaise = absPaise % 100;
    final prefix = paise < 0 ? 'Minus ' : '';

    final parts = <String>[];
    if (rupees > 0) {
      parts.add('${_intToEnglish(rupees)} ${rupees == 1 ? 'Rupee' : 'Rupees'}');
    }
    if (remPaise > 0) {
      parts.add('${_intToEnglish(remPaise)} ${remPaise == 1 ? 'Paise' : 'Paise'}');
    }
    return '$prefix${parts.join(' and ')} Only';
  }

  /// Converts [paise] to Hindi words in Devanagari (e.g. `एक लाख रुपये मात्र`).
  static String paiseToHindiWords(int paise) {
    if (paise == 0) return 'शून्य रुपये मात्र';
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remPaise = absPaise % 100;
    final prefix = paise < 0 ? 'ऋण ' : '';

    final parts = <String>[];
    if (rupees > 0) {
      parts.add('${_intToHindi(rupees)} रुपये');
    }
    if (remPaise > 0) {
      parts.add('${_intToHindi(remPaise)} पैसे');
    }
    return '$prefix${parts.join(' और ')} मात्र';
  }

  static const List<String> _enUnits = [
    '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
    'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
    'Seventeen', 'Eighteen', 'Nineteen',
  ];

  static const List<String> _enTens = [
    '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety',
  ];

  static String _twoDigitsEn(int n) {
    if (n < 20) return _enUnits[n];
    final t = _enTens[n ~/ 10];
    final u = _enUnits[n % 10];
    return u.isEmpty ? t : '$t $u';
  }

  static String _threeDigitsEn(int n) {
    final h = n ~/ 100;
    final rem = n % 100;
    if (h == 0) return _twoDigitsEn(rem);
    if (rem == 0) return '${_enUnits[h]} Hundred';
    return '${_enUnits[h]} Hundred ${_twoDigitsEn(rem)}';
  }

  static String _intToEnglish(int n) {
    if (n == 0) return 'Zero';
    final parts = <String>[];

    final crore = n ~/ 10000000;
    n %= 10000000;
    if (crore > 0) parts.add('${_intToEnglish(crore)} Crore');

    final lakh = n ~/ 100000;
    n %= 100000;
    if (lakh > 0) parts.add('${_twoDigitsEn(lakh)} Lakh');

    final thousand = n ~/ 1000;
    n %= 1000;
    if (thousand > 0) parts.add('${_twoDigitsEn(thousand)} Thousand');

    if (n > 0) parts.add(_threeDigitsEn(n));
    return parts.join(' ');
  }

  static const List<String> _hi0To99 = [
    'शून्य', 'एक', 'दो', 'तीन', 'चार', 'पाँच', 'छह', 'सात', 'आठ', 'नौ',
    'दस', 'ग्यारह', 'बारह', 'तेरह', 'चौदह', 'पंद्रह', 'सोलह', 'सत्रह', 'अठारह', 'उन्नीस',
    'बीस', 'इक्कीस', 'बाईस', 'तेईस', 'चौबीस', 'पच्चीस', 'छब्बीस', 'सत्ताईस', 'अट्ठाईस', 'उनतीस',
    'तीस', 'इकतीस', 'बत्तीस', 'तैंतीस', 'चौंतीस', 'पैंतीस', 'छत्तीस', 'सैंतीस', 'अड़तीस', 'उनतालीस',
    'चालीस', 'इकतालीस', 'बयालीस', 'तैंतालीस', 'चवालीस', 'पैंतालीस', 'छियालीस', 'सैंतालीस', 'अड़तालीस', 'उनचास',
    'पचास', 'इक्यावन', 'बावन', 'तिरेपन', 'चौवन', 'पचपन', 'छप्पन', 'सत्तावन', 'अट्ठावन', 'उनसठ',
    'साठ', 'इकसठ', 'बासठ', 'तिरेसठ', 'चौंसठ', 'पैंसठ', 'छियासठ', 'सड़सठ', 'अड़सठ', 'उनहत्तर',
    'सत्तर', 'इकहत्तर', 'बहत्तर', 'तिहत्तर', 'चौहत्तर', 'पचहत्तर', 'छिहत्तर', 'सतहत्तर', 'अठहत्तर', 'उनासी',
    'अस्सी', 'इक्यासी', 'बयासी', 'तिरासी', 'चौरासी', 'पचासी', 'छियासी', 'सत्तासी', 'अट्ठासी', 'नवासी',
    'नब्बे', 'इक्यानबे', 'बानबे', 'तिरानबे', 'चौरानबे', 'पचानबे', 'छियानबे', 'सत्तानबे', 'अट्ठानबे', 'निन्यानबे',
  ];

  static String _intToHindi(int n) {
    if (n < 100) return _hi0To99[n];
    final parts = <String>[];

    final crore = n ~/ 10000000;
    n %= 10000000;
    if (crore > 0) parts.add('${_intToHindi(crore)} करोड़');

    final lakh = n ~/ 100000;
    n %= 100000;
    if (lakh > 0) parts.add('${_hi0To99[lakh]} लाख');

    final thousand = n ~/ 1000;
    n %= 1000;
    if (thousand > 0) parts.add('${_hi0To99[thousand]} हज़ार');

    final hundred = n ~/ 100;
    n %= 100;
    if (hundred > 0) parts.add('${_hi0To99[hundred]} सौ');

    if (n > 0) parts.add(_hi0To99[n]);
    return parts.join(' ');
  }
}
