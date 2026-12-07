/// Official Indian GST State & Union Territory codes (first 2 digits of GSTIN).
class GstStateCodes {
  GstStateCodes._();

  static const Map<String, String> codeToState = {
    '01': 'Jammu and Kashmir',
    '02': 'Himachal Pradesh',
    '03': 'Punjab',
    '04': 'Chandigarh',
    '05': 'Uttarakhand',
    '06': 'Haryana',
    '07': 'Delhi',
    '08': 'Rajasthan',
    '09': 'Uttar Pradesh',
    '10': 'Bihar',
    '11': 'Sikkim',
    '12': 'Arunachal Pradesh',
    '13': 'Nagaland',
    '14': 'Manipur',
    '15': 'Mizoram',
    '16': 'Tripura',
    '17': 'Meghalaya',
    '18': 'Assam',
    '19': 'West Bengal',
    '20': 'Jharkhand',
    '21': 'Odisha',
    '22': 'Chhattisgarh',
    '23': 'Madhya Pradesh',
    '24': 'Gujarat',
    '26': 'Dadra and Nagar Haveli and Daman and Diu',
    '27': 'Maharashtra',
    '29': 'Karnataka',
    '30': 'Goa',
    '31': 'Lakshadweep',
    '32': 'Kerala',
    '33': 'Tamil Nadu',
    '34': 'Puducherry',
    '35': 'Andaman and Nicobar Islands',
    '36': 'Telangana',
    '37': 'Andhra Pradesh',
    '38': 'Ladakh',
    '97': 'Other Territory',
  };

  /// Returns the state name for a 2-digit GST state code, or null if unknown.
  static String? stateName(String code) => codeToState[code.trim()];

  /// Derives the 2-digit state code from a GSTIN (first 2 characters), or null.
  static String? stateCodeFromGstin(String gstin) {
    final normalized = gstin.trim().toUpperCase();
    if (normalized.length < 2) return null;
    final code = normalized.substring(0, 2);
    return codeToState.containsKey(code) ? code : null;
  }

  /// Derives the state name from a GSTIN, or null if invalid/unknown.
  static String? stateNameFromGstin(String gstin) {
    final code = stateCodeFromGstin(gstin);
    return code == null ? null : codeToState[code];
  }
}
