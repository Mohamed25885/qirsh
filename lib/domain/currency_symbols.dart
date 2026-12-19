/// The common currencies' symbols. A currency with no symbol here, or whose
/// symbol would be its own code, shows the code alone.
// shortcut: ~25 hand-written symbols, not all of ISO 4217; add one when a
// currency people use turns up without one.
const currencySymbols = {
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
  'JPY': '¥',
  'CNY': 'CN¥',
  'INR': '₹',
  'RUB': '₽',
  'TRY': '₺',
  'BRL': r'R$',
  'KRW': '₩',
  'CAD': r'CA$',
  'AUD': r'A$',
  'NZD': r'NZ$',
  'MXN': r'MX$',
  'HKD': r'HK$',
  'SGD': r'S$',
  'CHF': 'Fr.',
  'VND': '₫',
  'THB': '฿',
  'PHP': '₱',
  'ILS': '₪',
  'NGN': '₦',
  'SAR': '﷼',
  'AED': 'د.إ',
  'QAR': '﷼',
};

/// [code]'s symbol, or null when it has none to show.
String? currencySymbol(String code) => currencySymbols[code];
