/// The common currencies' names, as (English, Arabic). The rest have no name
/// and show their code alone.
// shortcut: ~35 hand-written names, not all of ISO 4217; add one here when a
// currency people use turns up without a name.
const _names = {
  'EGP': ('Egyptian Pound', 'جنيه مصري'),
  'USD': ('US Dollar', 'دولار أمريكي'),
  'EUR': ('Euro', 'يورو'),
  'SAR': ('Saudi Riyal', 'ريال سعودي'),
  'AED': ('UAE Dirham', 'درهم إماراتي'),
  'GBP': ('Pound Sterling', 'جنيه إسترليني'),
  'JPY': ('Japanese Yen', 'ين ياباني'),
  'CNY': ('Chinese Yuan', 'يوان صيني'),
  'CHF': ('Swiss Franc', 'فرنك سويسري'),
  'CAD': ('Canadian Dollar', 'دولار كندي'),
  'AUD': ('Australian Dollar', 'دولار أسترالي'),
  'NZD': ('New Zealand Dollar', 'دولار نيوزيلندي'),
  'SEK': ('Swedish Krona', 'كرونة سويدية'),
  'NOK': ('Norwegian Krone', 'كرونة نرويجية'),
  'DKK': ('Danish Krone', 'كرونة دنماركية'),
  'INR': ('Indian Rupee', 'روبية هندية'),
  'RUB': ('Russian Ruble', 'روبل روسي'),
  'TRY': ('Turkish Lira', 'ليرة تركية'),
  'BRL': ('Brazilian Real', 'ريال برازيلي'),
  'MXN': ('Mexican Peso', 'بيزو مكسيكي'),
  'ZAR': ('South African Rand', 'راند جنوب أفريقي'),
  'KRW': ('South Korean Won', 'وون كوري جنوبي'),
  'SGD': ('Singapore Dollar', 'دولار سنغافوري'),
  'HKD': ('Hong Kong Dollar', 'دولار هونغ كونغ'),
  'KWD': ('Kuwaiti Dinar', 'دينار كويتي'),
  'QAR': ('Qatari Riyal', 'ريال قطري'),
  'BHD': ('Bahraini Dinar', 'دينار بحريني'),
  'OMR': ('Omani Rial', 'ريال عماني'),
  'JOD': ('Jordanian Dinar', 'دينار أردني'),
  'LBP': ('Lebanese Pound', 'ليرة لبنانية'),
  'IQD': ('Iraqi Dinar', 'دينار عراقي'),
  'MAD': ('Moroccan Dirham', 'درهم مغربي'),
  'TND': ('Tunisian Dinar', 'دينار تونسي'),
  'DZD': ('Algerian Dinar', 'دينار جزائري'),
  'LYD': ('Libyan Dinar', 'دينار ليبي'),
};

/// [code]'s name in [language] ('ar', otherwise English), or null when it has
/// none.
String? currencyName(String code, String language) {
  final names = _names[code];
  if (names == null) return null;
  return language == 'ar' ? names.$2 : names.$1;
}
