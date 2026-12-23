/// The day of the week (as [DateTime.monday] and so on) that a week starts on
/// in [country], as Unicode's CLDR says; Monday when it isn't known.
int firstWeekdayOf(String? country) {
  final code = country?.toUpperCase();
  if (_saturday.contains(code)) return DateTime.saturday;
  if (_sunday.contains(code)) return DateTime.sunday;
  return code == 'MV' ? DateTime.friday : DateTime.monday;
}

final _saturday = 'AF BH DJ DZ EG IQ IR JO KW LY OM QA SD SY'.split(' ');
final _sunday =
    ('AG AS BD BR BS BT BW BZ CA CO DM DO ET GT GU HK HN ID IL IN JM JP KE KH '
            'KR LA MH MM MO MT MX MZ NI NP PA PE PH PK PR PT PY SA SG SV TH TT '
            'TW UM US VE VI WS YE ZA ZW')
        .split(' ');
