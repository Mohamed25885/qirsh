/// The words that suggest a built-in Category, in English and Arabic, keyed
/// by the Category's built-in key (ADR 0021). A word belongs to one Category
/// only. `other` has none: it is where an unknown word falls back to.
// shortcut: a few dozen words per Category, written by hand, until real use
// shows which are missing. The user's own corrections come first anyway.
const quickEntryKeywords = <String, List<String>>{
  'food': [
    'coffee', 'tea', 'lunch', 'dinner', 'breakfast', 'restaurant', 'cafe',
    'pizza', 'burger', 'pho', 'noodles', 'sandwich', 'snack', 'juice', 'beer',
    'drink', 'food', 'meal', //
    'قهوة', 'شاي', 'غداء', 'عشاء', 'فطار', 'فطور', 'مطعم', 'كافيه', 'بيتزا',
    'برجر', 'ساندويتش', 'سندوتش', 'عصير', 'اكل', 'أكل', 'وجبة',
  ],
  'groceries': [
    'groceries', 'grocery', 'supermarket', 'market', 'vegetables', 'fruit',
    'milk', 'bread', //
    'بقالة', 'سوبرماركت', 'ماركت', 'خضار', 'فاكهة', 'فواكه', 'لبن', 'حليب',
    'عيش',
  ],
  'transport': [
    'taxi', 'uber', 'grab', 'careem', 'bus', 'metro', 'train', 'fuel', 'gas',
    'petrol', 'parking', 'toll', 'ride', //
    'تاكسي', 'اوبر', 'أوبر', 'كريم', 'مواصلات', 'بنزين', 'مترو', 'اتوبيس',
    'أتوبيس', 'قطار', 'موقف',
  ],
  'lodging': [
    'hotel', 'hostel', 'airbnb', 'stay', 'room', //
    'فندق', 'سكن', 'غرفة',
  ],
  'shopping': [
    'clothes', 'shoes', 'shirt', 'shopping', 'amazon', 'mall', //
    'ملابس', 'هدوم', 'حذاء', 'تسوق', 'مول',
  ],
  'bills_utilities': [
    'electricity', 'bill', 'internet', 'wifi', 'rent', 'subscription',
    'utilities', //
    'كهرباء', 'فاتورة', 'انترنت', 'إنترنت', 'ايجار', 'إيجار', 'اشتراك', 'رصيد',
  ],
  'health': [
    'pharmacy', 'doctor', 'medicine', 'hospital', 'dentist', 'clinic', //
    'صيدلية', 'دكتور', 'دواء', 'مستشفى', 'عيادة', 'علاج',
  ],
  'entertainment': [
    'cinema', 'movie', 'netflix', 'spotify', 'game', 'concert', //
    'سينما', 'فيلم', 'نتفلكس', 'لعبة', 'العاب', 'ألعاب',
  ],
  'travel_activities': [
    'tour', 'ticket', 'museum', 'excursion', 'flight', 'diving', //
    'رحلة', 'تذكرة', 'متحف', 'جولة', 'طيران',
  ],
  'fees': [
    'fee', 'fees', 'atm', 'commission', 'charge', //
    'رسوم', 'عمولة', 'مصاريف',
  ],
  'gifts': [
    'gift', 'gifts', 'present', 'donation', 'charity', //
    'هدية', 'هدايا', 'صدقة', 'تبرع',
  ],
};
