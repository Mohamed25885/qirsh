// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _defaultCurrencyMeta = const VerificationMeta(
    'defaultCurrency',
  );
  @override
  late final GeneratedColumn<String> defaultCurrency = GeneratedColumn<String>(
    'default_currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayCurrencyMeta = const VerificationMeta(
    'displayCurrency',
  );
  @override
  late final GeneratedColumn<String> displayCurrency = GeneratedColumn<String>(
    'display_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locationBasedCurrencyMeta =
      const VerificationMeta('locationBasedCurrency');
  @override
  late final GeneratedColumn<bool> locationBasedCurrency =
      GeneratedColumn<bool>(
        'location_based_currency',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("location_based_currency" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    defaultCurrency,
    displayCurrency,
    locationBasedCurrency,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('default_currency')) {
      context.handle(
        _defaultCurrencyMeta,
        defaultCurrency.isAcceptableOrUnknown(
          data['default_currency']!,
          _defaultCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultCurrencyMeta);
    }
    if (data.containsKey('display_currency')) {
      context.handle(
        _displayCurrencyMeta,
        displayCurrency.isAcceptableOrUnknown(
          data['display_currency']!,
          _displayCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('location_based_currency')) {
      context.handle(
        _locationBasedCurrencyMeta,
        locationBasedCurrency.isAcceptableOrUnknown(
          data['location_based_currency']!,
          _locationBasedCurrencyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      defaultCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_currency'],
      )!,
      displayCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_currency'],
      ),
      locationBasedCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}location_based_currency'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String id;
  final String hlc;
  final bool deleted;
  final String defaultCurrency;

  /// The optional second currency shown next to totals at the latest rate.
  final String? displayCurrency;

  /// Whether to suggest the currency of the country the phone's network is
  /// in (ADR 0012). A Money setting, so it syncs (ADR 0011); #21 uses it.
  final bool locationBasedCurrency;
  const AppSetting({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.defaultCurrency,
    this.displayCurrency,
    required this.locationBasedCurrency,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['default_currency'] = Variable<String>(defaultCurrency);
    if (!nullToAbsent || displayCurrency != null) {
      map['display_currency'] = Variable<String>(displayCurrency);
    }
    map['location_based_currency'] = Variable<bool>(locationBasedCurrency);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      defaultCurrency: Value(defaultCurrency),
      displayCurrency: displayCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(displayCurrency),
      locationBasedCurrency: Value(locationBasedCurrency),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      defaultCurrency: serializer.fromJson<String>(json['defaultCurrency']),
      displayCurrency: serializer.fromJson<String?>(json['displayCurrency']),
      locationBasedCurrency: serializer.fromJson<bool>(
        json['locationBasedCurrency'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'defaultCurrency': serializer.toJson<String>(defaultCurrency),
      'displayCurrency': serializer.toJson<String?>(displayCurrency),
      'locationBasedCurrency': serializer.toJson<bool>(locationBasedCurrency),
    };
  }

  AppSetting copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? defaultCurrency,
    Value<String?> displayCurrency = const Value.absent(),
    bool? locationBasedCurrency,
  }) => AppSetting(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    defaultCurrency: defaultCurrency ?? this.defaultCurrency,
    displayCurrency: displayCurrency.present
        ? displayCurrency.value
        : this.displayCurrency,
    locationBasedCurrency: locationBasedCurrency ?? this.locationBasedCurrency,
  );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      defaultCurrency: data.defaultCurrency.present
          ? data.defaultCurrency.value
          : this.defaultCurrency,
      displayCurrency: data.displayCurrency.present
          ? data.displayCurrency.value
          : this.displayCurrency,
      locationBasedCurrency: data.locationBasedCurrency.present
          ? data.locationBasedCurrency.value
          : this.locationBasedCurrency,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('defaultCurrency: $defaultCurrency, ')
          ..write('displayCurrency: $displayCurrency, ')
          ..write('locationBasedCurrency: $locationBasedCurrency')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hlc,
    deleted,
    defaultCurrency,
    displayCurrency,
    locationBasedCurrency,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.defaultCurrency == this.defaultCurrency &&
          other.displayCurrency == this.displayCurrency &&
          other.locationBasedCurrency == this.locationBasedCurrency);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> defaultCurrency;
  final Value<String?> displayCurrency;
  final Value<bool> locationBasedCurrency;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.defaultCurrency = const Value.absent(),
    this.displayCurrency = const Value.absent(),
    this.locationBasedCurrency = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String defaultCurrency,
    this.displayCurrency = const Value.absent(),
    this.locationBasedCurrency = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       defaultCurrency = Value(defaultCurrency);
  static Insertable<AppSetting> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? defaultCurrency,
    Expression<String>? displayCurrency,
    Expression<bool>? locationBasedCurrency,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (defaultCurrency != null) 'default_currency': defaultCurrency,
      if (displayCurrency != null) 'display_currency': displayCurrency,
      if (locationBasedCurrency != null)
        'location_based_currency': locationBasedCurrency,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? defaultCurrency,
    Value<String?>? displayCurrency,
    Value<bool>? locationBasedCurrency,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      displayCurrency: displayCurrency ?? this.displayCurrency,
      locationBasedCurrency:
          locationBasedCurrency ?? this.locationBasedCurrency,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (defaultCurrency.present) {
      map['default_currency'] = Variable<String>(defaultCurrency.value);
    }
    if (displayCurrency.present) {
      map['display_currency'] = Variable<String>(displayCurrency.value);
    }
    if (locationBasedCurrency.present) {
      map['location_based_currency'] = Variable<bool>(
        locationBasedCurrency.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('defaultCurrency: $defaultCurrency, ')
          ..write('displayCurrency: $displayCurrency, ')
          ..write('locationBasedCurrency: $locationBasedCurrency, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts with TableInfo<$AccountsTable, Account> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<AccountType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AccountType>($AccountsTable.$convertertype);
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openingBalanceMeta = const VerificationMeta(
    'openingBalance',
  );
  @override
  late final GeneratedColumn<int> openingBalance = GeneratedColumn<int>(
    'opening_balance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _creditLimitMeta = const VerificationMeta(
    'creditLimit',
  );
  @override
  late final GeneratedColumn<int> creditLimit = GeneratedColumn<int>(
    'credit_limit',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statementDayMeta = const VerificationMeta(
    'statementDay',
  );
  @override
  late final GeneratedColumn<int> statementDay = GeneratedColumn<int>(
    'statement_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  @override
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    type,
    currency,
    name,
    openingBalance,
    creditLimit,
    statementDay,
    dueDay,
    last4,
    isDefault,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Account> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('opening_balance')) {
      context.handle(
        _openingBalanceMeta,
        openingBalance.isAcceptableOrUnknown(
          data['opening_balance']!,
          _openingBalanceMeta,
        ),
      );
    }
    if (data.containsKey('credit_limit')) {
      context.handle(
        _creditLimitMeta,
        creditLimit.isAcceptableOrUnknown(
          data['credit_limit']!,
          _creditLimitMeta,
        ),
      );
    }
    if (data.containsKey('statement_day')) {
      context.handle(
        _statementDayMeta,
        statementDay.isAcceptableOrUnknown(
          data['statement_day']!,
          _statementDayMeta,
        ),
      );
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    }
    if (data.containsKey('last4')) {
      context.handle(
        _last4Meta,
        last4.isAcceptableOrUnknown(data['last4']!, _last4Meta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Account map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Account(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      type: $AccountsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      openingBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_balance'],
      )!,
      creditLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_limit'],
      ),
      statementDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}statement_day'],
      ),
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day'],
      ),
      last4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last4'],
      ),
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AccountType, String, String> $convertertype =
      const EnumNameConverter<AccountType>(AccountType.values);
}

class Account extends DataClass implements Insertable<Account> {
  final String id;
  final String hlc;
  final bool deleted;
  final AccountType type;
  final String currency;

  /// What the user called it. Null for a Cash Wallet, whose name comes from
  /// the translations.
  final String? name;

  /// What the Account held when the user started tracking it, in the
  /// currency's smallest unit. It counts toward the balance, but is not an
  /// Entry (ADR 0015).
  final int openingBalance;

  /// Credit Card only: the limit, in the currency's smallest unit.
  final int? creditLimit;

  /// Credit Card only: Statement Day and Due Day, 1 to 31.
  final int? statementDay;
  final int? dueDay;

  /// Credit Card only, optional: the last 4 digits of its number, shown on
  /// the card preview (ADR 0015).
  final String? last4;

  /// True for the one default Cash Wallet of its currency (ADR 0036). `cash`
  /// quick entry, auto-create and the Default Currency change use it. Always
  /// false for a Bank Account or a Credit Card.
  final bool isDefault;
  const Account({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.type,
    required this.currency,
    this.name,
    required this.openingBalance,
    this.creditLimit,
    this.statementDay,
    this.dueDay,
    this.last4,
    required this.isDefault,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    {
      map['type'] = Variable<String>($AccountsTable.$convertertype.toSql(type));
    }
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['opening_balance'] = Variable<int>(openingBalance);
    if (!nullToAbsent || creditLimit != null) {
      map['credit_limit'] = Variable<int>(creditLimit);
    }
    if (!nullToAbsent || statementDay != null) {
      map['statement_day'] = Variable<int>(statementDay);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<int>(dueDay);
    }
    if (!nullToAbsent || last4 != null) {
      map['last4'] = Variable<String>(last4);
    }
    map['is_default'] = Variable<bool>(isDefault);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      type: Value(type),
      currency: Value(currency),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      openingBalance: Value(openingBalance),
      creditLimit: creditLimit == null && nullToAbsent
          ? const Value.absent()
          : Value(creditLimit),
      statementDay: statementDay == null && nullToAbsent
          ? const Value.absent()
          : Value(statementDay),
      dueDay: dueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDay),
      last4: last4 == null && nullToAbsent
          ? const Value.absent()
          : Value(last4),
      isDefault: Value(isDefault),
    );
  }

  factory Account.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Account(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      type: $AccountsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      currency: serializer.fromJson<String>(json['currency']),
      name: serializer.fromJson<String?>(json['name']),
      openingBalance: serializer.fromJson<int>(json['openingBalance']),
      creditLimit: serializer.fromJson<int?>(json['creditLimit']),
      statementDay: serializer.fromJson<int?>(json['statementDay']),
      dueDay: serializer.fromJson<int?>(json['dueDay']),
      last4: serializer.fromJson<String?>(json['last4']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'type': serializer.toJson<String>(
        $AccountsTable.$convertertype.toJson(type),
      ),
      'currency': serializer.toJson<String>(currency),
      'name': serializer.toJson<String?>(name),
      'openingBalance': serializer.toJson<int>(openingBalance),
      'creditLimit': serializer.toJson<int?>(creditLimit),
      'statementDay': serializer.toJson<int?>(statementDay),
      'dueDay': serializer.toJson<int?>(dueDay),
      'last4': serializer.toJson<String?>(last4),
      'isDefault': serializer.toJson<bool>(isDefault),
    };
  }

  Account copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    AccountType? type,
    String? currency,
    Value<String?> name = const Value.absent(),
    int? openingBalance,
    Value<int?> creditLimit = const Value.absent(),
    Value<int?> statementDay = const Value.absent(),
    Value<int?> dueDay = const Value.absent(),
    Value<String?> last4 = const Value.absent(),
    bool? isDefault,
  }) => Account(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    type: type ?? this.type,
    currency: currency ?? this.currency,
    name: name.present ? name.value : this.name,
    openingBalance: openingBalance ?? this.openingBalance,
    creditLimit: creditLimit.present ? creditLimit.value : this.creditLimit,
    statementDay: statementDay.present ? statementDay.value : this.statementDay,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    last4: last4.present ? last4.value : this.last4,
    isDefault: isDefault ?? this.isDefault,
  );
  Account copyWithCompanion(AccountsCompanion data) {
    return Account(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      type: data.type.present ? data.type.value : this.type,
      currency: data.currency.present ? data.currency.value : this.currency,
      name: data.name.present ? data.name.value : this.name,
      openingBalance: data.openingBalance.present
          ? data.openingBalance.value
          : this.openingBalance,
      creditLimit: data.creditLimit.present
          ? data.creditLimit.value
          : this.creditLimit,
      statementDay: data.statementDay.present
          ? data.statementDay.value
          : this.statementDay,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      last4: data.last4.present ? data.last4.value : this.last4,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Account(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('name: $name, ')
          ..write('openingBalance: $openingBalance, ')
          ..write('creditLimit: $creditLimit, ')
          ..write('statementDay: $statementDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('last4: $last4, ')
          ..write('isDefault: $isDefault')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hlc,
    deleted,
    type,
    currency,
    name,
    openingBalance,
    creditLimit,
    statementDay,
    dueDay,
    last4,
    isDefault,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.type == this.type &&
          other.currency == this.currency &&
          other.name == this.name &&
          other.openingBalance == this.openingBalance &&
          other.creditLimit == this.creditLimit &&
          other.statementDay == this.statementDay &&
          other.dueDay == this.dueDay &&
          other.last4 == this.last4 &&
          other.isDefault == this.isDefault);
}

class AccountsCompanion extends UpdateCompanion<Account> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<AccountType> type;
  final Value<String> currency;
  final Value<String?> name;
  final Value<int> openingBalance;
  final Value<int?> creditLimit;
  final Value<int?> statementDay;
  final Value<int?> dueDay;
  final Value<String?> last4;
  final Value<bool> isDefault;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.type = const Value.absent(),
    this.currency = const Value.absent(),
    this.name = const Value.absent(),
    this.openingBalance = const Value.absent(),
    this.creditLimit = const Value.absent(),
    this.statementDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.last4 = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required AccountType type,
    required String currency,
    this.name = const Value.absent(),
    this.openingBalance = const Value.absent(),
    this.creditLimit = const Value.absent(),
    this.statementDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.last4 = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       type = Value(type),
       currency = Value(currency);
  static Insertable<Account> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? type,
    Expression<String>? currency,
    Expression<String>? name,
    Expression<int>? openingBalance,
    Expression<int>? creditLimit,
    Expression<int>? statementDay,
    Expression<int>? dueDay,
    Expression<String>? last4,
    Expression<bool>? isDefault,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (type != null) 'type': type,
      if (currency != null) 'currency': currency,
      if (name != null) 'name': name,
      if (openingBalance != null) 'opening_balance': openingBalance,
      if (creditLimit != null) 'credit_limit': creditLimit,
      if (statementDay != null) 'statement_day': statementDay,
      if (dueDay != null) 'due_day': dueDay,
      if (last4 != null) 'last4': last4,
      if (isDefault != null) 'is_default': isDefault,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<AccountType>? type,
    Value<String>? currency,
    Value<String?>? name,
    Value<int>? openingBalance,
    Value<int?>? creditLimit,
    Value<int?>? statementDay,
    Value<int?>? dueDay,
    Value<String?>? last4,
    Value<bool>? isDefault,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      name: name ?? this.name,
      openingBalance: openingBalance ?? this.openingBalance,
      creditLimit: creditLimit ?? this.creditLimit,
      statementDay: statementDay ?? this.statementDay,
      dueDay: dueDay ?? this.dueDay,
      last4: last4 ?? this.last4,
      isDefault: isDefault ?? this.isDefault,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $AccountsTable.$convertertype.toSql(type.value),
      );
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (openingBalance.present) {
      map['opening_balance'] = Variable<int>(openingBalance.value);
    }
    if (creditLimit.present) {
      map['credit_limit'] = Variable<int>(creditLimit.value);
    }
    if (statementDay.present) {
      map['statement_day'] = Variable<int>(statementDay.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('name: $name, ')
          ..write('openingBalance: $openingBalance, ')
          ..write('creditLimit: $creditLimit, ')
          ..write('statementDay: $statementDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('last4: $last4, ')
          ..write('isDefault: $isDefault, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MonthlyBudgetsTable extends MonthlyBudgets
    with TableInfo<$MonthlyBudgetsTable, MonthlyBudget> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonthlyBudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<String> month = GeneratedColumn<String>(
    'month',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    month,
    amount,
    currency,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'monthly_budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonthlyBudget> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    } else if (isInserting) {
      context.missing(_monthMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MonthlyBudget map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonthlyBudget(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}month'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
    );
  }

  @override
  $MonthlyBudgetsTable createAlias(String alias) {
    return $MonthlyBudgetsTable(attachedDatabase, alias);
  }
}

class MonthlyBudget extends DataClass implements Insertable<MonthlyBudget> {
  final String id;
  final String hlc;
  final bool deleted;
  final String month;
  final int amount;
  final String currency;
  const MonthlyBudget({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.month,
    required this.amount,
    required this.currency,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['month'] = Variable<String>(month);
    map['amount'] = Variable<int>(amount);
    map['currency'] = Variable<String>(currency);
    return map;
  }

  MonthlyBudgetsCompanion toCompanion(bool nullToAbsent) {
    return MonthlyBudgetsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      month: Value(month),
      amount: Value(amount),
      currency: Value(currency),
    );
  }

  factory MonthlyBudget.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonthlyBudget(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      month: serializer.fromJson<String>(json['month']),
      amount: serializer.fromJson<int>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'month': serializer.toJson<String>(month),
      'amount': serializer.toJson<int>(amount),
      'currency': serializer.toJson<String>(currency),
    };
  }

  MonthlyBudget copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? month,
    int? amount,
    String? currency,
  }) => MonthlyBudget(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    month: month ?? this.month,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
  );
  MonthlyBudget copyWithCompanion(MonthlyBudgetsCompanion data) {
    return MonthlyBudget(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      month: data.month.present ? data.month.value : this.month,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonthlyBudget(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('month: $month, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, deleted, month, amount, currency);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthlyBudget &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.month == this.month &&
          other.amount == this.amount &&
          other.currency == this.currency);
}

class MonthlyBudgetsCompanion extends UpdateCompanion<MonthlyBudget> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> month;
  final Value<int> amount;
  final Value<String> currency;
  final Value<int> rowid;
  const MonthlyBudgetsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.month = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MonthlyBudgetsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String month,
    required int amount,
    required String currency,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       month = Value(month),
       amount = Value(amount),
       currency = Value(currency);
  static Insertable<MonthlyBudget> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? month,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (month != null) 'month': month,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MonthlyBudgetsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? month,
    Value<int>? amount,
    Value<String>? currency,
    Value<int>? rowid,
  }) {
    return MonthlyBudgetsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      month: month ?? this.month,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (month.present) {
      map['month'] = Variable<String>(month.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonthlyBudgetsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('month: $month, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LimitsTable extends Limits with TableInfo<$LimitsTable, Limit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LimitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<LimitKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LimitKind>($LimitsTable.$converterkind);
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    kind,
    targetId,
    amount,
    currency,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'limits';
  @override
  VerificationContext validateIntegrity(
    Insertable<Limit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Limit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Limit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      kind: $LimitsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
    );
  }

  @override
  $LimitsTable createAlias(String alias) {
    return $LimitsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<LimitKind, String, String> $converterkind =
      const EnumNameConverter<LimitKind>(LimitKind.values);
}

class Limit extends DataClass implements Insertable<Limit> {
  final String id;
  final String hlc;
  final bool deleted;
  final LimitKind kind;
  final String targetId;
  final int amount;
  final String currency;
  const Limit({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.kind,
    required this.targetId,
    required this.amount,
    required this.currency,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    {
      map['kind'] = Variable<String>($LimitsTable.$converterkind.toSql(kind));
    }
    map['target_id'] = Variable<String>(targetId);
    map['amount'] = Variable<int>(amount);
    map['currency'] = Variable<String>(currency);
    return map;
  }

  LimitsCompanion toCompanion(bool nullToAbsent) {
    return LimitsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      kind: Value(kind),
      targetId: Value(targetId),
      amount: Value(amount),
      currency: Value(currency),
    );
  }

  factory Limit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Limit(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      kind: $LimitsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      targetId: serializer.fromJson<String>(json['targetId']),
      amount: serializer.fromJson<int>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'kind': serializer.toJson<String>(
        $LimitsTable.$converterkind.toJson(kind),
      ),
      'targetId': serializer.toJson<String>(targetId),
      'amount': serializer.toJson<int>(amount),
      'currency': serializer.toJson<String>(currency),
    };
  }

  Limit copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    LimitKind? kind,
    String? targetId,
    int? amount,
    String? currency,
  }) => Limit(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    kind: kind ?? this.kind,
    targetId: targetId ?? this.targetId,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
  );
  Limit copyWithCompanion(LimitsCompanion data) {
    return Limit(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      kind: data.kind.present ? data.kind.value : this.kind,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Limit(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('kind: $kind, ')
          ..write('targetId: $targetId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, hlc, deleted, kind, targetId, amount, currency);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Limit &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.kind == this.kind &&
          other.targetId == this.targetId &&
          other.amount == this.amount &&
          other.currency == this.currency);
}

class LimitsCompanion extends UpdateCompanion<Limit> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<LimitKind> kind;
  final Value<String> targetId;
  final Value<int> amount;
  final Value<String> currency;
  final Value<int> rowid;
  const LimitsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.kind = const Value.absent(),
    this.targetId = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LimitsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required LimitKind kind,
    required String targetId,
    required int amount,
    required String currency,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       kind = Value(kind),
       targetId = Value(targetId),
       amount = Value(amount),
       currency = Value(currency);
  static Insertable<Limit> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? kind,
    Expression<String>? targetId,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (kind != null) 'kind': kind,
      if (targetId != null) 'target_id': targetId,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LimitsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<LimitKind>? kind,
    Value<String>? targetId,
    Value<int>? amount,
    Value<String>? currency,
    Value<int>? rowid,
  }) {
    return LimitsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      kind: kind ?? this.kind,
      targetId: targetId ?? this.targetId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $LimitsTable.$converterkind.toSql(kind.value),
      );
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LimitsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('kind: $kind, ')
          ..write('targetId: $targetId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TripsTable extends Trips with TableInfo<$TripsTable, TripRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TripsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<String> endDate = GeneratedColumn<String>(
    'end_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyAmountMeta = const VerificationMeta(
    'dailyAmount',
  );
  @override
  late final GeneratedColumn<int> dailyAmount = GeneratedColumn<int>(
    'daily_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currenciesMeta = const VerificationMeta(
    'currencies',
  );
  @override
  late final GeneratedColumn<String> currencies = GeneratedColumn<String>(
    'currencies',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedOnMeta = const VerificationMeta(
    'endedOn',
  );
  @override
  late final GeneratedColumn<String> endedOn = GeneratedColumn<String>(
    'ended_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    name,
    startDate,
    endDate,
    amount,
    dailyAmount,
    currency,
    currencies,
    endedOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trips';
  @override
  VerificationContext validateIntegrity(
    Insertable<TripRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('daily_amount')) {
      context.handle(
        _dailyAmountMeta,
        dailyAmount.isAcceptableOrUnknown(
          data['daily_amount']!,
          _dailyAmountMeta,
        ),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('currencies')) {
      context.handle(
        _currenciesMeta,
        currencies.isAcceptableOrUnknown(data['currencies']!, _currenciesMeta),
      );
    } else if (isInserting) {
      context.missing(_currenciesMeta);
    }
    if (data.containsKey('ended_on')) {
      context.handle(
        _endedOnMeta,
        endedOn.isAcceptableOrUnknown(data['ended_on']!, _endedOnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TripRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TripRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_date'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      ),
      dailyAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_amount'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      currencies: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currencies'],
      )!,
      endedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ended_on'],
      ),
    );
  }

  @override
  $TripsTable createAlias(String alias) {
    return $TripsTable(attachedDatabase, alias);
  }
}

class TripRow extends DataClass implements Insertable<TripRow> {
  final String id;
  final String hlc;
  final bool deleted;
  final String name;
  final String startDate;
  final String? endDate;
  final int? amount;
  final int? dailyAmount;
  final String currency;
  final String currencies;

  /// The day the user ended it, null until then (ADR 0047).
  final String? endedOn;
  const TripRow({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.name,
    required this.startDate,
    this.endDate,
    this.amount,
    this.dailyAmount,
    required this.currency,
    required this.currencies,
    this.endedOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['name'] = Variable<String>(name);
    map['start_date'] = Variable<String>(startDate);
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<String>(endDate);
    }
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<int>(amount);
    }
    if (!nullToAbsent || dailyAmount != null) {
      map['daily_amount'] = Variable<int>(dailyAmount);
    }
    map['currency'] = Variable<String>(currency);
    map['currencies'] = Variable<String>(currencies);
    if (!nullToAbsent || endedOn != null) {
      map['ended_on'] = Variable<String>(endedOn);
    }
    return map;
  }

  TripsCompanion toCompanion(bool nullToAbsent) {
    return TripsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      name: Value(name),
      startDate: Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      amount: amount == null && nullToAbsent
          ? const Value.absent()
          : Value(amount),
      dailyAmount: dailyAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyAmount),
      currency: Value(currency),
      currencies: Value(currencies),
      endedOn: endedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(endedOn),
    );
  }

  factory TripRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TripRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      name: serializer.fromJson<String>(json['name']),
      startDate: serializer.fromJson<String>(json['startDate']),
      endDate: serializer.fromJson<String?>(json['endDate']),
      amount: serializer.fromJson<int?>(json['amount']),
      dailyAmount: serializer.fromJson<int?>(json['dailyAmount']),
      currency: serializer.fromJson<String>(json['currency']),
      currencies: serializer.fromJson<String>(json['currencies']),
      endedOn: serializer.fromJson<String?>(json['endedOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'name': serializer.toJson<String>(name),
      'startDate': serializer.toJson<String>(startDate),
      'endDate': serializer.toJson<String?>(endDate),
      'amount': serializer.toJson<int?>(amount),
      'dailyAmount': serializer.toJson<int?>(dailyAmount),
      'currency': serializer.toJson<String>(currency),
      'currencies': serializer.toJson<String>(currencies),
      'endedOn': serializer.toJson<String?>(endedOn),
    };
  }

  TripRow copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? name,
    String? startDate,
    Value<String?> endDate = const Value.absent(),
    Value<int?> amount = const Value.absent(),
    Value<int?> dailyAmount = const Value.absent(),
    String? currency,
    String? currencies,
    Value<String?> endedOn = const Value.absent(),
  }) => TripRow(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    name: name ?? this.name,
    startDate: startDate ?? this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
    amount: amount.present ? amount.value : this.amount,
    dailyAmount: dailyAmount.present ? dailyAmount.value : this.dailyAmount,
    currency: currency ?? this.currency,
    currencies: currencies ?? this.currencies,
    endedOn: endedOn.present ? endedOn.value : this.endedOn,
  );
  TripRow copyWithCompanion(TripsCompanion data) {
    return TripRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      name: data.name.present ? data.name.value : this.name,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      amount: data.amount.present ? data.amount.value : this.amount,
      dailyAmount: data.dailyAmount.present
          ? data.dailyAmount.value
          : this.dailyAmount,
      currency: data.currency.present ? data.currency.value : this.currency,
      currencies: data.currencies.present
          ? data.currencies.value
          : this.currencies,
      endedOn: data.endedOn.present ? data.endedOn.value : this.endedOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TripRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('name: $name, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('amount: $amount, ')
          ..write('dailyAmount: $dailyAmount, ')
          ..write('currency: $currency, ')
          ..write('currencies: $currencies, ')
          ..write('endedOn: $endedOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hlc,
    deleted,
    name,
    startDate,
    endDate,
    amount,
    dailyAmount,
    currency,
    currencies,
    endedOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TripRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.name == this.name &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.amount == this.amount &&
          other.dailyAmount == this.dailyAmount &&
          other.currency == this.currency &&
          other.currencies == this.currencies &&
          other.endedOn == this.endedOn);
}

class TripsCompanion extends UpdateCompanion<TripRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> name;
  final Value<String> startDate;
  final Value<String?> endDate;
  final Value<int?> amount;
  final Value<int?> dailyAmount;
  final Value<String> currency;
  final Value<String> currencies;
  final Value<String?> endedOn;
  final Value<int> rowid;
  const TripsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.name = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.amount = const Value.absent(),
    this.dailyAmount = const Value.absent(),
    this.currency = const Value.absent(),
    this.currencies = const Value.absent(),
    this.endedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TripsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String name,
    required String startDate,
    this.endDate = const Value.absent(),
    this.amount = const Value.absent(),
    this.dailyAmount = const Value.absent(),
    required String currency,
    required String currencies,
    this.endedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       name = Value(name),
       startDate = Value(startDate),
       currency = Value(currency),
       currencies = Value(currencies);
  static Insertable<TripRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? name,
    Expression<String>? startDate,
    Expression<String>? endDate,
    Expression<int>? amount,
    Expression<int>? dailyAmount,
    Expression<String>? currency,
    Expression<String>? currencies,
    Expression<String>? endedOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (name != null) 'name': name,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (amount != null) 'amount': amount,
      if (dailyAmount != null) 'daily_amount': dailyAmount,
      if (currency != null) 'currency': currency,
      if (currencies != null) 'currencies': currencies,
      if (endedOn != null) 'ended_on': endedOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TripsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? name,
    Value<String>? startDate,
    Value<String?>? endDate,
    Value<int?>? amount,
    Value<int?>? dailyAmount,
    Value<String>? currency,
    Value<String>? currencies,
    Value<String?>? endedOn,
    Value<int>? rowid,
  }) {
    return TripsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      amount: amount ?? this.amount,
      dailyAmount: dailyAmount ?? this.dailyAmount,
      currency: currency ?? this.currency,
      currencies: currencies ?? this.currencies,
      endedOn: endedOn ?? this.endedOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(endDate.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (dailyAmount.present) {
      map['daily_amount'] = Variable<int>(dailyAmount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (currencies.present) {
      map['currencies'] = Variable<String>(currencies.value);
    }
    if (endedOn.present) {
      map['ended_on'] = Variable<String>(endedOn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TripsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('name: $name, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('amount: $amount, ')
          ..write('dailyAmount: $dailyAmount, ')
          ..write('currency: $currency, ')
          ..write('currencies: $currencies, ')
          ..write('endedOn: $endedOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GoalsTable extends Goals with TableInfo<$GoalsTable, GoalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<int> target = GeneratedColumn<int>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _affordableMeta = const VerificationMeta(
    'affordable',
  );
  @override
  late final GeneratedColumn<int> affordable = GeneratedColumn<int>(
    'affordable',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetDateMeta = const VerificationMeta(
    'targetDate',
  );
  @override
  late final GeneratedColumn<String> targetDate = GeneratedColumn<String>(
    'target_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GoalEvery?, String> every =
      GeneratedColumn<String>(
        'every',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<GoalEvery?>($GoalsTable.$convertereveryn);
  static const VerificationMeta _startedOnMeta = const VerificationMeta(
    'startedOn',
  );
  @override
  late final GeneratedColumn<String> startedOn = GeneratedColumn<String>(
    'started_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _closedOnMeta = const VerificationMeta(
    'closedOn',
  );
  @override
  late final GeneratedColumn<String> closedOn = GeneratedColumn<String>(
    'closed_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reachedMeta = const VerificationMeta(
    'reached',
  );
  @override
  late final GeneratedColumn<bool> reached = GeneratedColumn<bool>(
    'reached',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reached" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _usedByEntryIdMeta = const VerificationMeta(
    'usedByEntryId',
  );
  @override
  late final GeneratedColumn<String> usedByEntryId = GeneratedColumn<String>(
    'used_by_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _forTripMeta = const VerificationMeta(
    'forTrip',
  );
  @override
  late final GeneratedColumn<bool> forTrip = GeneratedColumn<bool>(
    'for_trip',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("for_trip" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _askedTripIdMeta = const VerificationMeta(
    'askedTripId',
  );
  @override
  late final GeneratedColumn<String> askedTripId = GeneratedColumn<String>(
    'asked_trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<bool> notes = GeneratedColumn<bool>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("notes" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    accountId,
    parentId,
    target,
    affordable,
    currency,
    targetDate,
    every,
    startedOn,
    closedOn,
    reached,
    usedByEntryId,
    forTrip,
    tripId,
    askedTripId,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('affordable')) {
      context.handle(
        _affordableMeta,
        affordable.isAcceptableOrUnknown(data['affordable']!, _affordableMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('target_date')) {
      context.handle(
        _targetDateMeta,
        targetDate.isAcceptableOrUnknown(data['target_date']!, _targetDateMeta),
      );
    }
    if (data.containsKey('started_on')) {
      context.handle(
        _startedOnMeta,
        startedOn.isAcceptableOrUnknown(data['started_on']!, _startedOnMeta),
      );
    }
    if (data.containsKey('closed_on')) {
      context.handle(
        _closedOnMeta,
        closedOn.isAcceptableOrUnknown(data['closed_on']!, _closedOnMeta),
      );
    }
    if (data.containsKey('reached')) {
      context.handle(
        _reachedMeta,
        reached.isAcceptableOrUnknown(data['reached']!, _reachedMeta),
      );
    }
    if (data.containsKey('used_by_entry_id')) {
      context.handle(
        _usedByEntryIdMeta,
        usedByEntryId.isAcceptableOrUnknown(
          data['used_by_entry_id']!,
          _usedByEntryIdMeta,
        ),
      );
    }
    if (data.containsKey('for_trip')) {
      context.handle(
        _forTripMeta,
        forTrip.isAcceptableOrUnknown(data['for_trip']!, _forTripMeta),
      );
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    }
    if (data.containsKey('asked_trip_id')) {
      context.handle(
        _askedTripIdMeta,
        askedTripId.isAcceptableOrUnknown(
          data['asked_trip_id']!,
          _askedTripIdMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target'],
      )!,
      affordable: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}affordable'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      targetDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_date'],
      ),
      every: $GoalsTable.$convertereveryn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}every'],
        ),
      ),
      startedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}started_on'],
      ),
      closedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}closed_on'],
      ),
      reached: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reached'],
      )!,
      usedByEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}used_by_entry_id'],
      ),
      forTrip: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}for_trip'],
      )!,
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      ),
      askedTripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asked_trip_id'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  $GoalsTable createAlias(String alias) {
    return $GoalsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GoalEvery, String, String> $converterevery =
      const EnumNameConverter<GoalEvery>(GoalEvery.values);
  static JsonTypeConverter2<GoalEvery?, String?, String?> $convertereveryn =
      JsonTypeConverter2.asNullable($converterevery);
}

class GoalRow extends DataClass implements Insertable<GoalRow> {
  final String id;
  final String hlc;
  final bool deleted;
  final String accountId;

  /// The Account the Goal Account sits under.
  final String? parentId;
  final int target;
  final int? affordable;
  final String currency;
  final String? targetDate;
  final GoalEvery? every;
  final String? startedOn;
  final String? closedOn;

  /// Whether it was Reached when it was closed, and the Entry that took its
  /// money.
  final bool reached;
  final String? usedByEntryId;

  /// For a Trip: with no [tripId] it isn't created yet. [askedTripId] is the
  /// Trip whose start has asked to use the Goal.
  final bool forTrip;
  final String? tripId;
  final String? askedTripId;

  /// Whether the Goal may send notifications.
  final bool notes;
  const GoalRow({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.accountId,
    this.parentId,
    required this.target,
    this.affordable,
    required this.currency,
    this.targetDate,
    this.every,
    this.startedOn,
    this.closedOn,
    required this.reached,
    this.usedByEntryId,
    required this.forTrip,
    this.tripId,
    this.askedTripId,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['target'] = Variable<int>(target);
    if (!nullToAbsent || affordable != null) {
      map['affordable'] = Variable<int>(affordable);
    }
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || targetDate != null) {
      map['target_date'] = Variable<String>(targetDate);
    }
    if (!nullToAbsent || every != null) {
      map['every'] = Variable<String>(
        $GoalsTable.$convertereveryn.toSql(every),
      );
    }
    if (!nullToAbsent || startedOn != null) {
      map['started_on'] = Variable<String>(startedOn);
    }
    if (!nullToAbsent || closedOn != null) {
      map['closed_on'] = Variable<String>(closedOn);
    }
    map['reached'] = Variable<bool>(reached);
    if (!nullToAbsent || usedByEntryId != null) {
      map['used_by_entry_id'] = Variable<String>(usedByEntryId);
    }
    map['for_trip'] = Variable<bool>(forTrip);
    if (!nullToAbsent || tripId != null) {
      map['trip_id'] = Variable<String>(tripId);
    }
    if (!nullToAbsent || askedTripId != null) {
      map['asked_trip_id'] = Variable<String>(askedTripId);
    }
    map['notes'] = Variable<bool>(notes);
    return map;
  }

  GoalsCompanion toCompanion(bool nullToAbsent) {
    return GoalsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      accountId: Value(accountId),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      target: Value(target),
      affordable: affordable == null && nullToAbsent
          ? const Value.absent()
          : Value(affordable),
      currency: Value(currency),
      targetDate: targetDate == null && nullToAbsent
          ? const Value.absent()
          : Value(targetDate),
      every: every == null && nullToAbsent
          ? const Value.absent()
          : Value(every),
      startedOn: startedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(startedOn),
      closedOn: closedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(closedOn),
      reached: Value(reached),
      usedByEntryId: usedByEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(usedByEntryId),
      forTrip: Value(forTrip),
      tripId: tripId == null && nullToAbsent
          ? const Value.absent()
          : Value(tripId),
      askedTripId: askedTripId == null && nullToAbsent
          ? const Value.absent()
          : Value(askedTripId),
      notes: Value(notes),
    );
  }

  factory GoalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      accountId: serializer.fromJson<String>(json['accountId']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      target: serializer.fromJson<int>(json['target']),
      affordable: serializer.fromJson<int?>(json['affordable']),
      currency: serializer.fromJson<String>(json['currency']),
      targetDate: serializer.fromJson<String?>(json['targetDate']),
      every: $GoalsTable.$convertereveryn.fromJson(
        serializer.fromJson<String?>(json['every']),
      ),
      startedOn: serializer.fromJson<String?>(json['startedOn']),
      closedOn: serializer.fromJson<String?>(json['closedOn']),
      reached: serializer.fromJson<bool>(json['reached']),
      usedByEntryId: serializer.fromJson<String?>(json['usedByEntryId']),
      forTrip: serializer.fromJson<bool>(json['forTrip']),
      tripId: serializer.fromJson<String?>(json['tripId']),
      askedTripId: serializer.fromJson<String?>(json['askedTripId']),
      notes: serializer.fromJson<bool>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'accountId': serializer.toJson<String>(accountId),
      'parentId': serializer.toJson<String?>(parentId),
      'target': serializer.toJson<int>(target),
      'affordable': serializer.toJson<int?>(affordable),
      'currency': serializer.toJson<String>(currency),
      'targetDate': serializer.toJson<String?>(targetDate),
      'every': serializer.toJson<String?>(
        $GoalsTable.$convertereveryn.toJson(every),
      ),
      'startedOn': serializer.toJson<String?>(startedOn),
      'closedOn': serializer.toJson<String?>(closedOn),
      'reached': serializer.toJson<bool>(reached),
      'usedByEntryId': serializer.toJson<String?>(usedByEntryId),
      'forTrip': serializer.toJson<bool>(forTrip),
      'tripId': serializer.toJson<String?>(tripId),
      'askedTripId': serializer.toJson<String?>(askedTripId),
      'notes': serializer.toJson<bool>(notes),
    };
  }

  GoalRow copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? accountId,
    Value<String?> parentId = const Value.absent(),
    int? target,
    Value<int?> affordable = const Value.absent(),
    String? currency,
    Value<String?> targetDate = const Value.absent(),
    Value<GoalEvery?> every = const Value.absent(),
    Value<String?> startedOn = const Value.absent(),
    Value<String?> closedOn = const Value.absent(),
    bool? reached,
    Value<String?> usedByEntryId = const Value.absent(),
    bool? forTrip,
    Value<String?> tripId = const Value.absent(),
    Value<String?> askedTripId = const Value.absent(),
    bool? notes,
  }) => GoalRow(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    accountId: accountId ?? this.accountId,
    parentId: parentId.present ? parentId.value : this.parentId,
    target: target ?? this.target,
    affordable: affordable.present ? affordable.value : this.affordable,
    currency: currency ?? this.currency,
    targetDate: targetDate.present ? targetDate.value : this.targetDate,
    every: every.present ? every.value : this.every,
    startedOn: startedOn.present ? startedOn.value : this.startedOn,
    closedOn: closedOn.present ? closedOn.value : this.closedOn,
    reached: reached ?? this.reached,
    usedByEntryId: usedByEntryId.present
        ? usedByEntryId.value
        : this.usedByEntryId,
    forTrip: forTrip ?? this.forTrip,
    tripId: tripId.present ? tripId.value : this.tripId,
    askedTripId: askedTripId.present ? askedTripId.value : this.askedTripId,
    notes: notes ?? this.notes,
  );
  GoalRow copyWithCompanion(GoalsCompanion data) {
    return GoalRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      target: data.target.present ? data.target.value : this.target,
      affordable: data.affordable.present
          ? data.affordable.value
          : this.affordable,
      currency: data.currency.present ? data.currency.value : this.currency,
      targetDate: data.targetDate.present
          ? data.targetDate.value
          : this.targetDate,
      every: data.every.present ? data.every.value : this.every,
      startedOn: data.startedOn.present ? data.startedOn.value : this.startedOn,
      closedOn: data.closedOn.present ? data.closedOn.value : this.closedOn,
      reached: data.reached.present ? data.reached.value : this.reached,
      usedByEntryId: data.usedByEntryId.present
          ? data.usedByEntryId.value
          : this.usedByEntryId,
      forTrip: data.forTrip.present ? data.forTrip.value : this.forTrip,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      askedTripId: data.askedTripId.present
          ? data.askedTripId.value
          : this.askedTripId,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('accountId: $accountId, ')
          ..write('parentId: $parentId, ')
          ..write('target: $target, ')
          ..write('affordable: $affordable, ')
          ..write('currency: $currency, ')
          ..write('targetDate: $targetDate, ')
          ..write('every: $every, ')
          ..write('startedOn: $startedOn, ')
          ..write('closedOn: $closedOn, ')
          ..write('reached: $reached, ')
          ..write('usedByEntryId: $usedByEntryId, ')
          ..write('forTrip: $forTrip, ')
          ..write('tripId: $tripId, ')
          ..write('askedTripId: $askedTripId, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hlc,
    deleted,
    accountId,
    parentId,
    target,
    affordable,
    currency,
    targetDate,
    every,
    startedOn,
    closedOn,
    reached,
    usedByEntryId,
    forTrip,
    tripId,
    askedTripId,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.accountId == this.accountId &&
          other.parentId == this.parentId &&
          other.target == this.target &&
          other.affordable == this.affordable &&
          other.currency == this.currency &&
          other.targetDate == this.targetDate &&
          other.every == this.every &&
          other.startedOn == this.startedOn &&
          other.closedOn == this.closedOn &&
          other.reached == this.reached &&
          other.usedByEntryId == this.usedByEntryId &&
          other.forTrip == this.forTrip &&
          other.tripId == this.tripId &&
          other.askedTripId == this.askedTripId &&
          other.notes == this.notes);
}

class GoalsCompanion extends UpdateCompanion<GoalRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> accountId;
  final Value<String?> parentId;
  final Value<int> target;
  final Value<int?> affordable;
  final Value<String> currency;
  final Value<String?> targetDate;
  final Value<GoalEvery?> every;
  final Value<String?> startedOn;
  final Value<String?> closedOn;
  final Value<bool> reached;
  final Value<String?> usedByEntryId;
  final Value<bool> forTrip;
  final Value<String?> tripId;
  final Value<String?> askedTripId;
  final Value<bool> notes;
  final Value<int> rowid;
  const GoalsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.accountId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.target = const Value.absent(),
    this.affordable = const Value.absent(),
    this.currency = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.every = const Value.absent(),
    this.startedOn = const Value.absent(),
    this.closedOn = const Value.absent(),
    this.reached = const Value.absent(),
    this.usedByEntryId = const Value.absent(),
    this.forTrip = const Value.absent(),
    this.tripId = const Value.absent(),
    this.askedTripId = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String accountId,
    this.parentId = const Value.absent(),
    required int target,
    this.affordable = const Value.absent(),
    required String currency,
    this.targetDate = const Value.absent(),
    this.every = const Value.absent(),
    this.startedOn = const Value.absent(),
    this.closedOn = const Value.absent(),
    this.reached = const Value.absent(),
    this.usedByEntryId = const Value.absent(),
    this.forTrip = const Value.absent(),
    this.tripId = const Value.absent(),
    this.askedTripId = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       accountId = Value(accountId),
       target = Value(target),
       currency = Value(currency);
  static Insertable<GoalRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? accountId,
    Expression<String>? parentId,
    Expression<int>? target,
    Expression<int>? affordable,
    Expression<String>? currency,
    Expression<String>? targetDate,
    Expression<String>? every,
    Expression<String>? startedOn,
    Expression<String>? closedOn,
    Expression<bool>? reached,
    Expression<String>? usedByEntryId,
    Expression<bool>? forTrip,
    Expression<String>? tripId,
    Expression<String>? askedTripId,
    Expression<bool>? notes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (accountId != null) 'account_id': accountId,
      if (parentId != null) 'parent_id': parentId,
      if (target != null) 'target': target,
      if (affordable != null) 'affordable': affordable,
      if (currency != null) 'currency': currency,
      if (targetDate != null) 'target_date': targetDate,
      if (every != null) 'every': every,
      if (startedOn != null) 'started_on': startedOn,
      if (closedOn != null) 'closed_on': closedOn,
      if (reached != null) 'reached': reached,
      if (usedByEntryId != null) 'used_by_entry_id': usedByEntryId,
      if (forTrip != null) 'for_trip': forTrip,
      if (tripId != null) 'trip_id': tripId,
      if (askedTripId != null) 'asked_trip_id': askedTripId,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? accountId,
    Value<String?>? parentId,
    Value<int>? target,
    Value<int?>? affordable,
    Value<String>? currency,
    Value<String?>? targetDate,
    Value<GoalEvery?>? every,
    Value<String?>? startedOn,
    Value<String?>? closedOn,
    Value<bool>? reached,
    Value<String?>? usedByEntryId,
    Value<bool>? forTrip,
    Value<String?>? tripId,
    Value<String?>? askedTripId,
    Value<bool>? notes,
    Value<int>? rowid,
  }) {
    return GoalsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      accountId: accountId ?? this.accountId,
      parentId: parentId ?? this.parentId,
      target: target ?? this.target,
      affordable: affordable ?? this.affordable,
      currency: currency ?? this.currency,
      targetDate: targetDate ?? this.targetDate,
      every: every ?? this.every,
      startedOn: startedOn ?? this.startedOn,
      closedOn: closedOn ?? this.closedOn,
      reached: reached ?? this.reached,
      usedByEntryId: usedByEntryId ?? this.usedByEntryId,
      forTrip: forTrip ?? this.forTrip,
      tripId: tripId ?? this.tripId,
      askedTripId: askedTripId ?? this.askedTripId,
      notes: notes ?? this.notes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (target.present) {
      map['target'] = Variable<int>(target.value);
    }
    if (affordable.present) {
      map['affordable'] = Variable<int>(affordable.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (targetDate.present) {
      map['target_date'] = Variable<String>(targetDate.value);
    }
    if (every.present) {
      map['every'] = Variable<String>(
        $GoalsTable.$convertereveryn.toSql(every.value),
      );
    }
    if (startedOn.present) {
      map['started_on'] = Variable<String>(startedOn.value);
    }
    if (closedOn.present) {
      map['closed_on'] = Variable<String>(closedOn.value);
    }
    if (reached.present) {
      map['reached'] = Variable<bool>(reached.value);
    }
    if (usedByEntryId.present) {
      map['used_by_entry_id'] = Variable<String>(usedByEntryId.value);
    }
    if (forTrip.present) {
      map['for_trip'] = Variable<bool>(forTrip.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (askedTripId.present) {
      map['asked_trip_id'] = Variable<String>(askedTripId.value);
    }
    if (notes.present) {
      map['notes'] = Variable<bool>(notes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('accountId: $accountId, ')
          ..write('parentId: $parentId, ')
          ..write('target: $target, ')
          ..write('affordable: $affordable, ')
          ..write('currency: $currency, ')
          ..write('targetDate: $targetDate, ')
          ..write('every: $every, ')
          ..write('startedOn: $startedOn, ')
          ..write('closedOn: $closedOn, ')
          ..write('reached: $reached, ')
          ..write('usedByEntryId: $usedByEntryId, ')
          ..write('forTrip: $forTrip, ')
          ..write('tripId: $tripId, ')
          ..write('askedTripId: $askedTripId, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DebitCardsTable extends DebitCards
    with TableInfo<$DebitCardsTable, DebitCard> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DebitCardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _bankAccountIdMeta = const VerificationMeta(
    'bankAccountId',
  );
  @override
  late final GeneratedColumn<String> bankAccountId = GeneratedColumn<String>(
    'bank_account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    bankAccountId,
    name,
    last4,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'debit_cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<DebitCard> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('bank_account_id')) {
      context.handle(
        _bankAccountIdMeta,
        bankAccountId.isAcceptableOrUnknown(
          data['bank_account_id']!,
          _bankAccountIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bankAccountIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('last4')) {
      context.handle(
        _last4Meta,
        last4.isAcceptableOrUnknown(data['last4']!, _last4Meta),
      );
    } else if (isInserting) {
      context.missing(_last4Meta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DebitCard map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DebitCard(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      bankAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_account_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      last4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last4'],
      )!,
    );
  }

  @override
  $DebitCardsTable createAlias(String alias) {
    return $DebitCardsTable(attachedDatabase, alias);
  }
}

class DebitCard extends DataClass implements Insertable<DebitCard> {
  final String id;
  final String hlc;
  final bool deleted;
  final String bankAccountId;
  final String name;
  final String last4;
  const DebitCard({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.bankAccountId,
    required this.name,
    required this.last4,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['bank_account_id'] = Variable<String>(bankAccountId);
    map['name'] = Variable<String>(name);
    map['last4'] = Variable<String>(last4);
    return map;
  }

  DebitCardsCompanion toCompanion(bool nullToAbsent) {
    return DebitCardsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      bankAccountId: Value(bankAccountId),
      name: Value(name),
      last4: Value(last4),
    );
  }

  factory DebitCard.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DebitCard(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      bankAccountId: serializer.fromJson<String>(json['bankAccountId']),
      name: serializer.fromJson<String>(json['name']),
      last4: serializer.fromJson<String>(json['last4']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'bankAccountId': serializer.toJson<String>(bankAccountId),
      'name': serializer.toJson<String>(name),
      'last4': serializer.toJson<String>(last4),
    };
  }

  DebitCard copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? bankAccountId,
    String? name,
    String? last4,
  }) => DebitCard(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    bankAccountId: bankAccountId ?? this.bankAccountId,
    name: name ?? this.name,
    last4: last4 ?? this.last4,
  );
  DebitCard copyWithCompanion(DebitCardsCompanion data) {
    return DebitCard(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      bankAccountId: data.bankAccountId.present
          ? data.bankAccountId.value
          : this.bankAccountId,
      name: data.name.present ? data.name.value : this.name,
      last4: data.last4.present ? data.last4.value : this.last4,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DebitCard(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('bankAccountId: $bankAccountId, ')
          ..write('name: $name, ')
          ..write('last4: $last4')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, deleted, bankAccountId, name, last4);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DebitCard &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.bankAccountId == this.bankAccountId &&
          other.name == this.name &&
          other.last4 == this.last4);
}

class DebitCardsCompanion extends UpdateCompanion<DebitCard> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> bankAccountId;
  final Value<String> name;
  final Value<String> last4;
  final Value<int> rowid;
  const DebitCardsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.bankAccountId = const Value.absent(),
    this.name = const Value.absent(),
    this.last4 = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DebitCardsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String bankAccountId,
    required String name,
    required String last4,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       bankAccountId = Value(bankAccountId),
       name = Value(name),
       last4 = Value(last4);
  static Insertable<DebitCard> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? bankAccountId,
    Expression<String>? name,
    Expression<String>? last4,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (bankAccountId != null) 'bank_account_id': bankAccountId,
      if (name != null) 'name': name,
      if (last4 != null) 'last4': last4,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DebitCardsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? bankAccountId,
    Value<String>? name,
    Value<String>? last4,
    Value<int>? rowid,
  }) {
    return DebitCardsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      bankAccountId: bankAccountId ?? this.bankAccountId,
      name: name ?? this.name,
      last4: last4 ?? this.last4,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (bankAccountId.present) {
      map['bank_account_id'] = Variable<String>(bankAccountId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DebitCardsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('bankAccountId: $bankAccountId, ')
          ..write('name: $name, ')
          ..write('last4: $last4, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _builtInMeta = const VerificationMeta(
    'builtIn',
  );
  @override
  late final GeneratedColumn<String> builtIn = GeneratedColumn<String>(
    'built_in',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<int> colour = GeneratedColumn<int>(
    'colour',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    builtIn,
    name,
    colour,
    icon,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('built_in')) {
      context.handle(
        _builtInMeta,
        builtIn.isAcceptableOrUnknown(data['built_in']!, _builtInMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('colour')) {
      context.handle(
        _colourMeta,
        colour.isAcceptableOrUnknown(data['colour']!, _colourMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      builtIn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}built_in'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      colour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}colour'],
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  final String id;
  final String hlc;
  final bool deleted;

  /// The key of a built-in Category, from [builtInCategories]; its name comes
  /// from the translations.
  final String? builtIn;

  /// What the user called it (ADR 0018): the name of a Category they added,
  /// or the new name of a built-in one. Null for a built-in one that still
  /// shows its translated name.
  final String? name;

  /// One of `swatchColourValues` as an ARGB value; null shows the default look
  /// of a built-in Category, or the one colour of a Category the user added.
  /// Synced with the record's stamp.
  final int? colour;

  /// A key of `categoryIcons`; null shows the default icon. Synced.
  final String? icon;

  /// The place in the user's order (the Add Expense grid). Synced.
  final int sortOrder;
  const Category({
    required this.id,
    required this.hlc,
    required this.deleted,
    this.builtIn,
    this.name,
    this.colour,
    this.icon,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    if (!nullToAbsent || builtIn != null) {
      map['built_in'] = Variable<String>(builtIn);
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<int>(colour);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      builtIn: builtIn == null && nullToAbsent
          ? const Value.absent()
          : Value(builtIn),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      colour: colour == null && nullToAbsent
          ? const Value.absent()
          : Value(colour),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      sortOrder: Value(sortOrder),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      builtIn: serializer.fromJson<String?>(json['builtIn']),
      name: serializer.fromJson<String?>(json['name']),
      colour: serializer.fromJson<int?>(json['colour']),
      icon: serializer.fromJson<String?>(json['icon']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'builtIn': serializer.toJson<String?>(builtIn),
      'name': serializer.toJson<String?>(name),
      'colour': serializer.toJson<int?>(colour),
      'icon': serializer.toJson<String?>(icon),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Category copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    Value<String?> builtIn = const Value.absent(),
    Value<String?> name = const Value.absent(),
    Value<int?> colour = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    int? sortOrder,
  }) => Category(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    builtIn: builtIn.present ? builtIn.value : this.builtIn,
    name: name.present ? name.value : this.name,
    colour: colour.present ? colour.value : this.colour,
    icon: icon.present ? icon.value : this.icon,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      builtIn: data.builtIn.present ? data.builtIn.value : this.builtIn,
      name: data.name.present ? data.name.value : this.name,
      colour: data.colour.present ? data.colour.value : this.colour,
      icon: data.icon.present ? data.icon.value : this.icon,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('builtIn: $builtIn, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, hlc, deleted, builtIn, name, colour, icon, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.builtIn == this.builtIn &&
          other.name == this.name &&
          other.colour == this.colour &&
          other.icon == this.icon &&
          other.sortOrder == this.sortOrder);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String?> builtIn;
  final Value<String?> name;
  final Value<int?> colour;
  final Value<String?> icon;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.builtIn = const Value.absent(),
    this.name = const Value.absent(),
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    this.builtIn = const Value.absent(),
    this.name = const Value.absent(),
    this.colour = const Value.absent(),
    this.icon = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc);
  static Insertable<Category> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? builtIn,
    Expression<String>? name,
    Expression<int>? colour,
    Expression<String>? icon,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (builtIn != null) 'built_in': builtIn,
      if (name != null) 'name': name,
      if (colour != null) 'colour': colour,
      if (icon != null) 'icon': icon,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String?>? builtIn,
    Value<String?>? name,
    Value<int?>? colour,
    Value<String?>? icon,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      builtIn: builtIn ?? this.builtIn,
      name: name ?? this.name,
      colour: colour ?? this.colour,
      icon: icon ?? this.icon,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (builtIn.present) {
      map['built_in'] = Variable<String>(builtIn.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colour.present) {
      map['colour'] = Variable<int>(colour.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('builtIn: $builtIn, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('icon: $icon, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoryRulesTable extends CategoryRules
    with TableInfo<$CategoryRulesTable, CategoryRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoryRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _keywordMeta = const VerificationMeta(
    'keyword',
  );
  @override
  late final GeneratedColumn<String> keyword = GeneratedColumn<String>(
    'keyword',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [id, hlc, deleted, keyword, categoryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'category_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('keyword')) {
      context.handle(
        _keywordMeta,
        keyword.isAcceptableOrUnknown(data['keyword']!, _keywordMeta),
      );
    } else if (isInserting) {
      context.missing(_keywordMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      keyword: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}keyword'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
    );
  }

  @override
  $CategoryRulesTable createAlias(String alias) {
    return $CategoryRulesTable(attachedDatabase, alias);
  }
}

class CategoryRule extends DataClass implements Insertable<CategoryRule> {
  final String id;
  final String hlc;
  final bool deleted;

  /// The normalised keyword the parser reports.
  final String keyword;
  final String categoryId;
  const CategoryRule({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.keyword,
    required this.categoryId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['keyword'] = Variable<String>(keyword);
    map['category_id'] = Variable<String>(categoryId);
    return map;
  }

  CategoryRulesCompanion toCompanion(bool nullToAbsent) {
    return CategoryRulesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      keyword: Value(keyword),
      categoryId: Value(categoryId),
    );
  }

  factory CategoryRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRule(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      keyword: serializer.fromJson<String>(json['keyword']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'keyword': serializer.toJson<String>(keyword),
      'categoryId': serializer.toJson<String>(categoryId),
    };
  }

  CategoryRule copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? keyword,
    String? categoryId,
  }) => CategoryRule(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    keyword: keyword ?? this.keyword,
    categoryId: categoryId ?? this.categoryId,
  );
  CategoryRule copyWithCompanion(CategoryRulesCompanion data) {
    return CategoryRule(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      keyword: data.keyword.present ? data.keyword.value : this.keyword,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRule(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('keyword: $keyword, ')
          ..write('categoryId: $categoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, deleted, keyword, categoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRule &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.keyword == this.keyword &&
          other.categoryId == this.categoryId);
}

class CategoryRulesCompanion extends UpdateCompanion<CategoryRule> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> keyword;
  final Value<String> categoryId;
  final Value<int> rowid;
  const CategoryRulesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.keyword = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoryRulesCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String keyword,
    required String categoryId,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       keyword = Value(keyword),
       categoryId = Value(categoryId);
  static Insertable<CategoryRule> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? keyword,
    Expression<String>? categoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (keyword != null) 'keyword': keyword,
      if (categoryId != null) 'category_id': categoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoryRulesCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? keyword,
    Value<String>? categoryId,
    Value<int>? rowid,
  }) {
    return CategoryRulesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      keyword: keyword ?? this.keyword,
      categoryId: categoryId ?? this.categoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (keyword.present) {
      map['keyword'] = Variable<String>(keyword.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRulesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('keyword: $keyword, ')
          ..write('categoryId: $categoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagsTable extends Tags with TableInfo<$TagsTable, Tag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<int> colour = GeneratedColumn<int>(
    'colour',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    name,
    colour,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<Tag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(
        _colourMeta,
        colour.isAcceptableOrUnknown(data['colour']!, _colourMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Tag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Tag(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      colour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}colour'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class Tag extends DataClass implements Insertable<Tag> {
  final String id;
  final String hlc;
  final bool deleted;
  final String name;

  /// One of `swatchColourValues` as an ARGB value; null shows the default blue.
  /// Synced.
  final int? colour;

  /// The place in the user's order. Synced.
  final int sortOrder;
  const Tag({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.name,
    this.colour,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<int>(colour);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      name: Value(name),
      colour: colour == null && nullToAbsent
          ? const Value.absent()
          : Value(colour),
      sortOrder: Value(sortOrder),
    );
  }

  factory Tag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Tag(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      name: serializer.fromJson<String>(json['name']),
      colour: serializer.fromJson<int?>(json['colour']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'name': serializer.toJson<String>(name),
      'colour': serializer.toJson<int?>(colour),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Tag copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? name,
    Value<int?> colour = const Value.absent(),
    int? sortOrder,
  }) => Tag(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    name: name ?? this.name,
    colour: colour.present ? colour.value : this.colour,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Tag copyWithCompanion(TagsCompanion data) {
    return Tag(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      name: data.name.present ? data.name.value : this.name,
      colour: data.colour.present ? data.colour.value : this.colour,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Tag(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, deleted, name, colour, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tag &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.name == this.name &&
          other.colour == this.colour &&
          other.sortOrder == this.sortOrder);
}

class TagsCompanion extends UpdateCompanion<Tag> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> name;
  final Value<int?> colour;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.name = const Value.absent(),
    this.colour = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String name,
    this.colour = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       name = Value(name);
  static Insertable<Tag> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? name,
    Expression<int>? colour,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (name != null) 'name': name,
      if (colour != null) 'colour': colour,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? name,
    Value<int?>? colour,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return TagsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      name: name ?? this.name,
      colour: colour ?? this.colour,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colour.present) {
      map['colour'] = Variable<int>(colour.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('name: $name, ')
          ..write('colour: $colour, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntriesTable extends Entries with TableInfo<$EntriesTable, Entry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryType>($EntriesTable.$convertertype);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(EntryStatus.confirmed.name),
      ).withConverter<EntryStatus>($EntriesTable.$converterstatus);
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _refundOfEntryIdMeta = const VerificationMeta(
    'refundOfEntryId',
  );
  @override
  late final GeneratedColumn<String> refundOfEntryId = GeneratedColumn<String>(
    'refund_of_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES entries (id)',
    ),
  );
  static const VerificationMeta _paidDateMeta = const VerificationMeta(
    'paidDate',
  );
  @override
  late final GeneratedColumn<String> paidDate = GeneratedColumn<String>(
    'paid_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coverageStartMeta = const VerificationMeta(
    'coverageStart',
  );
  @override
  late final GeneratedColumn<String> coverageStart = GeneratedColumn<String>(
    'coverage_start',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverageEndMeta = const VerificationMeta(
    'coverageEnd',
  );
  @override
  late final GeneratedColumn<String> coverageEnd = GeneratedColumn<String>(
    'coverage_end',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CoverageUnit?, String>
  coverageUnit = GeneratedColumn<String>(
    'coverage_unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<CoverageUnit?>($EntriesTable.$convertercoverageUnitn);
  static const VerificationMeta _dayRateMeta = const VerificationMeta(
    'dayRate',
  );
  @override
  late final GeneratedColumn<String> dayRate = GeneratedColumn<String>(
    'day_rate',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayRateToMeta = const VerificationMeta(
    'dayRateTo',
  );
  @override
  late final GeneratedColumn<String> dayRateTo = GeneratedColumn<String>(
    'day_rate_to',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RateKind?, String> dayRateKind =
      GeneratedColumn<String>(
        'day_rate_kind',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<RateKind?>($EntriesTable.$converterdayRateKindn);
  static const VerificationMeta _originalAmountMeta = const VerificationMeta(
    'originalAmount',
  );
  @override
  late final GeneratedColumn<int> originalAmount = GeneratedColumn<int>(
    'original_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalCurrencyMeta = const VerificationMeta(
    'originalCurrency',
  );
  @override
  late final GeneratedColumn<String> originalCurrency = GeneratedColumn<String>(
    'original_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalRateMeta = const VerificationMeta(
    'originalRate',
  );
  @override
  late final GeneratedColumn<String> originalRate = GeneratedColumn<String>(
    'original_rate',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RateKind?, String>
  originalRateKind = GeneratedColumn<String>(
    'original_rate_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<RateKind?>($EntriesTable.$converteroriginalRateKindn);
  static const VerificationMeta _localTimeMeta = const VerificationMeta(
    'localTime',
  );
  @override
  late final GeneratedColumn<String> localTime = GeneratedColumn<String>(
    'local_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeZoneMeta = const VerificationMeta(
    'timeZone',
  );
  @override
  late final GeneratedColumn<String> timeZone = GeneratedColumn<String>(
    'time_zone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  @override
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _oneOffMeta = const VerificationMeta('oneOff');
  @override
  late final GeneratedColumn<bool> oneOff = GeneratedColumn<bool>(
    'one_off',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("one_off" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _recurringRuleIdMeta = const VerificationMeta(
    'recurringRuleId',
  );
  @override
  late final GeneratedColumn<String> recurringRuleId = GeneratedColumn<String>(
    'recurring_rule_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _estimatedMeta = const VerificationMeta(
    'estimated',
  );
  @override
  late final GeneratedColumn<bool> estimated = GeneratedColumn<bool>(
    'estimated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("estimated" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _debitCardIdMeta = const VerificationMeta(
    'debitCardId',
  );
  @override
  late final GeneratedColumn<String> debitCardId = GeneratedColumn<String>(
    'debit_card_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _installmentPlanIdMeta = const VerificationMeta(
    'installmentPlanId',
  );
  @override
  late final GeneratedColumn<String> installmentPlanId =
      GeneratedColumn<String>(
        'installment_plan_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _installmentIndexMeta = const VerificationMeta(
    'installmentIndex',
  );
  @override
  late final GeneratedColumn<int> installmentIndex = GeneratedColumn<int>(
    'installment_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    type,
    title,
    description,
    status,
    categoryId,
    refundOfEntryId,
    paidDate,
    coverageStart,
    coverageEnd,
    coverageUnit,
    dayRate,
    dayRateTo,
    dayRateKind,
    originalAmount,
    originalCurrency,
    originalRate,
    originalRateKind,
    localTime,
    timeZone,
    tripId,
    oneOff,
    recurringRuleId,
    estimated,
    debitCardId,
    installmentPlanId,
    installmentIndex,
    personId,
    billId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<Entry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('refund_of_entry_id')) {
      context.handle(
        _refundOfEntryIdMeta,
        refundOfEntryId.isAcceptableOrUnknown(
          data['refund_of_entry_id']!,
          _refundOfEntryIdMeta,
        ),
      );
    }
    if (data.containsKey('paid_date')) {
      context.handle(
        _paidDateMeta,
        paidDate.isAcceptableOrUnknown(data['paid_date']!, _paidDateMeta),
      );
    } else if (isInserting) {
      context.missing(_paidDateMeta);
    }
    if (data.containsKey('coverage_start')) {
      context.handle(
        _coverageStartMeta,
        coverageStart.isAcceptableOrUnknown(
          data['coverage_start']!,
          _coverageStartMeta,
        ),
      );
    }
    if (data.containsKey('coverage_end')) {
      context.handle(
        _coverageEndMeta,
        coverageEnd.isAcceptableOrUnknown(
          data['coverage_end']!,
          _coverageEndMeta,
        ),
      );
    }
    if (data.containsKey('day_rate')) {
      context.handle(
        _dayRateMeta,
        dayRate.isAcceptableOrUnknown(data['day_rate']!, _dayRateMeta),
      );
    }
    if (data.containsKey('day_rate_to')) {
      context.handle(
        _dayRateToMeta,
        dayRateTo.isAcceptableOrUnknown(data['day_rate_to']!, _dayRateToMeta),
      );
    }
    if (data.containsKey('original_amount')) {
      context.handle(
        _originalAmountMeta,
        originalAmount.isAcceptableOrUnknown(
          data['original_amount']!,
          _originalAmountMeta,
        ),
      );
    }
    if (data.containsKey('original_currency')) {
      context.handle(
        _originalCurrencyMeta,
        originalCurrency.isAcceptableOrUnknown(
          data['original_currency']!,
          _originalCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('original_rate')) {
      context.handle(
        _originalRateMeta,
        originalRate.isAcceptableOrUnknown(
          data['original_rate']!,
          _originalRateMeta,
        ),
      );
    }
    if (data.containsKey('local_time')) {
      context.handle(
        _localTimeMeta,
        localTime.isAcceptableOrUnknown(data['local_time']!, _localTimeMeta),
      );
    }
    if (data.containsKey('time_zone')) {
      context.handle(
        _timeZoneMeta,
        timeZone.isAcceptableOrUnknown(data['time_zone']!, _timeZoneMeta),
      );
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    }
    if (data.containsKey('one_off')) {
      context.handle(
        _oneOffMeta,
        oneOff.isAcceptableOrUnknown(data['one_off']!, _oneOffMeta),
      );
    }
    if (data.containsKey('recurring_rule_id')) {
      context.handle(
        _recurringRuleIdMeta,
        recurringRuleId.isAcceptableOrUnknown(
          data['recurring_rule_id']!,
          _recurringRuleIdMeta,
        ),
      );
    }
    if (data.containsKey('estimated')) {
      context.handle(
        _estimatedMeta,
        estimated.isAcceptableOrUnknown(data['estimated']!, _estimatedMeta),
      );
    }
    if (data.containsKey('debit_card_id')) {
      context.handle(
        _debitCardIdMeta,
        debitCardId.isAcceptableOrUnknown(
          data['debit_card_id']!,
          _debitCardIdMeta,
        ),
      );
    }
    if (data.containsKey('installment_plan_id')) {
      context.handle(
        _installmentPlanIdMeta,
        installmentPlanId.isAcceptableOrUnknown(
          data['installment_plan_id']!,
          _installmentPlanIdMeta,
        ),
      );
    }
    if (data.containsKey('installment_index')) {
      context.handle(
        _installmentIndexMeta,
        installmentIndex.isAcceptableOrUnknown(
          data['installment_index']!,
          _installmentIndexMeta,
        ),
      );
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Entry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Entry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      type: $EntriesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      status: $EntriesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      refundOfEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}refund_of_entry_id'],
      ),
      paidDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paid_date'],
      )!,
      coverageStart: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coverage_start'],
      ),
      coverageEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coverage_end'],
      ),
      coverageUnit: $EntriesTable.$convertercoverageUnitn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}coverage_unit'],
        ),
      ),
      dayRate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_rate'],
      ),
      dayRateTo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_rate_to'],
      ),
      dayRateKind: $EntriesTable.$converterdayRateKindn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}day_rate_kind'],
        ),
      ),
      originalAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}original_amount'],
      ),
      originalCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_currency'],
      ),
      originalRate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_rate'],
      ),
      originalRateKind: $EntriesTable.$converteroriginalRateKindn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}original_rate_kind'],
        ),
      ),
      localTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_time'],
      ),
      timeZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone'],
      ),
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      ),
      oneOff: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}one_off'],
      )!,
      recurringRuleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurring_rule_id'],
      ),
      estimated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}estimated'],
      )!,
      debitCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}debit_card_id'],
      ),
      installmentPlanId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}installment_plan_id'],
      ),
      installmentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_index'],
      ),
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      ),
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      ),
    );
  }

  @override
  $EntriesTable createAlias(String alias) {
    return $EntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntryType, String, String> $convertertype =
      const EnumNameConverter<EntryType>(EntryType.values);
  static JsonTypeConverter2<EntryStatus, String, String> $converterstatus =
      const EnumNameConverter<EntryStatus>(EntryStatus.values);
  static JsonTypeConverter2<CoverageUnit, String, String>
  $convertercoverageUnit = const EnumNameConverter<CoverageUnit>(
    CoverageUnit.values,
  );
  static JsonTypeConverter2<CoverageUnit?, String?, String?>
  $convertercoverageUnitn = JsonTypeConverter2.asNullable(
    $convertercoverageUnit,
  );
  static JsonTypeConverter2<RateKind, String, String> $converterdayRateKind =
      const EnumNameConverter<RateKind>(RateKind.values);
  static JsonTypeConverter2<RateKind?, String?, String?>
  $converterdayRateKindn = JsonTypeConverter2.asNullable($converterdayRateKind);
  static JsonTypeConverter2<RateKind, String, String>
  $converteroriginalRateKind = const EnumNameConverter<RateKind>(
    RateKind.values,
  );
  static JsonTypeConverter2<RateKind?, String?, String?>
  $converteroriginalRateKindn = JsonTypeConverter2.asNullable(
    $converteroriginalRateKind,
  );
}

class Entry extends DataClass implements Insertable<Entry> {
  final String id;
  final String hlc;
  final bool deleted;
  final EntryType type;

  /// What the Entry is called: required, never empty once saved (ADR 0027).
  /// The default is only for the migration, which fills it in.
  final String title;

  /// A longer, optional note; null for none (ADR 0027).
  final String? description;

  /// Confirmed Entries count; Pending ones wait in the Inbox (ADR 0022).
  final EntryStatus status;
  final String? categoryId;

  /// A Refund's linked Expense, if it has one (ADR 0016).
  final String? refundOfEntryId;

  /// A [CalendarDay] as `yyyy-mm-dd`: the day money left or entered the
  /// Account.
  final String paidDate;

  /// An Expense's Coverage (ADR 0020): its first and last date as
  /// `yyyy-mm-dd`, and how they are counted. All three are null, or all set.
  final String? coverageStart;
  final String? coverageEnd;
  final CoverageUnit? coverageUnit;

  /// The Day's Rate (ADR 0004, ADR 0017): an exact decimal that converts this
  /// Entry's currency into [dayRateTo], the Default Currency when it was
  /// saved. Null for an Entry in the Default Currency. Never recomputed, so a
  /// converted value doesn't change later.
  final String? dayRate;
  final String? dayRateTo;
  final RateKind? dayRateKind;

  /// What was really paid, when that is in another currency than the Account
  /// (ADR 0025): the amount in its smallest unit, above zero, its currency,
  /// and the exact rate that turned it into the Leg. All four are null, or
  /// all set.
  final int? originalAmount;
  final String? originalCurrency;
  final String? originalRate;
  final RateKind? originalRateKind;

  /// The time of day it happened as `hh:mm`, and the IANA time zone it
  /// happened in (ADR 0012). Both or neither; [paidDate] is the day there.
  final String? localTime;
  final String? timeZone;

  /// The Trip it is on, and whether it is a One-off there (ADR 0045).
  final String? tripId;
  final bool oneOff;

  /// The Recurring Rule that made this Entry, if one did (ADR 0023). Never a
  /// foreign key: the Entry outlives its rule.
  final String? recurringRuleId;

  /// A Pending Entry whose amount is a guess: Confirm asks for the real one
  /// (ADR 0023).
  final bool estimated;

  /// The Debit Card an Expense was paid with, if the user said (GLOSSARY).
  /// A detail only: the money still leaves the Bank Account. Never a foreign
  /// key: a deleted card leaves the Entry readable.
  final String? debitCardId;

  /// The Installment Plan and Installment (0-based) a Pending payment is for
  /// (ADR 0038). Never a foreign key: the Entry outlives its plan. Null on
  /// every other Entry.
  final String? installmentPlanId;
  final int? installmentIndex;

  /// The Person a Transfer with External is for: their share of a bill the
  /// user paid, or their Payback (ADR 0034). Never a foreign key.
  final String? personId;

  /// What the Entries of one Bill Split have in common.
  final String? billId;
  const Entry({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.type,
    required this.title,
    this.description,
    required this.status,
    this.categoryId,
    this.refundOfEntryId,
    required this.paidDate,
    this.coverageStart,
    this.coverageEnd,
    this.coverageUnit,
    this.dayRate,
    this.dayRateTo,
    this.dayRateKind,
    this.originalAmount,
    this.originalCurrency,
    this.originalRate,
    this.originalRateKind,
    this.localTime,
    this.timeZone,
    this.tripId,
    required this.oneOff,
    this.recurringRuleId,
    required this.estimated,
    this.debitCardId,
    this.installmentPlanId,
    this.installmentIndex,
    this.personId,
    this.billId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    {
      map['type'] = Variable<String>($EntriesTable.$convertertype.toSql(type));
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    {
      map['status'] = Variable<String>(
        $EntriesTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || refundOfEntryId != null) {
      map['refund_of_entry_id'] = Variable<String>(refundOfEntryId);
    }
    map['paid_date'] = Variable<String>(paidDate);
    if (!nullToAbsent || coverageStart != null) {
      map['coverage_start'] = Variable<String>(coverageStart);
    }
    if (!nullToAbsent || coverageEnd != null) {
      map['coverage_end'] = Variable<String>(coverageEnd);
    }
    if (!nullToAbsent || coverageUnit != null) {
      map['coverage_unit'] = Variable<String>(
        $EntriesTable.$convertercoverageUnitn.toSql(coverageUnit),
      );
    }
    if (!nullToAbsent || dayRate != null) {
      map['day_rate'] = Variable<String>(dayRate);
    }
    if (!nullToAbsent || dayRateTo != null) {
      map['day_rate_to'] = Variable<String>(dayRateTo);
    }
    if (!nullToAbsent || dayRateKind != null) {
      map['day_rate_kind'] = Variable<String>(
        $EntriesTable.$converterdayRateKindn.toSql(dayRateKind),
      );
    }
    if (!nullToAbsent || originalAmount != null) {
      map['original_amount'] = Variable<int>(originalAmount);
    }
    if (!nullToAbsent || originalCurrency != null) {
      map['original_currency'] = Variable<String>(originalCurrency);
    }
    if (!nullToAbsent || originalRate != null) {
      map['original_rate'] = Variable<String>(originalRate);
    }
    if (!nullToAbsent || originalRateKind != null) {
      map['original_rate_kind'] = Variable<String>(
        $EntriesTable.$converteroriginalRateKindn.toSql(originalRateKind),
      );
    }
    if (!nullToAbsent || localTime != null) {
      map['local_time'] = Variable<String>(localTime);
    }
    if (!nullToAbsent || timeZone != null) {
      map['time_zone'] = Variable<String>(timeZone);
    }
    if (!nullToAbsent || tripId != null) {
      map['trip_id'] = Variable<String>(tripId);
    }
    map['one_off'] = Variable<bool>(oneOff);
    if (!nullToAbsent || recurringRuleId != null) {
      map['recurring_rule_id'] = Variable<String>(recurringRuleId);
    }
    map['estimated'] = Variable<bool>(estimated);
    if (!nullToAbsent || debitCardId != null) {
      map['debit_card_id'] = Variable<String>(debitCardId);
    }
    if (!nullToAbsent || installmentPlanId != null) {
      map['installment_plan_id'] = Variable<String>(installmentPlanId);
    }
    if (!nullToAbsent || installmentIndex != null) {
      map['installment_index'] = Variable<int>(installmentIndex);
    }
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<String>(personId);
    }
    if (!nullToAbsent || billId != null) {
      map['bill_id'] = Variable<String>(billId);
    }
    return map;
  }

  EntriesCompanion toCompanion(bool nullToAbsent) {
    return EntriesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      type: Value(type),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      status: Value(status),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      refundOfEntryId: refundOfEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(refundOfEntryId),
      paidDate: Value(paidDate),
      coverageStart: coverageStart == null && nullToAbsent
          ? const Value.absent()
          : Value(coverageStart),
      coverageEnd: coverageEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(coverageEnd),
      coverageUnit: coverageUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(coverageUnit),
      dayRate: dayRate == null && nullToAbsent
          ? const Value.absent()
          : Value(dayRate),
      dayRateTo: dayRateTo == null && nullToAbsent
          ? const Value.absent()
          : Value(dayRateTo),
      dayRateKind: dayRateKind == null && nullToAbsent
          ? const Value.absent()
          : Value(dayRateKind),
      originalAmount: originalAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(originalAmount),
      originalCurrency: originalCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(originalCurrency),
      originalRate: originalRate == null && nullToAbsent
          ? const Value.absent()
          : Value(originalRate),
      originalRateKind: originalRateKind == null && nullToAbsent
          ? const Value.absent()
          : Value(originalRateKind),
      localTime: localTime == null && nullToAbsent
          ? const Value.absent()
          : Value(localTime),
      timeZone: timeZone == null && nullToAbsent
          ? const Value.absent()
          : Value(timeZone),
      tripId: tripId == null && nullToAbsent
          ? const Value.absent()
          : Value(tripId),
      oneOff: Value(oneOff),
      recurringRuleId: recurringRuleId == null && nullToAbsent
          ? const Value.absent()
          : Value(recurringRuleId),
      estimated: Value(estimated),
      debitCardId: debitCardId == null && nullToAbsent
          ? const Value.absent()
          : Value(debitCardId),
      installmentPlanId: installmentPlanId == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentPlanId),
      installmentIndex: installmentIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentIndex),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      billId: billId == null && nullToAbsent
          ? const Value.absent()
          : Value(billId),
    );
  }

  factory Entry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Entry(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      type: $EntriesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      status: $EntriesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      refundOfEntryId: serializer.fromJson<String?>(json['refundOfEntryId']),
      paidDate: serializer.fromJson<String>(json['paidDate']),
      coverageStart: serializer.fromJson<String?>(json['coverageStart']),
      coverageEnd: serializer.fromJson<String?>(json['coverageEnd']),
      coverageUnit: $EntriesTable.$convertercoverageUnitn.fromJson(
        serializer.fromJson<String?>(json['coverageUnit']),
      ),
      dayRate: serializer.fromJson<String?>(json['dayRate']),
      dayRateTo: serializer.fromJson<String?>(json['dayRateTo']),
      dayRateKind: $EntriesTable.$converterdayRateKindn.fromJson(
        serializer.fromJson<String?>(json['dayRateKind']),
      ),
      originalAmount: serializer.fromJson<int?>(json['originalAmount']),
      originalCurrency: serializer.fromJson<String?>(json['originalCurrency']),
      originalRate: serializer.fromJson<String?>(json['originalRate']),
      originalRateKind: $EntriesTable.$converteroriginalRateKindn.fromJson(
        serializer.fromJson<String?>(json['originalRateKind']),
      ),
      localTime: serializer.fromJson<String?>(json['localTime']),
      timeZone: serializer.fromJson<String?>(json['timeZone']),
      tripId: serializer.fromJson<String?>(json['tripId']),
      oneOff: serializer.fromJson<bool>(json['oneOff']),
      recurringRuleId: serializer.fromJson<String?>(json['recurringRuleId']),
      estimated: serializer.fromJson<bool>(json['estimated']),
      debitCardId: serializer.fromJson<String?>(json['debitCardId']),
      installmentPlanId: serializer.fromJson<String?>(
        json['installmentPlanId'],
      ),
      installmentIndex: serializer.fromJson<int?>(json['installmentIndex']),
      personId: serializer.fromJson<String?>(json['personId']),
      billId: serializer.fromJson<String?>(json['billId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'type': serializer.toJson<String>(
        $EntriesTable.$convertertype.toJson(type),
      ),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'status': serializer.toJson<String>(
        $EntriesTable.$converterstatus.toJson(status),
      ),
      'categoryId': serializer.toJson<String?>(categoryId),
      'refundOfEntryId': serializer.toJson<String?>(refundOfEntryId),
      'paidDate': serializer.toJson<String>(paidDate),
      'coverageStart': serializer.toJson<String?>(coverageStart),
      'coverageEnd': serializer.toJson<String?>(coverageEnd),
      'coverageUnit': serializer.toJson<String?>(
        $EntriesTable.$convertercoverageUnitn.toJson(coverageUnit),
      ),
      'dayRate': serializer.toJson<String?>(dayRate),
      'dayRateTo': serializer.toJson<String?>(dayRateTo),
      'dayRateKind': serializer.toJson<String?>(
        $EntriesTable.$converterdayRateKindn.toJson(dayRateKind),
      ),
      'originalAmount': serializer.toJson<int?>(originalAmount),
      'originalCurrency': serializer.toJson<String?>(originalCurrency),
      'originalRate': serializer.toJson<String?>(originalRate),
      'originalRateKind': serializer.toJson<String?>(
        $EntriesTable.$converteroriginalRateKindn.toJson(originalRateKind),
      ),
      'localTime': serializer.toJson<String?>(localTime),
      'timeZone': serializer.toJson<String?>(timeZone),
      'tripId': serializer.toJson<String?>(tripId),
      'oneOff': serializer.toJson<bool>(oneOff),
      'recurringRuleId': serializer.toJson<String?>(recurringRuleId),
      'estimated': serializer.toJson<bool>(estimated),
      'debitCardId': serializer.toJson<String?>(debitCardId),
      'installmentPlanId': serializer.toJson<String?>(installmentPlanId),
      'installmentIndex': serializer.toJson<int?>(installmentIndex),
      'personId': serializer.toJson<String?>(personId),
      'billId': serializer.toJson<String?>(billId),
    };
  }

  Entry copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    EntryType? type,
    String? title,
    Value<String?> description = const Value.absent(),
    EntryStatus? status,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> refundOfEntryId = const Value.absent(),
    String? paidDate,
    Value<String?> coverageStart = const Value.absent(),
    Value<String?> coverageEnd = const Value.absent(),
    Value<CoverageUnit?> coverageUnit = const Value.absent(),
    Value<String?> dayRate = const Value.absent(),
    Value<String?> dayRateTo = const Value.absent(),
    Value<RateKind?> dayRateKind = const Value.absent(),
    Value<int?> originalAmount = const Value.absent(),
    Value<String?> originalCurrency = const Value.absent(),
    Value<String?> originalRate = const Value.absent(),
    Value<RateKind?> originalRateKind = const Value.absent(),
    Value<String?> localTime = const Value.absent(),
    Value<String?> timeZone = const Value.absent(),
    Value<String?> tripId = const Value.absent(),
    bool? oneOff,
    Value<String?> recurringRuleId = const Value.absent(),
    bool? estimated,
    Value<String?> debitCardId = const Value.absent(),
    Value<String?> installmentPlanId = const Value.absent(),
    Value<int?> installmentIndex = const Value.absent(),
    Value<String?> personId = const Value.absent(),
    Value<String?> billId = const Value.absent(),
  }) => Entry(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    type: type ?? this.type,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    status: status ?? this.status,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    refundOfEntryId: refundOfEntryId.present
        ? refundOfEntryId.value
        : this.refundOfEntryId,
    paidDate: paidDate ?? this.paidDate,
    coverageStart: coverageStart.present
        ? coverageStart.value
        : this.coverageStart,
    coverageEnd: coverageEnd.present ? coverageEnd.value : this.coverageEnd,
    coverageUnit: coverageUnit.present ? coverageUnit.value : this.coverageUnit,
    dayRate: dayRate.present ? dayRate.value : this.dayRate,
    dayRateTo: dayRateTo.present ? dayRateTo.value : this.dayRateTo,
    dayRateKind: dayRateKind.present ? dayRateKind.value : this.dayRateKind,
    originalAmount: originalAmount.present
        ? originalAmount.value
        : this.originalAmount,
    originalCurrency: originalCurrency.present
        ? originalCurrency.value
        : this.originalCurrency,
    originalRate: originalRate.present ? originalRate.value : this.originalRate,
    originalRateKind: originalRateKind.present
        ? originalRateKind.value
        : this.originalRateKind,
    localTime: localTime.present ? localTime.value : this.localTime,
    timeZone: timeZone.present ? timeZone.value : this.timeZone,
    tripId: tripId.present ? tripId.value : this.tripId,
    oneOff: oneOff ?? this.oneOff,
    recurringRuleId: recurringRuleId.present
        ? recurringRuleId.value
        : this.recurringRuleId,
    estimated: estimated ?? this.estimated,
    debitCardId: debitCardId.present ? debitCardId.value : this.debitCardId,
    installmentPlanId: installmentPlanId.present
        ? installmentPlanId.value
        : this.installmentPlanId,
    installmentIndex: installmentIndex.present
        ? installmentIndex.value
        : this.installmentIndex,
    personId: personId.present ? personId.value : this.personId,
    billId: billId.present ? billId.value : this.billId,
  );
  Entry copyWithCompanion(EntriesCompanion data) {
    return Entry(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      type: data.type.present ? data.type.value : this.type,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      status: data.status.present ? data.status.value : this.status,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      refundOfEntryId: data.refundOfEntryId.present
          ? data.refundOfEntryId.value
          : this.refundOfEntryId,
      paidDate: data.paidDate.present ? data.paidDate.value : this.paidDate,
      coverageStart: data.coverageStart.present
          ? data.coverageStart.value
          : this.coverageStart,
      coverageEnd: data.coverageEnd.present
          ? data.coverageEnd.value
          : this.coverageEnd,
      coverageUnit: data.coverageUnit.present
          ? data.coverageUnit.value
          : this.coverageUnit,
      dayRate: data.dayRate.present ? data.dayRate.value : this.dayRate,
      dayRateTo: data.dayRateTo.present ? data.dayRateTo.value : this.dayRateTo,
      dayRateKind: data.dayRateKind.present
          ? data.dayRateKind.value
          : this.dayRateKind,
      originalAmount: data.originalAmount.present
          ? data.originalAmount.value
          : this.originalAmount,
      originalCurrency: data.originalCurrency.present
          ? data.originalCurrency.value
          : this.originalCurrency,
      originalRate: data.originalRate.present
          ? data.originalRate.value
          : this.originalRate,
      originalRateKind: data.originalRateKind.present
          ? data.originalRateKind.value
          : this.originalRateKind,
      localTime: data.localTime.present ? data.localTime.value : this.localTime,
      timeZone: data.timeZone.present ? data.timeZone.value : this.timeZone,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      oneOff: data.oneOff.present ? data.oneOff.value : this.oneOff,
      recurringRuleId: data.recurringRuleId.present
          ? data.recurringRuleId.value
          : this.recurringRuleId,
      estimated: data.estimated.present ? data.estimated.value : this.estimated,
      debitCardId: data.debitCardId.present
          ? data.debitCardId.value
          : this.debitCardId,
      installmentPlanId: data.installmentPlanId.present
          ? data.installmentPlanId.value
          : this.installmentPlanId,
      installmentIndex: data.installmentIndex.present
          ? data.installmentIndex.value
          : this.installmentIndex,
      personId: data.personId.present ? data.personId.value : this.personId,
      billId: data.billId.present ? data.billId.value : this.billId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Entry(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('categoryId: $categoryId, ')
          ..write('refundOfEntryId: $refundOfEntryId, ')
          ..write('paidDate: $paidDate, ')
          ..write('coverageStart: $coverageStart, ')
          ..write('coverageEnd: $coverageEnd, ')
          ..write('coverageUnit: $coverageUnit, ')
          ..write('dayRate: $dayRate, ')
          ..write('dayRateTo: $dayRateTo, ')
          ..write('dayRateKind: $dayRateKind, ')
          ..write('originalAmount: $originalAmount, ')
          ..write('originalCurrency: $originalCurrency, ')
          ..write('originalRate: $originalRate, ')
          ..write('originalRateKind: $originalRateKind, ')
          ..write('localTime: $localTime, ')
          ..write('timeZone: $timeZone, ')
          ..write('tripId: $tripId, ')
          ..write('oneOff: $oneOff, ')
          ..write('recurringRuleId: $recurringRuleId, ')
          ..write('estimated: $estimated, ')
          ..write('debitCardId: $debitCardId, ')
          ..write('installmentPlanId: $installmentPlanId, ')
          ..write('installmentIndex: $installmentIndex, ')
          ..write('personId: $personId, ')
          ..write('billId: $billId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    hlc,
    deleted,
    type,
    title,
    description,
    status,
    categoryId,
    refundOfEntryId,
    paidDate,
    coverageStart,
    coverageEnd,
    coverageUnit,
    dayRate,
    dayRateTo,
    dayRateKind,
    originalAmount,
    originalCurrency,
    originalRate,
    originalRateKind,
    localTime,
    timeZone,
    tripId,
    oneOff,
    recurringRuleId,
    estimated,
    debitCardId,
    installmentPlanId,
    installmentIndex,
    personId,
    billId,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Entry &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.type == this.type &&
          other.title == this.title &&
          other.description == this.description &&
          other.status == this.status &&
          other.categoryId == this.categoryId &&
          other.refundOfEntryId == this.refundOfEntryId &&
          other.paidDate == this.paidDate &&
          other.coverageStart == this.coverageStart &&
          other.coverageEnd == this.coverageEnd &&
          other.coverageUnit == this.coverageUnit &&
          other.dayRate == this.dayRate &&
          other.dayRateTo == this.dayRateTo &&
          other.dayRateKind == this.dayRateKind &&
          other.originalAmount == this.originalAmount &&
          other.originalCurrency == this.originalCurrency &&
          other.originalRate == this.originalRate &&
          other.originalRateKind == this.originalRateKind &&
          other.localTime == this.localTime &&
          other.timeZone == this.timeZone &&
          other.tripId == this.tripId &&
          other.oneOff == this.oneOff &&
          other.recurringRuleId == this.recurringRuleId &&
          other.estimated == this.estimated &&
          other.debitCardId == this.debitCardId &&
          other.installmentPlanId == this.installmentPlanId &&
          other.installmentIndex == this.installmentIndex &&
          other.personId == this.personId &&
          other.billId == this.billId);
}

class EntriesCompanion extends UpdateCompanion<Entry> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<EntryType> type;
  final Value<String> title;
  final Value<String?> description;
  final Value<EntryStatus> status;
  final Value<String?> categoryId;
  final Value<String?> refundOfEntryId;
  final Value<String> paidDate;
  final Value<String?> coverageStart;
  final Value<String?> coverageEnd;
  final Value<CoverageUnit?> coverageUnit;
  final Value<String?> dayRate;
  final Value<String?> dayRateTo;
  final Value<RateKind?> dayRateKind;
  final Value<int?> originalAmount;
  final Value<String?> originalCurrency;
  final Value<String?> originalRate;
  final Value<RateKind?> originalRateKind;
  final Value<String?> localTime;
  final Value<String?> timeZone;
  final Value<String?> tripId;
  final Value<bool> oneOff;
  final Value<String?> recurringRuleId;
  final Value<bool> estimated;
  final Value<String?> debitCardId;
  final Value<String?> installmentPlanId;
  final Value<int?> installmentIndex;
  final Value<String?> personId;
  final Value<String?> billId;
  final Value<int> rowid;
  const EntriesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.type = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.refundOfEntryId = const Value.absent(),
    this.paidDate = const Value.absent(),
    this.coverageStart = const Value.absent(),
    this.coverageEnd = const Value.absent(),
    this.coverageUnit = const Value.absent(),
    this.dayRate = const Value.absent(),
    this.dayRateTo = const Value.absent(),
    this.dayRateKind = const Value.absent(),
    this.originalAmount = const Value.absent(),
    this.originalCurrency = const Value.absent(),
    this.originalRate = const Value.absent(),
    this.originalRateKind = const Value.absent(),
    this.localTime = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.tripId = const Value.absent(),
    this.oneOff = const Value.absent(),
    this.recurringRuleId = const Value.absent(),
    this.estimated = const Value.absent(),
    this.debitCardId = const Value.absent(),
    this.installmentPlanId = const Value.absent(),
    this.installmentIndex = const Value.absent(),
    this.personId = const Value.absent(),
    this.billId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntriesCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required EntryType type,
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.refundOfEntryId = const Value.absent(),
    required String paidDate,
    this.coverageStart = const Value.absent(),
    this.coverageEnd = const Value.absent(),
    this.coverageUnit = const Value.absent(),
    this.dayRate = const Value.absent(),
    this.dayRateTo = const Value.absent(),
    this.dayRateKind = const Value.absent(),
    this.originalAmount = const Value.absent(),
    this.originalCurrency = const Value.absent(),
    this.originalRate = const Value.absent(),
    this.originalRateKind = const Value.absent(),
    this.localTime = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.tripId = const Value.absent(),
    this.oneOff = const Value.absent(),
    this.recurringRuleId = const Value.absent(),
    this.estimated = const Value.absent(),
    this.debitCardId = const Value.absent(),
    this.installmentPlanId = const Value.absent(),
    this.installmentIndex = const Value.absent(),
    this.personId = const Value.absent(),
    this.billId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       type = Value(type),
       paidDate = Value(paidDate);
  static Insertable<Entry> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? type,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? status,
    Expression<String>? categoryId,
    Expression<String>? refundOfEntryId,
    Expression<String>? paidDate,
    Expression<String>? coverageStart,
    Expression<String>? coverageEnd,
    Expression<String>? coverageUnit,
    Expression<String>? dayRate,
    Expression<String>? dayRateTo,
    Expression<String>? dayRateKind,
    Expression<int>? originalAmount,
    Expression<String>? originalCurrency,
    Expression<String>? originalRate,
    Expression<String>? originalRateKind,
    Expression<String>? localTime,
    Expression<String>? timeZone,
    Expression<String>? tripId,
    Expression<bool>? oneOff,
    Expression<String>? recurringRuleId,
    Expression<bool>? estimated,
    Expression<String>? debitCardId,
    Expression<String>? installmentPlanId,
    Expression<int>? installmentIndex,
    Expression<String>? personId,
    Expression<String>? billId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (type != null) 'type': type,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (status != null) 'status': status,
      if (categoryId != null) 'category_id': categoryId,
      if (refundOfEntryId != null) 'refund_of_entry_id': refundOfEntryId,
      if (paidDate != null) 'paid_date': paidDate,
      if (coverageStart != null) 'coverage_start': coverageStart,
      if (coverageEnd != null) 'coverage_end': coverageEnd,
      if (coverageUnit != null) 'coverage_unit': coverageUnit,
      if (dayRate != null) 'day_rate': dayRate,
      if (dayRateTo != null) 'day_rate_to': dayRateTo,
      if (dayRateKind != null) 'day_rate_kind': dayRateKind,
      if (originalAmount != null) 'original_amount': originalAmount,
      if (originalCurrency != null) 'original_currency': originalCurrency,
      if (originalRate != null) 'original_rate': originalRate,
      if (originalRateKind != null) 'original_rate_kind': originalRateKind,
      if (localTime != null) 'local_time': localTime,
      if (timeZone != null) 'time_zone': timeZone,
      if (tripId != null) 'trip_id': tripId,
      if (oneOff != null) 'one_off': oneOff,
      if (recurringRuleId != null) 'recurring_rule_id': recurringRuleId,
      if (estimated != null) 'estimated': estimated,
      if (debitCardId != null) 'debit_card_id': debitCardId,
      if (installmentPlanId != null) 'installment_plan_id': installmentPlanId,
      if (installmentIndex != null) 'installment_index': installmentIndex,
      if (personId != null) 'person_id': personId,
      if (billId != null) 'bill_id': billId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<EntryType>? type,
    Value<String>? title,
    Value<String?>? description,
    Value<EntryStatus>? status,
    Value<String?>? categoryId,
    Value<String?>? refundOfEntryId,
    Value<String>? paidDate,
    Value<String?>? coverageStart,
    Value<String?>? coverageEnd,
    Value<CoverageUnit?>? coverageUnit,
    Value<String?>? dayRate,
    Value<String?>? dayRateTo,
    Value<RateKind?>? dayRateKind,
    Value<int?>? originalAmount,
    Value<String?>? originalCurrency,
    Value<String?>? originalRate,
    Value<RateKind?>? originalRateKind,
    Value<String?>? localTime,
    Value<String?>? timeZone,
    Value<String?>? tripId,
    Value<bool>? oneOff,
    Value<String?>? recurringRuleId,
    Value<bool>? estimated,
    Value<String?>? debitCardId,
    Value<String?>? installmentPlanId,
    Value<int?>? installmentIndex,
    Value<String?>? personId,
    Value<String?>? billId,
    Value<int>? rowid,
  }) {
    return EntriesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      categoryId: categoryId ?? this.categoryId,
      refundOfEntryId: refundOfEntryId ?? this.refundOfEntryId,
      paidDate: paidDate ?? this.paidDate,
      coverageStart: coverageStart ?? this.coverageStart,
      coverageEnd: coverageEnd ?? this.coverageEnd,
      coverageUnit: coverageUnit ?? this.coverageUnit,
      dayRate: dayRate ?? this.dayRate,
      dayRateTo: dayRateTo ?? this.dayRateTo,
      dayRateKind: dayRateKind ?? this.dayRateKind,
      originalAmount: originalAmount ?? this.originalAmount,
      originalCurrency: originalCurrency ?? this.originalCurrency,
      originalRate: originalRate ?? this.originalRate,
      originalRateKind: originalRateKind ?? this.originalRateKind,
      localTime: localTime ?? this.localTime,
      timeZone: timeZone ?? this.timeZone,
      tripId: tripId ?? this.tripId,
      oneOff: oneOff ?? this.oneOff,
      recurringRuleId: recurringRuleId ?? this.recurringRuleId,
      estimated: estimated ?? this.estimated,
      debitCardId: debitCardId ?? this.debitCardId,
      installmentPlanId: installmentPlanId ?? this.installmentPlanId,
      installmentIndex: installmentIndex ?? this.installmentIndex,
      personId: personId ?? this.personId,
      billId: billId ?? this.billId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $EntriesTable.$convertertype.toSql(type.value),
      );
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $EntriesTable.$converterstatus.toSql(status.value),
      );
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (refundOfEntryId.present) {
      map['refund_of_entry_id'] = Variable<String>(refundOfEntryId.value);
    }
    if (paidDate.present) {
      map['paid_date'] = Variable<String>(paidDate.value);
    }
    if (coverageStart.present) {
      map['coverage_start'] = Variable<String>(coverageStart.value);
    }
    if (coverageEnd.present) {
      map['coverage_end'] = Variable<String>(coverageEnd.value);
    }
    if (coverageUnit.present) {
      map['coverage_unit'] = Variable<String>(
        $EntriesTable.$convertercoverageUnitn.toSql(coverageUnit.value),
      );
    }
    if (dayRate.present) {
      map['day_rate'] = Variable<String>(dayRate.value);
    }
    if (dayRateTo.present) {
      map['day_rate_to'] = Variable<String>(dayRateTo.value);
    }
    if (dayRateKind.present) {
      map['day_rate_kind'] = Variable<String>(
        $EntriesTable.$converterdayRateKindn.toSql(dayRateKind.value),
      );
    }
    if (originalAmount.present) {
      map['original_amount'] = Variable<int>(originalAmount.value);
    }
    if (originalCurrency.present) {
      map['original_currency'] = Variable<String>(originalCurrency.value);
    }
    if (originalRate.present) {
      map['original_rate'] = Variable<String>(originalRate.value);
    }
    if (originalRateKind.present) {
      map['original_rate_kind'] = Variable<String>(
        $EntriesTable.$converteroriginalRateKindn.toSql(originalRateKind.value),
      );
    }
    if (localTime.present) {
      map['local_time'] = Variable<String>(localTime.value);
    }
    if (timeZone.present) {
      map['time_zone'] = Variable<String>(timeZone.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (oneOff.present) {
      map['one_off'] = Variable<bool>(oneOff.value);
    }
    if (recurringRuleId.present) {
      map['recurring_rule_id'] = Variable<String>(recurringRuleId.value);
    }
    if (estimated.present) {
      map['estimated'] = Variable<bool>(estimated.value);
    }
    if (debitCardId.present) {
      map['debit_card_id'] = Variable<String>(debitCardId.value);
    }
    if (installmentPlanId.present) {
      map['installment_plan_id'] = Variable<String>(installmentPlanId.value);
    }
    if (installmentIndex.present) {
      map['installment_index'] = Variable<int>(installmentIndex.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntriesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('categoryId: $categoryId, ')
          ..write('refundOfEntryId: $refundOfEntryId, ')
          ..write('paidDate: $paidDate, ')
          ..write('coverageStart: $coverageStart, ')
          ..write('coverageEnd: $coverageEnd, ')
          ..write('coverageUnit: $coverageUnit, ')
          ..write('dayRate: $dayRate, ')
          ..write('dayRateTo: $dayRateTo, ')
          ..write('dayRateKind: $dayRateKind, ')
          ..write('originalAmount: $originalAmount, ')
          ..write('originalCurrency: $originalCurrency, ')
          ..write('originalRate: $originalRate, ')
          ..write('originalRateKind: $originalRateKind, ')
          ..write('localTime: $localTime, ')
          ..write('timeZone: $timeZone, ')
          ..write('tripId: $tripId, ')
          ..write('oneOff: $oneOff, ')
          ..write('recurringRuleId: $recurringRuleId, ')
          ..write('estimated: $estimated, ')
          ..write('debitCardId: $debitCardId, ')
          ..write('installmentPlanId: $installmentPlanId, ')
          ..write('installmentIndex: $installmentIndex, ')
          ..write('personId: $personId, ')
          ..write('billId: $billId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EntryTagsTable extends EntryTags
    with TableInfo<$EntryTagsTable, EntryTag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntryTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES entries (id)',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<String> tagId = GeneratedColumn<String>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tags (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [entryId, tagId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entry_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryTag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId, tagId};
  @override
  EntryTag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryTag(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_id'],
      )!,
    );
  }

  @override
  $EntryTagsTable createAlias(String alias) {
    return $EntryTagsTable(attachedDatabase, alias);
  }
}

class EntryTag extends DataClass implements Insertable<EntryTag> {
  final String entryId;
  final String tagId;
  const EntryTag({required this.entryId, required this.tagId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['tag_id'] = Variable<String>(tagId);
    return map;
  }

  EntryTagsCompanion toCompanion(bool nullToAbsent) {
    return EntryTagsCompanion(entryId: Value(entryId), tagId: Value(tagId));
  }

  factory EntryTag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryTag(
      entryId: serializer.fromJson<String>(json['entryId']),
      tagId: serializer.fromJson<String>(json['tagId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'tagId': serializer.toJson<String>(tagId),
    };
  }

  EntryTag copyWith({String? entryId, String? tagId}) =>
      EntryTag(entryId: entryId ?? this.entryId, tagId: tagId ?? this.tagId);
  EntryTag copyWithCompanion(EntryTagsCompanion data) {
    return EntryTag(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryTag(')
          ..write('entryId: $entryId, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entryId, tagId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryTag &&
          other.entryId == this.entryId &&
          other.tagId == this.tagId);
}

class EntryTagsCompanion extends UpdateCompanion<EntryTag> {
  final Value<String> entryId;
  final Value<String> tagId;
  final Value<int> rowid;
  const EntryTagsCompanion({
    this.entryId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EntryTagsCompanion.insert({
    required String entryId,
    required String tagId,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       tagId = Value(tagId);
  static Insertable<EntryTag> custom({
    Expression<String>? entryId,
    Expression<String>? tagId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (tagId != null) 'tag_id': tagId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EntryTagsCompanion copyWith({
    Value<String>? entryId,
    Value<String>? tagId,
    Value<int>? rowid,
  }) {
    return EntryTagsCompanion(
      entryId: entryId ?? this.entryId,
      tagId: tagId ?? this.tagId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<String>(tagId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntryTagsCompanion(')
          ..write('entryId: $entryId, ')
          ..write('tagId: $tagId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringRulesTable extends RecurringRules
    with TableInfo<$RecurringRulesTable, RuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryType, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryType>($RecurringRulesTable.$converterkind);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<RecurrenceUnit, String> unit =
      GeneratedColumn<String>(
        'unit',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RecurrenceUnit>($RecurringRulesTable.$converterunit);
  static const VerificationMeta _everyMeta = const VerificationMeta('every');
  @override
  late final GeneratedColumn<int> every = GeneratedColumn<int>(
    'every',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _estimatedMeta = const VerificationMeta(
    'estimated',
  );
  @override
  late final GeneratedColumn<bool> estimated = GeneratedColumn<bool>(
    'estimated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("estimated" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _remindDaysBeforeMeta = const VerificationMeta(
    'remindDaysBefore',
  );
  @override
  late final GeneratedColumn<int> remindDaysBefore = GeneratedColumn<int>(
    'remind_days_before',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _editedOnMeta = const VerificationMeta(
    'editedOn',
  );
  @override
  late final GeneratedColumn<String> editedOn = GeneratedColumn<String>(
    'edited_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    kind,
    name,
    accountId,
    amount,
    currency,
    categoryId,
    unit,
    every,
    startDate,
    estimated,
    remindDaysBefore,
    editedOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<RuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('every')) {
      context.handle(
        _everyMeta,
        every.isAcceptableOrUnknown(data['every']!, _everyMeta),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('estimated')) {
      context.handle(
        _estimatedMeta,
        estimated.isAcceptableOrUnknown(data['estimated']!, _estimatedMeta),
      );
    }
    if (data.containsKey('remind_days_before')) {
      context.handle(
        _remindDaysBeforeMeta,
        remindDaysBefore.isAcceptableOrUnknown(
          data['remind_days_before']!,
          _remindDaysBeforeMeta,
        ),
      );
    }
    if (data.containsKey('edited_on')) {
      context.handle(
        _editedOnMeta,
        editedOn.isAcceptableOrUnknown(data['edited_on']!, _editedOnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RuleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      kind: $RecurringRulesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      unit: $RecurringRulesTable.$converterunit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}unit'],
        )!,
      ),
      every: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}every'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      )!,
      estimated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}estimated'],
      )!,
      remindDaysBefore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remind_days_before'],
      ),
      editedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}edited_on'],
      ),
    );
  }

  @override
  $RecurringRulesTable createAlias(String alias) {
    return $RecurringRulesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntryType, String, String> $converterkind =
      const EnumNameConverter<EntryType>(EntryType.values);
  static JsonTypeConverter2<RecurrenceUnit, String, String> $converterunit =
      const EnumNameConverter<RecurrenceUnit>(RecurrenceUnit.values);
}

class RuleRow extends DataClass implements Insertable<RuleRow> {
  final String id;
  final String hlc;
  final bool deleted;

  /// [EntryType.expense] or [EntryType.income].
  final EntryType kind;
  final String name;
  final String accountId;

  /// Always above zero, in the currency's smallest unit; an estimate when
  /// [estimated].
  final int amount;
  final String currency;

  /// An Expense's Category; null for Income.
  final String? categoryId;
  final RecurrenceUnit unit;
  final int every;

  /// The first occurrence, as `yyyy-mm-dd`. Every date is worked out from it.
  final String startDate;
  final bool estimated;

  /// How many days before an occurrence the reminder fires; null for none.
  final int? remindDaysBefore;

  /// The day the rule was last edited, as `yyyy-mm-dd`; null if never. No
  /// occurrence is made for a period before that day's (ADR 0023).
  final String? editedOn;
  const RuleRow({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.kind,
    required this.name,
    required this.accountId,
    required this.amount,
    required this.currency,
    this.categoryId,
    required this.unit,
    required this.every,
    required this.startDate,
    required this.estimated,
    this.remindDaysBefore,
    this.editedOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    {
      map['kind'] = Variable<String>(
        $RecurringRulesTable.$converterkind.toSql(kind),
      );
    }
    map['name'] = Variable<String>(name);
    map['account_id'] = Variable<String>(accountId);
    map['amount'] = Variable<int>(amount);
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    {
      map['unit'] = Variable<String>(
        $RecurringRulesTable.$converterunit.toSql(unit),
      );
    }
    map['every'] = Variable<int>(every);
    map['start_date'] = Variable<String>(startDate);
    map['estimated'] = Variable<bool>(estimated);
    if (!nullToAbsent || remindDaysBefore != null) {
      map['remind_days_before'] = Variable<int>(remindDaysBefore);
    }
    if (!nullToAbsent || editedOn != null) {
      map['edited_on'] = Variable<String>(editedOn);
    }
    return map;
  }

  RecurringRulesCompanion toCompanion(bool nullToAbsent) {
    return RecurringRulesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      kind: Value(kind),
      name: Value(name),
      accountId: Value(accountId),
      amount: Value(amount),
      currency: Value(currency),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      unit: Value(unit),
      every: Value(every),
      startDate: Value(startDate),
      estimated: Value(estimated),
      remindDaysBefore: remindDaysBefore == null && nullToAbsent
          ? const Value.absent()
          : Value(remindDaysBefore),
      editedOn: editedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(editedOn),
    );
  }

  factory RuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RuleRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      kind: $RecurringRulesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      name: serializer.fromJson<String>(json['name']),
      accountId: serializer.fromJson<String>(json['accountId']),
      amount: serializer.fromJson<int>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      unit: $RecurringRulesTable.$converterunit.fromJson(
        serializer.fromJson<String>(json['unit']),
      ),
      every: serializer.fromJson<int>(json['every']),
      startDate: serializer.fromJson<String>(json['startDate']),
      estimated: serializer.fromJson<bool>(json['estimated']),
      remindDaysBefore: serializer.fromJson<int?>(json['remindDaysBefore']),
      editedOn: serializer.fromJson<String?>(json['editedOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'kind': serializer.toJson<String>(
        $RecurringRulesTable.$converterkind.toJson(kind),
      ),
      'name': serializer.toJson<String>(name),
      'accountId': serializer.toJson<String>(accountId),
      'amount': serializer.toJson<int>(amount),
      'currency': serializer.toJson<String>(currency),
      'categoryId': serializer.toJson<String?>(categoryId),
      'unit': serializer.toJson<String>(
        $RecurringRulesTable.$converterunit.toJson(unit),
      ),
      'every': serializer.toJson<int>(every),
      'startDate': serializer.toJson<String>(startDate),
      'estimated': serializer.toJson<bool>(estimated),
      'remindDaysBefore': serializer.toJson<int?>(remindDaysBefore),
      'editedOn': serializer.toJson<String?>(editedOn),
    };
  }

  RuleRow copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    EntryType? kind,
    String? name,
    String? accountId,
    int? amount,
    String? currency,
    Value<String?> categoryId = const Value.absent(),
    RecurrenceUnit? unit,
    int? every,
    String? startDate,
    bool? estimated,
    Value<int?> remindDaysBefore = const Value.absent(),
    Value<String?> editedOn = const Value.absent(),
  }) => RuleRow(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    accountId: accountId ?? this.accountId,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    unit: unit ?? this.unit,
    every: every ?? this.every,
    startDate: startDate ?? this.startDate,
    estimated: estimated ?? this.estimated,
    remindDaysBefore: remindDaysBefore.present
        ? remindDaysBefore.value
        : this.remindDaysBefore,
    editedOn: editedOn.present ? editedOn.value : this.editedOn,
  );
  RuleRow copyWithCompanion(RecurringRulesCompanion data) {
    return RuleRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      unit: data.unit.present ? data.unit.value : this.unit,
      every: data.every.present ? data.every.value : this.every,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      estimated: data.estimated.present ? data.estimated.value : this.estimated,
      remindDaysBefore: data.remindDaysBefore.present
          ? data.remindDaysBefore.value
          : this.remindDaysBefore,
      editedOn: data.editedOn.present ? data.editedOn.value : this.editedOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RuleRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('accountId: $accountId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('categoryId: $categoryId, ')
          ..write('unit: $unit, ')
          ..write('every: $every, ')
          ..write('startDate: $startDate, ')
          ..write('estimated: $estimated, ')
          ..write('remindDaysBefore: $remindDaysBefore, ')
          ..write('editedOn: $editedOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hlc,
    deleted,
    kind,
    name,
    accountId,
    amount,
    currency,
    categoryId,
    unit,
    every,
    startDate,
    estimated,
    remindDaysBefore,
    editedOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RuleRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.accountId == this.accountId &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.categoryId == this.categoryId &&
          other.unit == this.unit &&
          other.every == this.every &&
          other.startDate == this.startDate &&
          other.estimated == this.estimated &&
          other.remindDaysBefore == this.remindDaysBefore &&
          other.editedOn == this.editedOn);
}

class RecurringRulesCompanion extends UpdateCompanion<RuleRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<EntryType> kind;
  final Value<String> name;
  final Value<String> accountId;
  final Value<int> amount;
  final Value<String> currency;
  final Value<String?> categoryId;
  final Value<RecurrenceUnit> unit;
  final Value<int> every;
  final Value<String> startDate;
  final Value<bool> estimated;
  final Value<int?> remindDaysBefore;
  final Value<String?> editedOn;
  final Value<int> rowid;
  const RecurringRulesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.unit = const Value.absent(),
    this.every = const Value.absent(),
    this.startDate = const Value.absent(),
    this.estimated = const Value.absent(),
    this.remindDaysBefore = const Value.absent(),
    this.editedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringRulesCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required EntryType kind,
    required String name,
    required String accountId,
    required int amount,
    required String currency,
    this.categoryId = const Value.absent(),
    required RecurrenceUnit unit,
    this.every = const Value.absent(),
    required String startDate,
    this.estimated = const Value.absent(),
    this.remindDaysBefore = const Value.absent(),
    this.editedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       kind = Value(kind),
       name = Value(name),
       accountId = Value(accountId),
       amount = Value(amount),
       currency = Value(currency),
       unit = Value(unit),
       startDate = Value(startDate);
  static Insertable<RuleRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? accountId,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<String>? categoryId,
    Expression<String>? unit,
    Expression<int>? every,
    Expression<String>? startDate,
    Expression<bool>? estimated,
    Expression<int>? remindDaysBefore,
    Expression<String>? editedOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (accountId != null) 'account_id': accountId,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (categoryId != null) 'category_id': categoryId,
      if (unit != null) 'unit': unit,
      if (every != null) 'every': every,
      if (startDate != null) 'start_date': startDate,
      if (estimated != null) 'estimated': estimated,
      if (remindDaysBefore != null) 'remind_days_before': remindDaysBefore,
      if (editedOn != null) 'edited_on': editedOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringRulesCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<EntryType>? kind,
    Value<String>? name,
    Value<String>? accountId,
    Value<int>? amount,
    Value<String>? currency,
    Value<String?>? categoryId,
    Value<RecurrenceUnit>? unit,
    Value<int>? every,
    Value<String>? startDate,
    Value<bool>? estimated,
    Value<int?>? remindDaysBefore,
    Value<String?>? editedOn,
    Value<int>? rowid,
  }) {
    return RecurringRulesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      accountId: accountId ?? this.accountId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      categoryId: categoryId ?? this.categoryId,
      unit: unit ?? this.unit,
      every: every ?? this.every,
      startDate: startDate ?? this.startDate,
      estimated: estimated ?? this.estimated,
      remindDaysBefore: remindDaysBefore ?? this.remindDaysBefore,
      editedOn: editedOn ?? this.editedOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $RecurringRulesTable.$converterkind.toSql(kind.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(
        $RecurringRulesTable.$converterunit.toSql(unit.value),
      );
    }
    if (every.present) {
      map['every'] = Variable<int>(every.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (estimated.present) {
      map['estimated'] = Variable<bool>(estimated.value);
    }
    if (remindDaysBefore.present) {
      map['remind_days_before'] = Variable<int>(remindDaysBefore.value);
    }
    if (editedOn.present) {
      map['edited_on'] = Variable<String>(editedOn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringRulesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('accountId: $accountId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('categoryId: $categoryId, ')
          ..write('unit: $unit, ')
          ..write('every: $every, ')
          ..write('startDate: $startDate, ')
          ..write('estimated: $estimated, ')
          ..write('remindDaysBefore: $remindDaysBefore, ')
          ..write('editedOn: $editedOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InstallmentPlansTable extends InstallmentPlans
    with TableInfo<$InstallmentPlansTable, InstallmentPlanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstallmentPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _principalMeta = const VerificationMeta(
    'principal',
  );
  @override
  late final GeneratedColumn<int> principal = GeneratedColumn<int>(
    'principal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateBpMeta = const VerificationMeta('rateBp');
  @override
  late final GeneratedColumn<int> rateBp = GeneratedColumn<int>(
    'rate_bp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FinancingMethod, String>
  rateType = GeneratedColumn<String>(
    'rate_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<FinancingMethod>($InstallmentPlansTable.$converterrateType);
  @override
  late final GeneratedColumnWithTypeConverter<RateBasis, String> rateBasis =
      GeneratedColumn<String>(
        'rate_basis',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(RateBasis.annual.name),
      ).withConverter<RateBasis>($InstallmentPlansTable.$converterrateBasis);
  static const VerificationMeta _monthsMeta = const VerificationMeta('months');
  @override
  late final GeneratedColumn<int> months = GeneratedColumn<int>(
    'months',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstDueMeta = const VerificationMeta(
    'firstDue',
  );
  @override
  late final GeneratedColumn<String> firstDue = GeneratedColumn<String>(
    'first_due',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _purchaseAmountMeta = const VerificationMeta(
    'purchaseAmount',
  );
  @override
  late final GeneratedColumn<int> purchaseAmount = GeneratedColumn<int>(
    'purchase_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _purchaseCurrencyMeta = const VerificationMeta(
    'purchaseCurrency',
  );
  @override
  late final GeneratedColumn<String> purchaseCurrency = GeneratedColumn<String>(
    'purchase_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _purchaseDateMeta = const VerificationMeta(
    'purchaseDate',
  );
  @override
  late final GeneratedColumn<String> purchaseDate = GeneratedColumn<String>(
    'purchase_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _exchangeRateMeta = const VerificationMeta(
    'exchangeRate',
  );
  @override
  late final GeneratedColumn<String> exchangeRate = GeneratedColumn<String>(
    'exchange_rate',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<RateKind?, String>
  exchangeRateKind =
      GeneratedColumn<String>(
        'exchange_rate_kind',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<RateKind?>(
        $InstallmentPlansTable.$converterexchangeRateKindn,
      );
  static const VerificationMeta _exchangeRateEffectiveDateMeta =
      const VerificationMeta('exchangeRateEffectiveDate');
  @override
  late final GeneratedColumn<String> exchangeRateEffectiveDate =
      GeneratedColumn<String>(
        'exchange_rate_effective_date',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _exchangeRateRecordedDateMeta =
      const VerificationMeta('exchangeRateRecordedDate');
  @override
  late final GeneratedColumn<String> exchangeRateRecordedDate =
      GeneratedColumn<String>(
        'exchange_rate_recorded_date',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  late final GeneratedColumnWithTypeConverter<SchedulePolicyKind, String>
  policyKind =
      GeneratedColumn<String>(
        'policy_kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(SchedulePolicyKind.simple.name),
      ).withConverter<SchedulePolicyKind>(
        $InstallmentPlansTable.$converterpolicyKind,
      );
  static const VerificationMeta _requestDateMeta = const VerificationMeta(
    'requestDate',
  );
  @override
  late final GeneratedColumn<String> requestDate = GeneratedColumn<String>(
    'request_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _graceDaysPrincipalMeta =
      const VerificationMeta('graceDaysPrincipal');
  @override
  late final GeneratedColumn<int> graceDaysPrincipal = GeneratedColumn<int>(
    'grace_days_principal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _graceDaysCommissionMeta =
      const VerificationMeta('graceDaysCommission');
  @override
  late final GeneratedColumn<int> graceDaysCommission = GeneratedColumn<int>(
    'grace_days_commission',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    name,
    principal,
    currency,
    rateBp,
    rateType,
    rateBasis,
    months,
    firstDue,
    accountId,
    purchaseAmount,
    purchaseCurrency,
    purchaseDate,
    exchangeRate,
    exchangeRateKind,
    exchangeRateEffectiveDate,
    exchangeRateRecordedDate,
    policyKind,
    requestDate,
    graceDaysPrincipal,
    graceDaysCommission,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'installment_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<InstallmentPlanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('principal')) {
      context.handle(
        _principalMeta,
        principal.isAcceptableOrUnknown(data['principal']!, _principalMeta),
      );
    } else if (isInserting) {
      context.missing(_principalMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('rate_bp')) {
      context.handle(
        _rateBpMeta,
        rateBp.isAcceptableOrUnknown(data['rate_bp']!, _rateBpMeta),
      );
    } else if (isInserting) {
      context.missing(_rateBpMeta);
    }
    if (data.containsKey('months')) {
      context.handle(
        _monthsMeta,
        months.isAcceptableOrUnknown(data['months']!, _monthsMeta),
      );
    } else if (isInserting) {
      context.missing(_monthsMeta);
    }
    if (data.containsKey('first_due')) {
      context.handle(
        _firstDueMeta,
        firstDue.isAcceptableOrUnknown(data['first_due']!, _firstDueMeta),
      );
    } else if (isInserting) {
      context.missing(_firstDueMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('purchase_amount')) {
      context.handle(
        _purchaseAmountMeta,
        purchaseAmount.isAcceptableOrUnknown(
          data['purchase_amount']!,
          _purchaseAmountMeta,
        ),
      );
    }
    if (data.containsKey('purchase_currency')) {
      context.handle(
        _purchaseCurrencyMeta,
        purchaseCurrency.isAcceptableOrUnknown(
          data['purchase_currency']!,
          _purchaseCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('purchase_date')) {
      context.handle(
        _purchaseDateMeta,
        purchaseDate.isAcceptableOrUnknown(
          data['purchase_date']!,
          _purchaseDateMeta,
        ),
      );
    }
    if (data.containsKey('exchange_rate')) {
      context.handle(
        _exchangeRateMeta,
        exchangeRate.isAcceptableOrUnknown(
          data['exchange_rate']!,
          _exchangeRateMeta,
        ),
      );
    }
    if (data.containsKey('exchange_rate_effective_date')) {
      context.handle(
        _exchangeRateEffectiveDateMeta,
        exchangeRateEffectiveDate.isAcceptableOrUnknown(
          data['exchange_rate_effective_date']!,
          _exchangeRateEffectiveDateMeta,
        ),
      );
    }
    if (data.containsKey('exchange_rate_recorded_date')) {
      context.handle(
        _exchangeRateRecordedDateMeta,
        exchangeRateRecordedDate.isAcceptableOrUnknown(
          data['exchange_rate_recorded_date']!,
          _exchangeRateRecordedDateMeta,
        ),
      );
    }
    if (data.containsKey('request_date')) {
      context.handle(
        _requestDateMeta,
        requestDate.isAcceptableOrUnknown(
          data['request_date']!,
          _requestDateMeta,
        ),
      );
    }
    if (data.containsKey('grace_days_principal')) {
      context.handle(
        _graceDaysPrincipalMeta,
        graceDaysPrincipal.isAcceptableOrUnknown(
          data['grace_days_principal']!,
          _graceDaysPrincipalMeta,
        ),
      );
    }
    if (data.containsKey('grace_days_commission')) {
      context.handle(
        _graceDaysCommissionMeta,
        graceDaysCommission.isAcceptableOrUnknown(
          data['grace_days_commission']!,
          _graceDaysCommissionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InstallmentPlanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InstallmentPlanRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      principal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}principal'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      rateBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rate_bp'],
      )!,
      rateType: $InstallmentPlansTable.$converterrateType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}rate_type'],
        )!,
      ),
      rateBasis: $InstallmentPlansTable.$converterrateBasis.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}rate_basis'],
        )!,
      ),
      months: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}months'],
      )!,
      firstDue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}first_due'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      purchaseAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}purchase_amount'],
      ),
      purchaseCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}purchase_currency'],
      ),
      purchaseDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}purchase_date'],
      ),
      exchangeRate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exchange_rate'],
      ),
      exchangeRateKind: $InstallmentPlansTable.$converterexchangeRateKindn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}exchange_rate_kind'],
            ),
          ),
      exchangeRateEffectiveDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exchange_rate_effective_date'],
      ),
      exchangeRateRecordedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exchange_rate_recorded_date'],
      ),
      policyKind: $InstallmentPlansTable.$converterpolicyKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}policy_kind'],
        )!,
      ),
      requestDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_date'],
      ),
      graceDaysPrincipal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grace_days_principal'],
      )!,
      graceDaysCommission: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}grace_days_commission'],
      )!,
    );
  }

  @override
  $InstallmentPlansTable createAlias(String alias) {
    return $InstallmentPlansTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FinancingMethod, String, String>
  $converterrateType = const EnumNameConverter<FinancingMethod>(
    FinancingMethod.values,
  );
  static JsonTypeConverter2<RateBasis, String, String> $converterrateBasis =
      const EnumNameConverter<RateBasis>(RateBasis.values);
  static JsonTypeConverter2<RateKind, String, String>
  $converterexchangeRateKind = const EnumNameConverter<RateKind>(
    RateKind.values,
  );
  static JsonTypeConverter2<RateKind?, String?, String?>
  $converterexchangeRateKindn = JsonTypeConverter2.asNullable(
    $converterexchangeRateKind,
  );
  static JsonTypeConverter2<SchedulePolicyKind, String, String>
  $converterpolicyKind = const EnumNameConverter<SchedulePolicyKind>(
    SchedulePolicyKind.values,
  );
}

class InstallmentPlanRow extends DataClass
    implements Insertable<InstallmentPlanRow> {
  final String id;
  final String hlc;
  final bool deleted;
  final String name;

  /// In the currency's smallest unit.
  final int principal;
  final String currency;

  /// The quoted rate in basis points (hundredths of a percent): 18% is 1800,
  /// 8.45% is 845. 0 to 40000.
  final int rateBp;

  /// How the cost is charged. The column keeps the old name so a plan saved
  /// as a flat or reducing rate type stays readable (ADR 0038).
  final FinancingMethod rateType;

  /// What the quoted rate is quoted against: annual for every plan saved
  /// before rate bases existed (ADR 0038).
  final RateBasis rateBasis;

  /// How many monthly Installments the plan has.
  final int months;

  /// The first due date, as `yyyy-mm-dd`. Later ones are months from it.
  final String firstDue;

  /// The Account the plan is charged to: its currency is the plan's.
  final String accountId;

  /// The original purchase amount in [purchaseCurrency]'s smallest unit, and
  /// its currency, when the purchase was made in another currency than the
  /// plan is repaid in (ADR 0039). Both null for a same-currency plan.
  final int? purchaseAmount;
  final String? purchaseCurrency;

  /// The day the purchase was made. Null for a same-currency plan.
  final String? purchaseDate;

  /// The exchange rate the purchase was converted at, kept as an exact
  /// decimal (ADR 0017) and never re-derived (ADR 0039). Null for a
  /// same-currency plan. All four rate columns are set together, or none.
  final String? exchangeRate;
  final RateKind? exchangeRateKind;
  final String? exchangeRateEffectiveDate;
  final String? exchangeRateRecordedDate;

  /// The plan's schedule policy (ADR 0040): how it posts and when it falls
  /// due. `simple` for a plan saved before policies existed. The request date
  /// drives the NBE preset; the grace days shift the due date, independent
  /// for the principal and for the commission.
  final SchedulePolicyKind policyKind;
  final String? requestDate;
  final int graceDaysPrincipal;
  final int graceDaysCommission;
  const InstallmentPlanRow({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.name,
    required this.principal,
    required this.currency,
    required this.rateBp,
    required this.rateType,
    required this.rateBasis,
    required this.months,
    required this.firstDue,
    required this.accountId,
    this.purchaseAmount,
    this.purchaseCurrency,
    this.purchaseDate,
    this.exchangeRate,
    this.exchangeRateKind,
    this.exchangeRateEffectiveDate,
    this.exchangeRateRecordedDate,
    required this.policyKind,
    this.requestDate,
    required this.graceDaysPrincipal,
    required this.graceDaysCommission,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['name'] = Variable<String>(name);
    map['principal'] = Variable<int>(principal);
    map['currency'] = Variable<String>(currency);
    map['rate_bp'] = Variable<int>(rateBp);
    {
      map['rate_type'] = Variable<String>(
        $InstallmentPlansTable.$converterrateType.toSql(rateType),
      );
    }
    {
      map['rate_basis'] = Variable<String>(
        $InstallmentPlansTable.$converterrateBasis.toSql(rateBasis),
      );
    }
    map['months'] = Variable<int>(months);
    map['first_due'] = Variable<String>(firstDue);
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || purchaseAmount != null) {
      map['purchase_amount'] = Variable<int>(purchaseAmount);
    }
    if (!nullToAbsent || purchaseCurrency != null) {
      map['purchase_currency'] = Variable<String>(purchaseCurrency);
    }
    if (!nullToAbsent || purchaseDate != null) {
      map['purchase_date'] = Variable<String>(purchaseDate);
    }
    if (!nullToAbsent || exchangeRate != null) {
      map['exchange_rate'] = Variable<String>(exchangeRate);
    }
    if (!nullToAbsent || exchangeRateKind != null) {
      map['exchange_rate_kind'] = Variable<String>(
        $InstallmentPlansTable.$converterexchangeRateKindn.toSql(
          exchangeRateKind,
        ),
      );
    }
    if (!nullToAbsent || exchangeRateEffectiveDate != null) {
      map['exchange_rate_effective_date'] = Variable<String>(
        exchangeRateEffectiveDate,
      );
    }
    if (!nullToAbsent || exchangeRateRecordedDate != null) {
      map['exchange_rate_recorded_date'] = Variable<String>(
        exchangeRateRecordedDate,
      );
    }
    {
      map['policy_kind'] = Variable<String>(
        $InstallmentPlansTable.$converterpolicyKind.toSql(policyKind),
      );
    }
    if (!nullToAbsent || requestDate != null) {
      map['request_date'] = Variable<String>(requestDate);
    }
    map['grace_days_principal'] = Variable<int>(graceDaysPrincipal);
    map['grace_days_commission'] = Variable<int>(graceDaysCommission);
    return map;
  }

  InstallmentPlansCompanion toCompanion(bool nullToAbsent) {
    return InstallmentPlansCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      name: Value(name),
      principal: Value(principal),
      currency: Value(currency),
      rateBp: Value(rateBp),
      rateType: Value(rateType),
      rateBasis: Value(rateBasis),
      months: Value(months),
      firstDue: Value(firstDue),
      accountId: Value(accountId),
      purchaseAmount: purchaseAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(purchaseAmount),
      purchaseCurrency: purchaseCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(purchaseCurrency),
      purchaseDate: purchaseDate == null && nullToAbsent
          ? const Value.absent()
          : Value(purchaseDate),
      exchangeRate: exchangeRate == null && nullToAbsent
          ? const Value.absent()
          : Value(exchangeRate),
      exchangeRateKind: exchangeRateKind == null && nullToAbsent
          ? const Value.absent()
          : Value(exchangeRateKind),
      exchangeRateEffectiveDate:
          exchangeRateEffectiveDate == null && nullToAbsent
          ? const Value.absent()
          : Value(exchangeRateEffectiveDate),
      exchangeRateRecordedDate: exchangeRateRecordedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(exchangeRateRecordedDate),
      policyKind: Value(policyKind),
      requestDate: requestDate == null && nullToAbsent
          ? const Value.absent()
          : Value(requestDate),
      graceDaysPrincipal: Value(graceDaysPrincipal),
      graceDaysCommission: Value(graceDaysCommission),
    );
  }

  factory InstallmentPlanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InstallmentPlanRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      name: serializer.fromJson<String>(json['name']),
      principal: serializer.fromJson<int>(json['principal']),
      currency: serializer.fromJson<String>(json['currency']),
      rateBp: serializer.fromJson<int>(json['rateBp']),
      rateType: $InstallmentPlansTable.$converterrateType.fromJson(
        serializer.fromJson<String>(json['rateType']),
      ),
      rateBasis: $InstallmentPlansTable.$converterrateBasis.fromJson(
        serializer.fromJson<String>(json['rateBasis']),
      ),
      months: serializer.fromJson<int>(json['months']),
      firstDue: serializer.fromJson<String>(json['firstDue']),
      accountId: serializer.fromJson<String>(json['accountId']),
      purchaseAmount: serializer.fromJson<int?>(json['purchaseAmount']),
      purchaseCurrency: serializer.fromJson<String?>(json['purchaseCurrency']),
      purchaseDate: serializer.fromJson<String?>(json['purchaseDate']),
      exchangeRate: serializer.fromJson<String?>(json['exchangeRate']),
      exchangeRateKind: $InstallmentPlansTable.$converterexchangeRateKindn
          .fromJson(serializer.fromJson<String?>(json['exchangeRateKind'])),
      exchangeRateEffectiveDate: serializer.fromJson<String?>(
        json['exchangeRateEffectiveDate'],
      ),
      exchangeRateRecordedDate: serializer.fromJson<String?>(
        json['exchangeRateRecordedDate'],
      ),
      policyKind: $InstallmentPlansTable.$converterpolicyKind.fromJson(
        serializer.fromJson<String>(json['policyKind']),
      ),
      requestDate: serializer.fromJson<String?>(json['requestDate']),
      graceDaysPrincipal: serializer.fromJson<int>(json['graceDaysPrincipal']),
      graceDaysCommission: serializer.fromJson<int>(
        json['graceDaysCommission'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'name': serializer.toJson<String>(name),
      'principal': serializer.toJson<int>(principal),
      'currency': serializer.toJson<String>(currency),
      'rateBp': serializer.toJson<int>(rateBp),
      'rateType': serializer.toJson<String>(
        $InstallmentPlansTable.$converterrateType.toJson(rateType),
      ),
      'rateBasis': serializer.toJson<String>(
        $InstallmentPlansTable.$converterrateBasis.toJson(rateBasis),
      ),
      'months': serializer.toJson<int>(months),
      'firstDue': serializer.toJson<String>(firstDue),
      'accountId': serializer.toJson<String>(accountId),
      'purchaseAmount': serializer.toJson<int?>(purchaseAmount),
      'purchaseCurrency': serializer.toJson<String?>(purchaseCurrency),
      'purchaseDate': serializer.toJson<String?>(purchaseDate),
      'exchangeRate': serializer.toJson<String?>(exchangeRate),
      'exchangeRateKind': serializer.toJson<String?>(
        $InstallmentPlansTable.$converterexchangeRateKindn.toJson(
          exchangeRateKind,
        ),
      ),
      'exchangeRateEffectiveDate': serializer.toJson<String?>(
        exchangeRateEffectiveDate,
      ),
      'exchangeRateRecordedDate': serializer.toJson<String?>(
        exchangeRateRecordedDate,
      ),
      'policyKind': serializer.toJson<String>(
        $InstallmentPlansTable.$converterpolicyKind.toJson(policyKind),
      ),
      'requestDate': serializer.toJson<String?>(requestDate),
      'graceDaysPrincipal': serializer.toJson<int>(graceDaysPrincipal),
      'graceDaysCommission': serializer.toJson<int>(graceDaysCommission),
    };
  }

  InstallmentPlanRow copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? name,
    int? principal,
    String? currency,
    int? rateBp,
    FinancingMethod? rateType,
    RateBasis? rateBasis,
    int? months,
    String? firstDue,
    String? accountId,
    Value<int?> purchaseAmount = const Value.absent(),
    Value<String?> purchaseCurrency = const Value.absent(),
    Value<String?> purchaseDate = const Value.absent(),
    Value<String?> exchangeRate = const Value.absent(),
    Value<RateKind?> exchangeRateKind = const Value.absent(),
    Value<String?> exchangeRateEffectiveDate = const Value.absent(),
    Value<String?> exchangeRateRecordedDate = const Value.absent(),
    SchedulePolicyKind? policyKind,
    Value<String?> requestDate = const Value.absent(),
    int? graceDaysPrincipal,
    int? graceDaysCommission,
  }) => InstallmentPlanRow(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    name: name ?? this.name,
    principal: principal ?? this.principal,
    currency: currency ?? this.currency,
    rateBp: rateBp ?? this.rateBp,
    rateType: rateType ?? this.rateType,
    rateBasis: rateBasis ?? this.rateBasis,
    months: months ?? this.months,
    firstDue: firstDue ?? this.firstDue,
    accountId: accountId ?? this.accountId,
    purchaseAmount: purchaseAmount.present
        ? purchaseAmount.value
        : this.purchaseAmount,
    purchaseCurrency: purchaseCurrency.present
        ? purchaseCurrency.value
        : this.purchaseCurrency,
    purchaseDate: purchaseDate.present ? purchaseDate.value : this.purchaseDate,
    exchangeRate: exchangeRate.present ? exchangeRate.value : this.exchangeRate,
    exchangeRateKind: exchangeRateKind.present
        ? exchangeRateKind.value
        : this.exchangeRateKind,
    exchangeRateEffectiveDate: exchangeRateEffectiveDate.present
        ? exchangeRateEffectiveDate.value
        : this.exchangeRateEffectiveDate,
    exchangeRateRecordedDate: exchangeRateRecordedDate.present
        ? exchangeRateRecordedDate.value
        : this.exchangeRateRecordedDate,
    policyKind: policyKind ?? this.policyKind,
    requestDate: requestDate.present ? requestDate.value : this.requestDate,
    graceDaysPrincipal: graceDaysPrincipal ?? this.graceDaysPrincipal,
    graceDaysCommission: graceDaysCommission ?? this.graceDaysCommission,
  );
  InstallmentPlanRow copyWithCompanion(InstallmentPlansCompanion data) {
    return InstallmentPlanRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      name: data.name.present ? data.name.value : this.name,
      principal: data.principal.present ? data.principal.value : this.principal,
      currency: data.currency.present ? data.currency.value : this.currency,
      rateBp: data.rateBp.present ? data.rateBp.value : this.rateBp,
      rateType: data.rateType.present ? data.rateType.value : this.rateType,
      rateBasis: data.rateBasis.present ? data.rateBasis.value : this.rateBasis,
      months: data.months.present ? data.months.value : this.months,
      firstDue: data.firstDue.present ? data.firstDue.value : this.firstDue,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      purchaseAmount: data.purchaseAmount.present
          ? data.purchaseAmount.value
          : this.purchaseAmount,
      purchaseCurrency: data.purchaseCurrency.present
          ? data.purchaseCurrency.value
          : this.purchaseCurrency,
      purchaseDate: data.purchaseDate.present
          ? data.purchaseDate.value
          : this.purchaseDate,
      exchangeRate: data.exchangeRate.present
          ? data.exchangeRate.value
          : this.exchangeRate,
      exchangeRateKind: data.exchangeRateKind.present
          ? data.exchangeRateKind.value
          : this.exchangeRateKind,
      exchangeRateEffectiveDate: data.exchangeRateEffectiveDate.present
          ? data.exchangeRateEffectiveDate.value
          : this.exchangeRateEffectiveDate,
      exchangeRateRecordedDate: data.exchangeRateRecordedDate.present
          ? data.exchangeRateRecordedDate.value
          : this.exchangeRateRecordedDate,
      policyKind: data.policyKind.present
          ? data.policyKind.value
          : this.policyKind,
      requestDate: data.requestDate.present
          ? data.requestDate.value
          : this.requestDate,
      graceDaysPrincipal: data.graceDaysPrincipal.present
          ? data.graceDaysPrincipal.value
          : this.graceDaysPrincipal,
      graceDaysCommission: data.graceDaysCommission.present
          ? data.graceDaysCommission.value
          : this.graceDaysCommission,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentPlanRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('name: $name, ')
          ..write('principal: $principal, ')
          ..write('currency: $currency, ')
          ..write('rateBp: $rateBp, ')
          ..write('rateType: $rateType, ')
          ..write('rateBasis: $rateBasis, ')
          ..write('months: $months, ')
          ..write('firstDue: $firstDue, ')
          ..write('accountId: $accountId, ')
          ..write('purchaseAmount: $purchaseAmount, ')
          ..write('purchaseCurrency: $purchaseCurrency, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('exchangeRate: $exchangeRate, ')
          ..write('exchangeRateKind: $exchangeRateKind, ')
          ..write('exchangeRateEffectiveDate: $exchangeRateEffectiveDate, ')
          ..write('exchangeRateRecordedDate: $exchangeRateRecordedDate, ')
          ..write('policyKind: $policyKind, ')
          ..write('requestDate: $requestDate, ')
          ..write('graceDaysPrincipal: $graceDaysPrincipal, ')
          ..write('graceDaysCommission: $graceDaysCommission')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    hlc,
    deleted,
    name,
    principal,
    currency,
    rateBp,
    rateType,
    rateBasis,
    months,
    firstDue,
    accountId,
    purchaseAmount,
    purchaseCurrency,
    purchaseDate,
    exchangeRate,
    exchangeRateKind,
    exchangeRateEffectiveDate,
    exchangeRateRecordedDate,
    policyKind,
    requestDate,
    graceDaysPrincipal,
    graceDaysCommission,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InstallmentPlanRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.name == this.name &&
          other.principal == this.principal &&
          other.currency == this.currency &&
          other.rateBp == this.rateBp &&
          other.rateType == this.rateType &&
          other.rateBasis == this.rateBasis &&
          other.months == this.months &&
          other.firstDue == this.firstDue &&
          other.accountId == this.accountId &&
          other.purchaseAmount == this.purchaseAmount &&
          other.purchaseCurrency == this.purchaseCurrency &&
          other.purchaseDate == this.purchaseDate &&
          other.exchangeRate == this.exchangeRate &&
          other.exchangeRateKind == this.exchangeRateKind &&
          other.exchangeRateEffectiveDate == this.exchangeRateEffectiveDate &&
          other.exchangeRateRecordedDate == this.exchangeRateRecordedDate &&
          other.policyKind == this.policyKind &&
          other.requestDate == this.requestDate &&
          other.graceDaysPrincipal == this.graceDaysPrincipal &&
          other.graceDaysCommission == this.graceDaysCommission);
}

class InstallmentPlansCompanion extends UpdateCompanion<InstallmentPlanRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> name;
  final Value<int> principal;
  final Value<String> currency;
  final Value<int> rateBp;
  final Value<FinancingMethod> rateType;
  final Value<RateBasis> rateBasis;
  final Value<int> months;
  final Value<String> firstDue;
  final Value<String> accountId;
  final Value<int?> purchaseAmount;
  final Value<String?> purchaseCurrency;
  final Value<String?> purchaseDate;
  final Value<String?> exchangeRate;
  final Value<RateKind?> exchangeRateKind;
  final Value<String?> exchangeRateEffectiveDate;
  final Value<String?> exchangeRateRecordedDate;
  final Value<SchedulePolicyKind> policyKind;
  final Value<String?> requestDate;
  final Value<int> graceDaysPrincipal;
  final Value<int> graceDaysCommission;
  final Value<int> rowid;
  const InstallmentPlansCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.name = const Value.absent(),
    this.principal = const Value.absent(),
    this.currency = const Value.absent(),
    this.rateBp = const Value.absent(),
    this.rateType = const Value.absent(),
    this.rateBasis = const Value.absent(),
    this.months = const Value.absent(),
    this.firstDue = const Value.absent(),
    this.accountId = const Value.absent(),
    this.purchaseAmount = const Value.absent(),
    this.purchaseCurrency = const Value.absent(),
    this.purchaseDate = const Value.absent(),
    this.exchangeRate = const Value.absent(),
    this.exchangeRateKind = const Value.absent(),
    this.exchangeRateEffectiveDate = const Value.absent(),
    this.exchangeRateRecordedDate = const Value.absent(),
    this.policyKind = const Value.absent(),
    this.requestDate = const Value.absent(),
    this.graceDaysPrincipal = const Value.absent(),
    this.graceDaysCommission = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstallmentPlansCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String name,
    required int principal,
    required String currency,
    required int rateBp,
    required FinancingMethod rateType,
    this.rateBasis = const Value.absent(),
    required int months,
    required String firstDue,
    required String accountId,
    this.purchaseAmount = const Value.absent(),
    this.purchaseCurrency = const Value.absent(),
    this.purchaseDate = const Value.absent(),
    this.exchangeRate = const Value.absent(),
    this.exchangeRateKind = const Value.absent(),
    this.exchangeRateEffectiveDate = const Value.absent(),
    this.exchangeRateRecordedDate = const Value.absent(),
    this.policyKind = const Value.absent(),
    this.requestDate = const Value.absent(),
    this.graceDaysPrincipal = const Value.absent(),
    this.graceDaysCommission = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       name = Value(name),
       principal = Value(principal),
       currency = Value(currency),
       rateBp = Value(rateBp),
       rateType = Value(rateType),
       months = Value(months),
       firstDue = Value(firstDue),
       accountId = Value(accountId);
  static Insertable<InstallmentPlanRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? name,
    Expression<int>? principal,
    Expression<String>? currency,
    Expression<int>? rateBp,
    Expression<String>? rateType,
    Expression<String>? rateBasis,
    Expression<int>? months,
    Expression<String>? firstDue,
    Expression<String>? accountId,
    Expression<int>? purchaseAmount,
    Expression<String>? purchaseCurrency,
    Expression<String>? purchaseDate,
    Expression<String>? exchangeRate,
    Expression<String>? exchangeRateKind,
    Expression<String>? exchangeRateEffectiveDate,
    Expression<String>? exchangeRateRecordedDate,
    Expression<String>? policyKind,
    Expression<String>? requestDate,
    Expression<int>? graceDaysPrincipal,
    Expression<int>? graceDaysCommission,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (name != null) 'name': name,
      if (principal != null) 'principal': principal,
      if (currency != null) 'currency': currency,
      if (rateBp != null) 'rate_bp': rateBp,
      if (rateType != null) 'rate_type': rateType,
      if (rateBasis != null) 'rate_basis': rateBasis,
      if (months != null) 'months': months,
      if (firstDue != null) 'first_due': firstDue,
      if (accountId != null) 'account_id': accountId,
      if (purchaseAmount != null) 'purchase_amount': purchaseAmount,
      if (purchaseCurrency != null) 'purchase_currency': purchaseCurrency,
      if (purchaseDate != null) 'purchase_date': purchaseDate,
      if (exchangeRate != null) 'exchange_rate': exchangeRate,
      if (exchangeRateKind != null) 'exchange_rate_kind': exchangeRateKind,
      if (exchangeRateEffectiveDate != null)
        'exchange_rate_effective_date': exchangeRateEffectiveDate,
      if (exchangeRateRecordedDate != null)
        'exchange_rate_recorded_date': exchangeRateRecordedDate,
      if (policyKind != null) 'policy_kind': policyKind,
      if (requestDate != null) 'request_date': requestDate,
      if (graceDaysPrincipal != null)
        'grace_days_principal': graceDaysPrincipal,
      if (graceDaysCommission != null)
        'grace_days_commission': graceDaysCommission,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstallmentPlansCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? name,
    Value<int>? principal,
    Value<String>? currency,
    Value<int>? rateBp,
    Value<FinancingMethod>? rateType,
    Value<RateBasis>? rateBasis,
    Value<int>? months,
    Value<String>? firstDue,
    Value<String>? accountId,
    Value<int?>? purchaseAmount,
    Value<String?>? purchaseCurrency,
    Value<String?>? purchaseDate,
    Value<String?>? exchangeRate,
    Value<RateKind?>? exchangeRateKind,
    Value<String?>? exchangeRateEffectiveDate,
    Value<String?>? exchangeRateRecordedDate,
    Value<SchedulePolicyKind>? policyKind,
    Value<String?>? requestDate,
    Value<int>? graceDaysPrincipal,
    Value<int>? graceDaysCommission,
    Value<int>? rowid,
  }) {
    return InstallmentPlansCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      name: name ?? this.name,
      principal: principal ?? this.principal,
      currency: currency ?? this.currency,
      rateBp: rateBp ?? this.rateBp,
      rateType: rateType ?? this.rateType,
      rateBasis: rateBasis ?? this.rateBasis,
      months: months ?? this.months,
      firstDue: firstDue ?? this.firstDue,
      accountId: accountId ?? this.accountId,
      purchaseAmount: purchaseAmount ?? this.purchaseAmount,
      purchaseCurrency: purchaseCurrency ?? this.purchaseCurrency,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      exchangeRate: exchangeRate ?? this.exchangeRate,
      exchangeRateKind: exchangeRateKind ?? this.exchangeRateKind,
      exchangeRateEffectiveDate:
          exchangeRateEffectiveDate ?? this.exchangeRateEffectiveDate,
      exchangeRateRecordedDate:
          exchangeRateRecordedDate ?? this.exchangeRateRecordedDate,
      policyKind: policyKind ?? this.policyKind,
      requestDate: requestDate ?? this.requestDate,
      graceDaysPrincipal: graceDaysPrincipal ?? this.graceDaysPrincipal,
      graceDaysCommission: graceDaysCommission ?? this.graceDaysCommission,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (principal.present) {
      map['principal'] = Variable<int>(principal.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (rateBp.present) {
      map['rate_bp'] = Variable<int>(rateBp.value);
    }
    if (rateType.present) {
      map['rate_type'] = Variable<String>(
        $InstallmentPlansTable.$converterrateType.toSql(rateType.value),
      );
    }
    if (rateBasis.present) {
      map['rate_basis'] = Variable<String>(
        $InstallmentPlansTable.$converterrateBasis.toSql(rateBasis.value),
      );
    }
    if (months.present) {
      map['months'] = Variable<int>(months.value);
    }
    if (firstDue.present) {
      map['first_due'] = Variable<String>(firstDue.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (purchaseAmount.present) {
      map['purchase_amount'] = Variable<int>(purchaseAmount.value);
    }
    if (purchaseCurrency.present) {
      map['purchase_currency'] = Variable<String>(purchaseCurrency.value);
    }
    if (purchaseDate.present) {
      map['purchase_date'] = Variable<String>(purchaseDate.value);
    }
    if (exchangeRate.present) {
      map['exchange_rate'] = Variable<String>(exchangeRate.value);
    }
    if (exchangeRateKind.present) {
      map['exchange_rate_kind'] = Variable<String>(
        $InstallmentPlansTable.$converterexchangeRateKindn.toSql(
          exchangeRateKind.value,
        ),
      );
    }
    if (exchangeRateEffectiveDate.present) {
      map['exchange_rate_effective_date'] = Variable<String>(
        exchangeRateEffectiveDate.value,
      );
    }
    if (exchangeRateRecordedDate.present) {
      map['exchange_rate_recorded_date'] = Variable<String>(
        exchangeRateRecordedDate.value,
      );
    }
    if (policyKind.present) {
      map['policy_kind'] = Variable<String>(
        $InstallmentPlansTable.$converterpolicyKind.toSql(policyKind.value),
      );
    }
    if (requestDate.present) {
      map['request_date'] = Variable<String>(requestDate.value);
    }
    if (graceDaysPrincipal.present) {
      map['grace_days_principal'] = Variable<int>(graceDaysPrincipal.value);
    }
    if (graceDaysCommission.present) {
      map['grace_days_commission'] = Variable<int>(graceDaysCommission.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentPlansCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('name: $name, ')
          ..write('principal: $principal, ')
          ..write('currency: $currency, ')
          ..write('rateBp: $rateBp, ')
          ..write('rateType: $rateType, ')
          ..write('rateBasis: $rateBasis, ')
          ..write('months: $months, ')
          ..write('firstDue: $firstDue, ')
          ..write('accountId: $accountId, ')
          ..write('purchaseAmount: $purchaseAmount, ')
          ..write('purchaseCurrency: $purchaseCurrency, ')
          ..write('purchaseDate: $purchaseDate, ')
          ..write('exchangeRate: $exchangeRate, ')
          ..write('exchangeRateKind: $exchangeRateKind, ')
          ..write('exchangeRateEffectiveDate: $exchangeRateEffectiveDate, ')
          ..write('exchangeRateRecordedDate: $exchangeRateRecordedDate, ')
          ..write('policyKind: $policyKind, ')
          ..write('requestDate: $requestDate, ')
          ..write('graceDaysPrincipal: $graceDaysPrincipal, ')
          ..write('graceDaysCommission: $graceDaysCommission, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InstallmentPaymentsTable extends InstallmentPayments
    with TableInfo<$InstallmentPaymentsTable, InstallmentPaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstallmentPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES installment_plans (id)',
    ),
  );
  static const VerificationMeta _installmentIndexMeta = const VerificationMeta(
    'installmentIndex',
  );
  @override
  late final GeneratedColumn<int> installmentIndex = GeneratedColumn<int>(
    'installment_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidDateMeta = const VerificationMeta(
    'paidDate',
  );
  @override
  late final GeneratedColumn<String> paidDate = GeneratedColumn<String>(
    'paid_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    planId,
    installmentIndex,
    amount,
    currency,
    accountId,
    paidDate,
    entryId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'installment_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<InstallmentPaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('installment_index')) {
      context.handle(
        _installmentIndexMeta,
        installmentIndex.isAcceptableOrUnknown(
          data['installment_index']!,
          _installmentIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_installmentIndexMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('paid_date')) {
      context.handle(
        _paidDateMeta,
        paidDate.isAcceptableOrUnknown(data['paid_date']!, _paidDateMeta),
      );
    } else if (isInserting) {
      context.missing(_paidDateMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InstallmentPaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InstallmentPaymentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      installmentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_index'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      paidDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paid_date'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      ),
    );
  }

  @override
  $InstallmentPaymentsTable createAlias(String alias) {
    return $InstallmentPaymentsTable(attachedDatabase, alias);
  }
}

class InstallmentPaymentRow extends DataClass
    implements Insertable<InstallmentPaymentRow> {
  final String id;
  final String hlc;
  final bool deleted;
  final String planId;

  /// Which Installment of the plan, 0-based.
  final int installmentIndex;

  /// In the plan's currency's smallest unit, above zero.
  final int amount;
  final String currency;

  /// The Account the money came from; null for External.
  final String? accountId;
  final String paidDate;

  /// The Transfer Entry that moved the money, if it came from an Account.
  final String? entryId;
  const InstallmentPaymentRow({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.planId,
    required this.installmentIndex,
    required this.amount,
    required this.currency,
    this.accountId,
    required this.paidDate,
    this.entryId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['plan_id'] = Variable<String>(planId);
    map['installment_index'] = Variable<int>(installmentIndex);
    map['amount'] = Variable<int>(amount);
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['paid_date'] = Variable<String>(paidDate);
    if (!nullToAbsent || entryId != null) {
      map['entry_id'] = Variable<String>(entryId);
    }
    return map;
  }

  InstallmentPaymentsCompanion toCompanion(bool nullToAbsent) {
    return InstallmentPaymentsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      planId: Value(planId),
      installmentIndex: Value(installmentIndex),
      amount: Value(amount),
      currency: Value(currency),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      paidDate: Value(paidDate),
      entryId: entryId == null && nullToAbsent
          ? const Value.absent()
          : Value(entryId),
    );
  }

  factory InstallmentPaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InstallmentPaymentRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      planId: serializer.fromJson<String>(json['planId']),
      installmentIndex: serializer.fromJson<int>(json['installmentIndex']),
      amount: serializer.fromJson<int>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      paidDate: serializer.fromJson<String>(json['paidDate']),
      entryId: serializer.fromJson<String?>(json['entryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'planId': serializer.toJson<String>(planId),
      'installmentIndex': serializer.toJson<int>(installmentIndex),
      'amount': serializer.toJson<int>(amount),
      'currency': serializer.toJson<String>(currency),
      'accountId': serializer.toJson<String?>(accountId),
      'paidDate': serializer.toJson<String>(paidDate),
      'entryId': serializer.toJson<String?>(entryId),
    };
  }

  InstallmentPaymentRow copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? planId,
    int? installmentIndex,
    int? amount,
    String? currency,
    Value<String?> accountId = const Value.absent(),
    String? paidDate,
    Value<String?> entryId = const Value.absent(),
  }) => InstallmentPaymentRow(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    planId: planId ?? this.planId,
    installmentIndex: installmentIndex ?? this.installmentIndex,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    accountId: accountId.present ? accountId.value : this.accountId,
    paidDate: paidDate ?? this.paidDate,
    entryId: entryId.present ? entryId.value : this.entryId,
  );
  InstallmentPaymentRow copyWithCompanion(InstallmentPaymentsCompanion data) {
    return InstallmentPaymentRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      planId: data.planId.present ? data.planId.value : this.planId,
      installmentIndex: data.installmentIndex.present
          ? data.installmentIndex.value
          : this.installmentIndex,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      paidDate: data.paidDate.present ? data.paidDate.value : this.paidDate,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentPaymentRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('planId: $planId, ')
          ..write('installmentIndex: $installmentIndex, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('accountId: $accountId, ')
          ..write('paidDate: $paidDate, ')
          ..write('entryId: $entryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hlc,
    deleted,
    planId,
    installmentIndex,
    amount,
    currency,
    accountId,
    paidDate,
    entryId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InstallmentPaymentRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.planId == this.planId &&
          other.installmentIndex == this.installmentIndex &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.accountId == this.accountId &&
          other.paidDate == this.paidDate &&
          other.entryId == this.entryId);
}

class InstallmentPaymentsCompanion
    extends UpdateCompanion<InstallmentPaymentRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> planId;
  final Value<int> installmentIndex;
  final Value<int> amount;
  final Value<String> currency;
  final Value<String?> accountId;
  final Value<String> paidDate;
  final Value<String?> entryId;
  final Value<int> rowid;
  const InstallmentPaymentsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.planId = const Value.absent(),
    this.installmentIndex = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.accountId = const Value.absent(),
    this.paidDate = const Value.absent(),
    this.entryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstallmentPaymentsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String planId,
    required int installmentIndex,
    required int amount,
    required String currency,
    this.accountId = const Value.absent(),
    required String paidDate,
    this.entryId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       planId = Value(planId),
       installmentIndex = Value(installmentIndex),
       amount = Value(amount),
       currency = Value(currency),
       paidDate = Value(paidDate);
  static Insertable<InstallmentPaymentRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? planId,
    Expression<int>? installmentIndex,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<String>? accountId,
    Expression<String>? paidDate,
    Expression<String>? entryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (planId != null) 'plan_id': planId,
      if (installmentIndex != null) 'installment_index': installmentIndex,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (accountId != null) 'account_id': accountId,
      if (paidDate != null) 'paid_date': paidDate,
      if (entryId != null) 'entry_id': entryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstallmentPaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? planId,
    Value<int>? installmentIndex,
    Value<int>? amount,
    Value<String>? currency,
    Value<String?>? accountId,
    Value<String>? paidDate,
    Value<String?>? entryId,
    Value<int>? rowid,
  }) {
    return InstallmentPaymentsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      planId: planId ?? this.planId,
      installmentIndex: installmentIndex ?? this.installmentIndex,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      accountId: accountId ?? this.accountId,
      paidDate: paidDate ?? this.paidDate,
      entryId: entryId ?? this.entryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (installmentIndex.present) {
      map['installment_index'] = Variable<int>(installmentIndex.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (paidDate.present) {
      map['paid_date'] = Variable<String>(paidDate.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('planId: $planId, ')
          ..write('installmentIndex: $installmentIndex, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('accountId: $accountId, ')
          ..write('paidDate: $paidDate, ')
          ..write('entryId: $entryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InstallmentFeesTable extends InstallmentFees
    with TableInfo<$InstallmentFeesTable, InstallmentFeeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstallmentFeesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES installment_plans (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<FeeKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FeeKind>($InstallmentFeesTable.$converterkind);
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PaymentTiming, String> timing =
      GeneratedColumn<String>(
        'timing',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PaymentTiming>($InstallmentFeesTable.$convertertiming);
  @override
  late final GeneratedColumnWithTypeConverter<RecurrenceUnit?, String> unit =
      GeneratedColumn<String>(
        'unit',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<RecurrenceUnit?>($InstallmentFeesTable.$converterunitn);
  static const VerificationMeta _everyMeta = const VerificationMeta('every');
  @override
  late final GeneratedColumn<int> every = GeneratedColumn<int>(
    'every',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    planId,
    kind,
    label,
    amount,
    currency,
    timing,
    unit,
    every,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'installment_fees';
  @override
  VerificationContext validateIntegrity(
    Insertable<InstallmentFeeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('every')) {
      context.handle(
        _everyMeta,
        every.isAcceptableOrUnknown(data['every']!, _everyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InstallmentFeeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InstallmentFeeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      kind: $InstallmentFeesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      timing: $InstallmentFeesTable.$convertertiming.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}timing'],
        )!,
      ),
      unit: $InstallmentFeesTable.$converterunitn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}unit'],
        ),
      ),
      every: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}every'],
      ),
    );
  }

  @override
  $InstallmentFeesTable createAlias(String alias) {
    return $InstallmentFeesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FeeKind, String, String> $converterkind =
      const EnumNameConverter<FeeKind>(FeeKind.values);
  static JsonTypeConverter2<PaymentTiming, String, String> $convertertiming =
      const EnumNameConverter<PaymentTiming>(PaymentTiming.values);
  static JsonTypeConverter2<RecurrenceUnit, String, String> $converterunit =
      const EnumNameConverter<RecurrenceUnit>(RecurrenceUnit.values);
  static JsonTypeConverter2<RecurrenceUnit?, String?, String?> $converterunitn =
      JsonTypeConverter2.asNullable($converterunit);
}

class InstallmentFeeRow extends DataClass
    implements Insertable<InstallmentFeeRow> {
  final String id;
  final String hlc;
  final bool deleted;
  final String planId;
  final FeeKind kind;

  /// The name shown in the Entry Title (`"<plan> · <label>"`).
  final String label;
  final int amount;
  final String currency;
  final PaymentTiming timing;

  /// A recurring fee's recurrence; null otherwise. Never a second system:
  /// the same [Recurrence] a Recurring Rule uses (ADR 0023).
  final RecurrenceUnit? unit;
  final int? every;
  const InstallmentFeeRow({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.planId,
    required this.kind,
    required this.label,
    required this.amount,
    required this.currency,
    required this.timing,
    this.unit,
    this.every,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['plan_id'] = Variable<String>(planId);
    {
      map['kind'] = Variable<String>(
        $InstallmentFeesTable.$converterkind.toSql(kind),
      );
    }
    map['label'] = Variable<String>(label);
    map['amount'] = Variable<int>(amount);
    map['currency'] = Variable<String>(currency);
    {
      map['timing'] = Variable<String>(
        $InstallmentFeesTable.$convertertiming.toSql(timing),
      );
    }
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(
        $InstallmentFeesTable.$converterunitn.toSql(unit),
      );
    }
    if (!nullToAbsent || every != null) {
      map['every'] = Variable<int>(every);
    }
    return map;
  }

  InstallmentFeesCompanion toCompanion(bool nullToAbsent) {
    return InstallmentFeesCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      planId: Value(planId),
      kind: Value(kind),
      label: Value(label),
      amount: Value(amount),
      currency: Value(currency),
      timing: Value(timing),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      every: every == null && nullToAbsent
          ? const Value.absent()
          : Value(every),
    );
  }

  factory InstallmentFeeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InstallmentFeeRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      planId: serializer.fromJson<String>(json['planId']),
      kind: $InstallmentFeesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      label: serializer.fromJson<String>(json['label']),
      amount: serializer.fromJson<int>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      timing: $InstallmentFeesTable.$convertertiming.fromJson(
        serializer.fromJson<String>(json['timing']),
      ),
      unit: $InstallmentFeesTable.$converterunitn.fromJson(
        serializer.fromJson<String?>(json['unit']),
      ),
      every: serializer.fromJson<int?>(json['every']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'planId': serializer.toJson<String>(planId),
      'kind': serializer.toJson<String>(
        $InstallmentFeesTable.$converterkind.toJson(kind),
      ),
      'label': serializer.toJson<String>(label),
      'amount': serializer.toJson<int>(amount),
      'currency': serializer.toJson<String>(currency),
      'timing': serializer.toJson<String>(
        $InstallmentFeesTable.$convertertiming.toJson(timing),
      ),
      'unit': serializer.toJson<String?>(
        $InstallmentFeesTable.$converterunitn.toJson(unit),
      ),
      'every': serializer.toJson<int?>(every),
    };
  }

  InstallmentFeeRow copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? planId,
    FeeKind? kind,
    String? label,
    int? amount,
    String? currency,
    PaymentTiming? timing,
    Value<RecurrenceUnit?> unit = const Value.absent(),
    Value<int?> every = const Value.absent(),
  }) => InstallmentFeeRow(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    planId: planId ?? this.planId,
    kind: kind ?? this.kind,
    label: label ?? this.label,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    timing: timing ?? this.timing,
    unit: unit.present ? unit.value : this.unit,
    every: every.present ? every.value : this.every,
  );
  InstallmentFeeRow copyWithCompanion(InstallmentFeesCompanion data) {
    return InstallmentFeeRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      planId: data.planId.present ? data.planId.value : this.planId,
      kind: data.kind.present ? data.kind.value : this.kind,
      label: data.label.present ? data.label.value : this.label,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      timing: data.timing.present ? data.timing.value : this.timing,
      unit: data.unit.present ? data.unit.value : this.unit,
      every: data.every.present ? data.every.value : this.every,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentFeeRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('planId: $planId, ')
          ..write('kind: $kind, ')
          ..write('label: $label, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('timing: $timing, ')
          ..write('unit: $unit, ')
          ..write('every: $every')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hlc,
    deleted,
    planId,
    kind,
    label,
    amount,
    currency,
    timing,
    unit,
    every,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InstallmentFeeRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.planId == this.planId &&
          other.kind == this.kind &&
          other.label == this.label &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.timing == this.timing &&
          other.unit == this.unit &&
          other.every == this.every);
}

class InstallmentFeesCompanion extends UpdateCompanion<InstallmentFeeRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> planId;
  final Value<FeeKind> kind;
  final Value<String> label;
  final Value<int> amount;
  final Value<String> currency;
  final Value<PaymentTiming> timing;
  final Value<RecurrenceUnit?> unit;
  final Value<int?> every;
  final Value<int> rowid;
  const InstallmentFeesCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.planId = const Value.absent(),
    this.kind = const Value.absent(),
    this.label = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.timing = const Value.absent(),
    this.unit = const Value.absent(),
    this.every = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstallmentFeesCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String planId,
    required FeeKind kind,
    required String label,
    required int amount,
    required String currency,
    required PaymentTiming timing,
    this.unit = const Value.absent(),
    this.every = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       planId = Value(planId),
       kind = Value(kind),
       label = Value(label),
       amount = Value(amount),
       currency = Value(currency),
       timing = Value(timing);
  static Insertable<InstallmentFeeRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? planId,
    Expression<String>? kind,
    Expression<String>? label,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<String>? timing,
    Expression<String>? unit,
    Expression<int>? every,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (planId != null) 'plan_id': planId,
      if (kind != null) 'kind': kind,
      if (label != null) 'label': label,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (timing != null) 'timing': timing,
      if (unit != null) 'unit': unit,
      if (every != null) 'every': every,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstallmentFeesCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? planId,
    Value<FeeKind>? kind,
    Value<String>? label,
    Value<int>? amount,
    Value<String>? currency,
    Value<PaymentTiming>? timing,
    Value<RecurrenceUnit?>? unit,
    Value<int?>? every,
    Value<int>? rowid,
  }) {
    return InstallmentFeesCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      planId: planId ?? this.planId,
      kind: kind ?? this.kind,
      label: label ?? this.label,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      timing: timing ?? this.timing,
      unit: unit ?? this.unit,
      every: every ?? this.every,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $InstallmentFeesTable.$converterkind.toSql(kind.value),
      );
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (timing.present) {
      map['timing'] = Variable<String>(
        $InstallmentFeesTable.$convertertiming.toSql(timing.value),
      );
    }
    if (unit.present) {
      map['unit'] = Variable<String>(
        $InstallmentFeesTable.$converterunitn.toSql(unit.value),
      );
    }
    if (every.present) {
      map['every'] = Variable<int>(every.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentFeesCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('planId: $planId, ')
          ..write('kind: $kind, ')
          ..write('label: $label, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('timing: $timing, ')
          ..write('unit: $unit, ')
          ..write('every: $every, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InstallmentFeePaymentsTable extends InstallmentFeePayments
    with TableInfo<$InstallmentFeePaymentsTable, InstallmentFeePaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstallmentFeePaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES installment_plans (id)',
    ),
  );
  static const VerificationMeta _feeIdMeta = const VerificationMeta('feeId');
  @override
  late final GeneratedColumn<String> feeId = GeneratedColumn<String>(
    'fee_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES installment_fees (id)',
    ),
  );
  static const VerificationMeta _occurrenceIndexMeta = const VerificationMeta(
    'occurrenceIndex',
  );
  @override
  late final GeneratedColumn<int> occurrenceIndex = GeneratedColumn<int>(
    'occurrence_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidDateMeta = const VerificationMeta(
    'paidDate',
  );
  @override
  late final GeneratedColumn<String> paidDate = GeneratedColumn<String>(
    'paid_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    planId,
    feeId,
    occurrenceIndex,
    amount,
    currency,
    accountId,
    paidDate,
    entryId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'installment_fee_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<InstallmentFeePaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('fee_id')) {
      context.handle(
        _feeIdMeta,
        feeId.isAcceptableOrUnknown(data['fee_id']!, _feeIdMeta),
      );
    }
    if (data.containsKey('occurrence_index')) {
      context.handle(
        _occurrenceIndexMeta,
        occurrenceIndex.isAcceptableOrUnknown(
          data['occurrence_index']!,
          _occurrenceIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIndexMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('paid_date')) {
      context.handle(
        _paidDateMeta,
        paidDate.isAcceptableOrUnknown(data['paid_date']!, _paidDateMeta),
      );
    } else if (isInserting) {
      context.missing(_paidDateMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InstallmentFeePaymentRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InstallmentFeePaymentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      feeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fee_id'],
      ),
      occurrenceIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurrence_index'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      paidDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paid_date'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      ),
    );
  }

  @override
  $InstallmentFeePaymentsTable createAlias(String alias) {
    return $InstallmentFeePaymentsTable(attachedDatabase, alias);
  }
}

class InstallmentFeePaymentRow extends DataClass
    implements Insertable<InstallmentFeePaymentRow> {
  final String id;
  final String hlc;
  final bool deleted;
  final String planId;

  /// The fee this pays; null for the plan's own commission.
  final String? feeId;

  /// Which occurrence of the fee, 0-based.
  final int occurrenceIndex;

  /// In the plan's currency's smallest unit, above zero.
  final int amount;
  final String currency;

  /// The Account the money came from; null for External.
  final String? accountId;
  final String paidDate;

  /// The Confirmed expense Entry that moved the money, if it came from an
  /// Account.
  final String? entryId;
  const InstallmentFeePaymentRow({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.planId,
    this.feeId,
    required this.occurrenceIndex,
    required this.amount,
    required this.currency,
    this.accountId,
    required this.paidDate,
    this.entryId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['plan_id'] = Variable<String>(planId);
    if (!nullToAbsent || feeId != null) {
      map['fee_id'] = Variable<String>(feeId);
    }
    map['occurrence_index'] = Variable<int>(occurrenceIndex);
    map['amount'] = Variable<int>(amount);
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['paid_date'] = Variable<String>(paidDate);
    if (!nullToAbsent || entryId != null) {
      map['entry_id'] = Variable<String>(entryId);
    }
    return map;
  }

  InstallmentFeePaymentsCompanion toCompanion(bool nullToAbsent) {
    return InstallmentFeePaymentsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      planId: Value(planId),
      feeId: feeId == null && nullToAbsent
          ? const Value.absent()
          : Value(feeId),
      occurrenceIndex: Value(occurrenceIndex),
      amount: Value(amount),
      currency: Value(currency),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      paidDate: Value(paidDate),
      entryId: entryId == null && nullToAbsent
          ? const Value.absent()
          : Value(entryId),
    );
  }

  factory InstallmentFeePaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InstallmentFeePaymentRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      planId: serializer.fromJson<String>(json['planId']),
      feeId: serializer.fromJson<String?>(json['feeId']),
      occurrenceIndex: serializer.fromJson<int>(json['occurrenceIndex']),
      amount: serializer.fromJson<int>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      paidDate: serializer.fromJson<String>(json['paidDate']),
      entryId: serializer.fromJson<String?>(json['entryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'planId': serializer.toJson<String>(planId),
      'feeId': serializer.toJson<String?>(feeId),
      'occurrenceIndex': serializer.toJson<int>(occurrenceIndex),
      'amount': serializer.toJson<int>(amount),
      'currency': serializer.toJson<String>(currency),
      'accountId': serializer.toJson<String?>(accountId),
      'paidDate': serializer.toJson<String>(paidDate),
      'entryId': serializer.toJson<String?>(entryId),
    };
  }

  InstallmentFeePaymentRow copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? planId,
    Value<String?> feeId = const Value.absent(),
    int? occurrenceIndex,
    int? amount,
    String? currency,
    Value<String?> accountId = const Value.absent(),
    String? paidDate,
    Value<String?> entryId = const Value.absent(),
  }) => InstallmentFeePaymentRow(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    planId: planId ?? this.planId,
    feeId: feeId.present ? feeId.value : this.feeId,
    occurrenceIndex: occurrenceIndex ?? this.occurrenceIndex,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    accountId: accountId.present ? accountId.value : this.accountId,
    paidDate: paidDate ?? this.paidDate,
    entryId: entryId.present ? entryId.value : this.entryId,
  );
  InstallmentFeePaymentRow copyWithCompanion(
    InstallmentFeePaymentsCompanion data,
  ) {
    return InstallmentFeePaymentRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      planId: data.planId.present ? data.planId.value : this.planId,
      feeId: data.feeId.present ? data.feeId.value : this.feeId,
      occurrenceIndex: data.occurrenceIndex.present
          ? data.occurrenceIndex.value
          : this.occurrenceIndex,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      paidDate: data.paidDate.present ? data.paidDate.value : this.paidDate,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentFeePaymentRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('planId: $planId, ')
          ..write('feeId: $feeId, ')
          ..write('occurrenceIndex: $occurrenceIndex, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('accountId: $accountId, ')
          ..write('paidDate: $paidDate, ')
          ..write('entryId: $entryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hlc,
    deleted,
    planId,
    feeId,
    occurrenceIndex,
    amount,
    currency,
    accountId,
    paidDate,
    entryId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InstallmentFeePaymentRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.planId == this.planId &&
          other.feeId == this.feeId &&
          other.occurrenceIndex == this.occurrenceIndex &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.accountId == this.accountId &&
          other.paidDate == this.paidDate &&
          other.entryId == this.entryId);
}

class InstallmentFeePaymentsCompanion
    extends UpdateCompanion<InstallmentFeePaymentRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> planId;
  final Value<String?> feeId;
  final Value<int> occurrenceIndex;
  final Value<int> amount;
  final Value<String> currency;
  final Value<String?> accountId;
  final Value<String> paidDate;
  final Value<String?> entryId;
  final Value<int> rowid;
  const InstallmentFeePaymentsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.planId = const Value.absent(),
    this.feeId = const Value.absent(),
    this.occurrenceIndex = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.accountId = const Value.absent(),
    this.paidDate = const Value.absent(),
    this.entryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstallmentFeePaymentsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String planId,
    this.feeId = const Value.absent(),
    required int occurrenceIndex,
    required int amount,
    required String currency,
    this.accountId = const Value.absent(),
    required String paidDate,
    this.entryId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       planId = Value(planId),
       occurrenceIndex = Value(occurrenceIndex),
       amount = Value(amount),
       currency = Value(currency),
       paidDate = Value(paidDate);
  static Insertable<InstallmentFeePaymentRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? planId,
    Expression<String>? feeId,
    Expression<int>? occurrenceIndex,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<String>? accountId,
    Expression<String>? paidDate,
    Expression<String>? entryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (planId != null) 'plan_id': planId,
      if (feeId != null) 'fee_id': feeId,
      if (occurrenceIndex != null) 'occurrence_index': occurrenceIndex,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (accountId != null) 'account_id': accountId,
      if (paidDate != null) 'paid_date': paidDate,
      if (entryId != null) 'entry_id': entryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstallmentFeePaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? planId,
    Value<String?>? feeId,
    Value<int>? occurrenceIndex,
    Value<int>? amount,
    Value<String>? currency,
    Value<String?>? accountId,
    Value<String>? paidDate,
    Value<String?>? entryId,
    Value<int>? rowid,
  }) {
    return InstallmentFeePaymentsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      planId: planId ?? this.planId,
      feeId: feeId ?? this.feeId,
      occurrenceIndex: occurrenceIndex ?? this.occurrenceIndex,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      accountId: accountId ?? this.accountId,
      paidDate: paidDate ?? this.paidDate,
      entryId: entryId ?? this.entryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (feeId.present) {
      map['fee_id'] = Variable<String>(feeId.value);
    }
    if (occurrenceIndex.present) {
      map['occurrence_index'] = Variable<int>(occurrenceIndex.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (paidDate.present) {
      map['paid_date'] = Variable<String>(paidDate.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstallmentFeePaymentsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('planId: $planId, ')
          ..write('feeId: $feeId, ')
          ..write('occurrenceIndex: $occurrenceIndex, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('accountId: $accountId, ')
          ..write('paidDate: $paidDate, ')
          ..write('entryId: $entryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LegsTable extends Legs with TableInfo<$LegsTable, Leg> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LegsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES entries (id)',
    ),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entryId,
    accountId,
    amount,
    currency,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'legs';
  @override
  VerificationContext validateIntegrity(
    Insertable<Leg> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Leg map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Leg(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
    );
  }

  @override
  $LegsTable createAlias(String alias) {
    return $LegsTable(attachedDatabase, alias);
  }
}

class Leg extends DataClass implements Insertable<Leg> {
  final String id;
  final String entryId;
  final String accountId;

  /// In the currency's smallest unit.
  final int amount;
  final String currency;
  const Leg({
    required this.id,
    required this.entryId,
    required this.accountId,
    required this.amount,
    required this.currency,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entry_id'] = Variable<String>(entryId);
    map['account_id'] = Variable<String>(accountId);
    map['amount'] = Variable<int>(amount);
    map['currency'] = Variable<String>(currency);
    return map;
  }

  LegsCompanion toCompanion(bool nullToAbsent) {
    return LegsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      accountId: Value(accountId),
      amount: Value(amount),
      currency: Value(currency),
    );
  }

  factory Leg.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Leg(
      id: serializer.fromJson<String>(json['id']),
      entryId: serializer.fromJson<String>(json['entryId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      amount: serializer.fromJson<int>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entryId': serializer.toJson<String>(entryId),
      'accountId': serializer.toJson<String>(accountId),
      'amount': serializer.toJson<int>(amount),
      'currency': serializer.toJson<String>(currency),
    };
  }

  Leg copyWith({
    String? id,
    String? entryId,
    String? accountId,
    int? amount,
    String? currency,
  }) => Leg(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    accountId: accountId ?? this.accountId,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
  );
  Leg copyWithCompanion(LegsCompanion data) {
    return Leg(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Leg(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('accountId: $accountId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entryId, accountId, amount, currency);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Leg &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.accountId == this.accountId &&
          other.amount == this.amount &&
          other.currency == this.currency);
}

class LegsCompanion extends UpdateCompanion<Leg> {
  final Value<String> id;
  final Value<String> entryId;
  final Value<String> accountId;
  final Value<int> amount;
  final Value<String> currency;
  final Value<int> rowid;
  const LegsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LegsCompanion.insert({
    required String id,
    required String entryId,
    required String accountId,
    required int amount,
    required String currency,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entryId = Value(entryId),
       accountId = Value(accountId),
       amount = Value(amount),
       currency = Value(currency);
  static Insertable<Leg> custom({
    Expression<String>? id,
    Expression<String>? entryId,
    Expression<String>? accountId,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (accountId != null) 'account_id': accountId,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LegsCompanion copyWith({
    Value<String>? id,
    Value<String>? entryId,
    Value<String>? accountId,
    Value<int>? amount,
    Value<String>? currency,
    Value<int>? rowid,
  }) {
    return LegsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      accountId: accountId ?? this.accountId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LegsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('accountId: $accountId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeleteMarkersTable extends DeleteMarkers
    with TableInfo<$DeleteMarkersTable, DeleteMarker> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeleteMarkersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, hlc, deleted];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'delete_markers';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeleteMarker> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeleteMarker map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeleteMarker(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $DeleteMarkersTable createAlias(String alias) {
    return $DeleteMarkersTable(attachedDatabase, alias);
  }
}

class DeleteMarker extends DataClass implements Insertable<DeleteMarker> {
  final String id;
  final String hlc;
  final bool deleted;
  const DeleteMarker({
    required this.id,
    required this.hlc,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  DeleteMarkersCompanion toCompanion(bool nullToAbsent) {
    return DeleteMarkersCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
    );
  }

  factory DeleteMarker.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeleteMarker(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  DeleteMarker copyWith({String? id, String? hlc, bool? deleted}) =>
      DeleteMarker(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        deleted: deleted ?? this.deleted,
      );
  DeleteMarker copyWithCompanion(DeleteMarkersCompanion data) {
    return DeleteMarker(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeleteMarker(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeleteMarker &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted);
}

class DeleteMarkersCompanion extends UpdateCompanion<DeleteMarker> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<int> rowid;
  const DeleteMarkersCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeleteMarkersCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc);
  static Insertable<DeleteMarker> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeleteMarkersCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return DeleteMarkersCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeleteMarkersCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedRatesTable extends CachedRates
    with TableInfo<$CachedRatesTable, CachedRate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedRatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _baseMeta = const VerificationMeta('base');
  @override
  late final GeneratedColumn<String> base = GeneratedColumn<String>(
    'base',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quoteMeta = const VerificationMeta('quote');
  @override
  late final GeneratedColumn<String> quote = GeneratedColumn<String>(
    'quote',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateMeta = const VerificationMeta('rate');
  @override
  late final GeneratedColumn<String> rate = GeneratedColumn<String>(
    'rate',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [base, quote, day, rate];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_rates';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedRate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('base')) {
      context.handle(
        _baseMeta,
        base.isAcceptableOrUnknown(data['base']!, _baseMeta),
      );
    } else if (isInserting) {
      context.missing(_baseMeta);
    }
    if (data.containsKey('quote')) {
      context.handle(
        _quoteMeta,
        quote.isAcceptableOrUnknown(data['quote']!, _quoteMeta),
      );
    } else if (isInserting) {
      context.missing(_quoteMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('rate')) {
      context.handle(
        _rateMeta,
        rate.isAcceptableOrUnknown(data['rate']!, _rateMeta),
      );
    } else if (isInserting) {
      context.missing(_rateMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {base, quote, day};
  @override
  CachedRate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedRate(
      base: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base'],
      )!,
      quote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      rate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rate'],
      )!,
    );
  }

  @override
  $CachedRatesTable createAlias(String alias) {
    return $CachedRatesTable(attachedDatabase, alias);
  }
}

class CachedRate extends DataClass implements Insertable<CachedRate> {
  final String base;
  final String quote;

  /// The calendar day the rate is for, as `yyyy-mm-dd`. The latest rate is
  /// kept under the day it was fetched.
  final String day;

  /// An exact decimal.
  final String rate;
  const CachedRate({
    required this.base,
    required this.quote,
    required this.day,
    required this.rate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['base'] = Variable<String>(base);
    map['quote'] = Variable<String>(quote);
    map['day'] = Variable<String>(day);
    map['rate'] = Variable<String>(rate);
    return map;
  }

  CachedRatesCompanion toCompanion(bool nullToAbsent) {
    return CachedRatesCompanion(
      base: Value(base),
      quote: Value(quote),
      day: Value(day),
      rate: Value(rate),
    );
  }

  factory CachedRate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedRate(
      base: serializer.fromJson<String>(json['base']),
      quote: serializer.fromJson<String>(json['quote']),
      day: serializer.fromJson<String>(json['day']),
      rate: serializer.fromJson<String>(json['rate']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'base': serializer.toJson<String>(base),
      'quote': serializer.toJson<String>(quote),
      'day': serializer.toJson<String>(day),
      'rate': serializer.toJson<String>(rate),
    };
  }

  CachedRate copyWith({
    String? base,
    String? quote,
    String? day,
    String? rate,
  }) => CachedRate(
    base: base ?? this.base,
    quote: quote ?? this.quote,
    day: day ?? this.day,
    rate: rate ?? this.rate,
  );
  CachedRate copyWithCompanion(CachedRatesCompanion data) {
    return CachedRate(
      base: data.base.present ? data.base.value : this.base,
      quote: data.quote.present ? data.quote.value : this.quote,
      day: data.day.present ? data.day.value : this.day,
      rate: data.rate.present ? data.rate.value : this.rate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedRate(')
          ..write('base: $base, ')
          ..write('quote: $quote, ')
          ..write('day: $day, ')
          ..write('rate: $rate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(base, quote, day, rate);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedRate &&
          other.base == this.base &&
          other.quote == this.quote &&
          other.day == this.day &&
          other.rate == this.rate);
}

class CachedRatesCompanion extends UpdateCompanion<CachedRate> {
  final Value<String> base;
  final Value<String> quote;
  final Value<String> day;
  final Value<String> rate;
  final Value<int> rowid;
  const CachedRatesCompanion({
    this.base = const Value.absent(),
    this.quote = const Value.absent(),
    this.day = const Value.absent(),
    this.rate = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedRatesCompanion.insert({
    required String base,
    required String quote,
    required String day,
    required String rate,
    this.rowid = const Value.absent(),
  }) : base = Value(base),
       quote = Value(quote),
       day = Value(day),
       rate = Value(rate);
  static Insertable<CachedRate> custom({
    Expression<String>? base,
    Expression<String>? quote,
    Expression<String>? day,
    Expression<String>? rate,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (base != null) 'base': base,
      if (quote != null) 'quote': quote,
      if (day != null) 'day': day,
      if (rate != null) 'rate': rate,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedRatesCompanion copyWith({
    Value<String>? base,
    Value<String>? quote,
    Value<String>? day,
    Value<String>? rate,
    Value<int>? rowid,
  }) {
    return CachedRatesCompanion(
      base: base ?? this.base,
      quote: quote ?? this.quote,
      day: day ?? this.day,
      rate: rate ?? this.rate,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (base.present) {
      map['base'] = Variable<String>(base.value);
    }
    if (quote.present) {
      map['quote'] = Variable<String>(quote.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (rate.present) {
      map['rate'] = Variable<String>(rate.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedRatesCompanion(')
          ..write('base: $base, ')
          ..write('quote: $quote, ')
          ..write('day: $day, ')
          ..write('rate: $rate, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MergeSeenTable extends MergeSeen
    with TableInfo<$MergeSeenTable, SeenRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MergeSeenTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nodeMeta = const VerificationMeta('node');
  @override
  late final GeneratedColumn<String> node = GeneratedColumn<String>(
    'node',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [node, hlc];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merge_seen';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeenRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('node')) {
      context.handle(
        _nodeMeta,
        node.isAcceptableOrUnknown(data['node']!, _nodeMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {node};
  @override
  SeenRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeenRow(
      node: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
    );
  }

  @override
  $MergeSeenTable createAlias(String alias) {
    return $MergeSeenTable(attachedDatabase, alias);
  }
}

class SeenRow extends DataClass implements Insertable<SeenRow> {
  final String node;
  final String hlc;
  const SeenRow({required this.node, required this.hlc});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['node'] = Variable<String>(node);
    map['hlc'] = Variable<String>(hlc);
    return map;
  }

  MergeSeenCompanion toCompanion(bool nullToAbsent) {
    return MergeSeenCompanion(node: Value(node), hlc: Value(hlc));
  }

  factory SeenRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeenRow(
      node: serializer.fromJson<String>(json['node']),
      hlc: serializer.fromJson<String>(json['hlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'node': serializer.toJson<String>(node),
      'hlc': serializer.toJson<String>(hlc),
    };
  }

  SeenRow copyWith({String? node, String? hlc}) =>
      SeenRow(node: node ?? this.node, hlc: hlc ?? this.hlc);
  SeenRow copyWithCompanion(MergeSeenCompanion data) {
    return SeenRow(
      node: data.node.present ? data.node.value : this.node,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeenRow(')
          ..write('node: $node, ')
          ..write('hlc: $hlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(node, hlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeenRow && other.node == this.node && other.hlc == this.hlc);
}

class MergeSeenCompanion extends UpdateCompanion<SeenRow> {
  final Value<String> node;
  final Value<String> hlc;
  final Value<int> rowid;
  const MergeSeenCompanion({
    this.node = const Value.absent(),
    this.hlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MergeSeenCompanion.insert({
    required String node,
    required String hlc,
    this.rowid = const Value.absent(),
  }) : node = Value(node),
       hlc = Value(hlc);
  static Insertable<SeenRow> custom({
    Expression<String>? node,
    Expression<String>? hlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (node != null) 'node': node,
      if (hlc != null) 'hlc': hlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MergeSeenCompanion copyWith({
    Value<String>? node,
    Value<String>? hlc,
    Value<int>? rowid,
  }) {
    return MergeSeenCompanion(
      node: node ?? this.node,
      hlc: hlc ?? this.hlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (node.present) {
      map['node'] = Variable<String>(node.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MergeSeenCompanion(')
          ..write('node: $node, ')
          ..write('hlc: $hlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MergeConflictsTable extends MergeConflicts
    with TableInfo<$MergeConflictsTable, ConflictRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MergeConflictsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, hlc, version];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merge_conflicts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConflictRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConflictRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConflictRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $MergeConflictsTable createAlias(String alias) {
    return $MergeConflictsTable(attachedDatabase, alias);
  }
}

class ConflictRow extends DataClass implements Insertable<ConflictRow> {
  /// The id of the record.
  final String id;

  /// The other version's stamp.
  final String hlc;

  /// The other version, as `MergeRecord` writes it in JSON.
  final String version;
  const ConflictRow({
    required this.id,
    required this.hlc,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['version'] = Variable<String>(version);
    return map;
  }

  MergeConflictsCompanion toCompanion(bool nullToAbsent) {
    return MergeConflictsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      version: Value(version),
    );
  }

  factory ConflictRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConflictRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      version: serializer.fromJson<String>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'version': serializer.toJson<String>(version),
    };
  }

  ConflictRow copyWith({String? id, String? hlc, String? version}) =>
      ConflictRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        version: version ?? this.version,
      );
  ConflictRow copyWithCompanion(MergeConflictsCompanion data) {
    return ConflictRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConflictRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, version);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConflictRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.version == this.version);
}

class MergeConflictsCompanion extends UpdateCompanion<ConflictRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<String> version;
  final Value<int> rowid;
  const MergeConflictsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MergeConflictsCompanion.insert({
    required String id,
    required String hlc,
    required String version,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       version = Value(version);
  static Insertable<ConflictRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<String>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MergeConflictsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<String>? version,
    Value<int>? rowid,
  }) {
    return MergeConflictsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      version: version ?? this.version,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MergeConflictsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeopleTable extends People with TableInfo<$PeopleTable, PersonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeopleTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, hlc, deleted, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'people';
  @override
  VerificationContext validateIntegrity(
    Insertable<PersonRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PersonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersonRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $PeopleTable createAlias(String alias) {
    return $PeopleTable(attachedDatabase, alias);
  }
}

class PersonRow extends DataClass implements Insertable<PersonRow> {
  final String id;
  final String hlc;
  final bool deleted;
  final String name;
  const PersonRow({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['name'] = Variable<String>(name);
    return map;
  }

  PeopleCompanion toCompanion(bool nullToAbsent) {
    return PeopleCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      name: Value(name),
    );
  }

  factory PersonRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersonRow(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'name': serializer.toJson<String>(name),
    };
  }

  PersonRow copyWith({String? id, String? hlc, bool? deleted, String? name}) =>
      PersonRow(
        id: id ?? this.id,
        hlc: hlc ?? this.hlc,
        deleted: deleted ?? this.deleted,
        name: name ?? this.name,
      );
  PersonRow copyWithCompanion(PeopleCompanion data) {
    return PersonRow(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersonRow(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, deleted, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonRow &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.name == this.name);
}

class PeopleCompanion extends UpdateCompanion<PersonRow> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> name;
  final Value<int> rowid;
  const PeopleCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeopleCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       name = Value(name);
  static Insertable<PersonRow> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeopleCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return PeopleCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeopleCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillDraftsTable extends BillDrafts
    with TableInfo<$BillDraftsTable, BillDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _draftMeta = const VerificationMeta('draft');
  @override
  late final GeneratedColumn<String> draft = GeneratedColumn<String>(
    'draft',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, draft];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bill_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<BillDraft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('draft')) {
      context.handle(
        _draftMeta,
        draft.isAcceptableOrUnknown(data['draft']!, _draftMeta),
      );
    } else if (isInserting) {
      context.missing(_draftMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BillDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillDraft(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      draft: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft'],
      )!,
    );
  }

  @override
  $BillDraftsTable createAlias(String alias) {
    return $BillDraftsTable(attachedDatabase, alias);
  }
}

class BillDraft extends DataClass implements Insertable<BillDraft> {
  final int id;
  final String draft;
  const BillDraft({required this.id, required this.draft});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['draft'] = Variable<String>(draft);
    return map;
  }

  BillDraftsCompanion toCompanion(bool nullToAbsent) {
    return BillDraftsCompanion(id: Value(id), draft: Value(draft));
  }

  factory BillDraft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillDraft(
      id: serializer.fromJson<int>(json['id']),
      draft: serializer.fromJson<String>(json['draft']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'draft': serializer.toJson<String>(draft),
    };
  }

  BillDraft copyWith({int? id, String? draft}) =>
      BillDraft(id: id ?? this.id, draft: draft ?? this.draft);
  BillDraft copyWithCompanion(BillDraftsCompanion data) {
    return BillDraft(
      id: data.id.present ? data.id.value : this.id,
      draft: data.draft.present ? data.draft.value : this.draft,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillDraft(')
          ..write('id: $id, ')
          ..write('draft: $draft')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, draft);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillDraft && other.id == this.id && other.draft == this.draft);
}

class BillDraftsCompanion extends UpdateCompanion<BillDraft> {
  final Value<int> id;
  final Value<String> draft;
  const BillDraftsCompanion({
    this.id = const Value.absent(),
    this.draft = const Value.absent(),
  });
  BillDraftsCompanion.insert({
    this.id = const Value.absent(),
    required String draft,
  }) : draft = Value(draft);
  static Insertable<BillDraft> custom({
    Expression<int>? id,
    Expression<String>? draft,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (draft != null) 'draft': draft,
    });
  }

  BillDraftsCompanion copyWith({Value<int>? id, Value<String>? draft}) {
    return BillDraftsCompanion(id: id ?? this.id, draft: draft ?? this.draft);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (draft.present) {
      map['draft'] = Variable<String>(draft.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillDraftsCompanion(')
          ..write('id: $id, ')
          ..write('draft: $draft')
          ..write(')'))
        .toString();
  }
}

class $ReviewItemsTable extends ReviewItems
    with TableInfo<$ReviewItemsTable, ReviewItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReviewReason, String> reason =
      GeneratedColumn<String>(
        'reason',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ReviewReason>($ReviewItemsTable.$converterreason);
  @override
  late final GeneratedColumnWithTypeConverter<MessageKind?, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<MessageKind?>($ReviewItemsTable.$converterkindn);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localTimeMeta = const VerificationMeta(
    'localTime',
  );
  @override
  late final GeneratedColumn<String> localTime = GeneratedColumn<String>(
    'local_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeZoneMeta = const VerificationMeta(
    'timeZone',
  );
  @override
  late final GeneratedColumn<String> timeZone = GeneratedColumn<String>(
    'time_zone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _triesMeta = const VerificationMeta('tries');
  @override
  late final GeneratedColumn<int> tries = GeneratedColumn<int>(
    'tries',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<MessageKind?, String>
  suggestedKind = GeneratedColumn<String>(
    'suggested_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<MessageKind?>($ReviewItemsTable.$convertersuggestedKindn);
  static const VerificationMeta _suggestedAmountMeta = const VerificationMeta(
    'suggestedAmount',
  );
  @override
  late final GeneratedColumn<int> suggestedAmount = GeneratedColumn<int>(
    'suggested_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _suggestedCurrencyMeta = const VerificationMeta(
    'suggestedCurrency',
  );
  @override
  late final GeneratedColumn<String> suggestedCurrency =
      GeneratedColumn<String>(
        'suggested_currency',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _suggestedTitleMeta = const VerificationMeta(
    'suggestedTitle',
  );
  @override
  late final GeneratedColumn<String> suggestedTitle = GeneratedColumn<String>(
    'suggested_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wordingMeta = const VerificationMeta(
    'wording',
  );
  @override
  late final GeneratedColumn<String> wording = GeneratedColumn<String>(
    'wording',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reason,
    kind,
    amount,
    currency,
    accountId,
    day,
    localTime,
    timeZone,
    message,
    tries,
    suggestedKind,
    suggestedAmount,
    suggestedCurrency,
    suggestedTitle,
    wording,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('local_time')) {
      context.handle(
        _localTimeMeta,
        localTime.isAcceptableOrUnknown(data['local_time']!, _localTimeMeta),
      );
    }
    if (data.containsKey('time_zone')) {
      context.handle(
        _timeZoneMeta,
        timeZone.isAcceptableOrUnknown(data['time_zone']!, _timeZoneMeta),
      );
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    }
    if (data.containsKey('tries')) {
      context.handle(
        _triesMeta,
        tries.isAcceptableOrUnknown(data['tries']!, _triesMeta),
      );
    }
    if (data.containsKey('suggested_amount')) {
      context.handle(
        _suggestedAmountMeta,
        suggestedAmount.isAcceptableOrUnknown(
          data['suggested_amount']!,
          _suggestedAmountMeta,
        ),
      );
    }
    if (data.containsKey('suggested_currency')) {
      context.handle(
        _suggestedCurrencyMeta,
        suggestedCurrency.isAcceptableOrUnknown(
          data['suggested_currency']!,
          _suggestedCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('suggested_title')) {
      context.handle(
        _suggestedTitleMeta,
        suggestedTitle.isAcceptableOrUnknown(
          data['suggested_title']!,
          _suggestedTitleMeta,
        ),
      );
    }
    if (data.containsKey('wording')) {
      context.handle(
        _wordingMeta,
        wording.isAcceptableOrUnknown(data['wording']!, _wordingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      reason: $ReviewItemsTable.$converterreason.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reason'],
        )!,
      ),
      kind: $ReviewItemsTable.$converterkindn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        ),
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      localTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_time'],
      ),
      timeZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone'],
      ),
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      ),
      tries: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tries'],
      )!,
      suggestedKind: $ReviewItemsTable.$convertersuggestedKindn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}suggested_kind'],
        ),
      ),
      suggestedAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}suggested_amount'],
      ),
      suggestedCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suggested_currency'],
      ),
      suggestedTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suggested_title'],
      ),
      wording: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wording'],
      ),
    );
  }

  @override
  $ReviewItemsTable createAlias(String alias) {
    return $ReviewItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReviewReason, String, String> $converterreason =
      const EnumNameConverter<ReviewReason>(ReviewReason.values);
  static JsonTypeConverter2<MessageKind, String, String> $converterkind =
      const EnumNameConverter<MessageKind>(MessageKind.values);
  static JsonTypeConverter2<MessageKind?, String?, String?> $converterkindn =
      JsonTypeConverter2.asNullable($converterkind);
  static JsonTypeConverter2<MessageKind, String, String>
  $convertersuggestedKind = const EnumNameConverter<MessageKind>(
    MessageKind.values,
  );
  static JsonTypeConverter2<MessageKind?, String?, String?>
  $convertersuggestedKindn = JsonTypeConverter2.asNullable(
    $convertersuggestedKind,
  );
}

class ReviewItem extends DataClass implements Insertable<ReviewItem> {
  final String id;
  final ReviewReason reason;
  final MessageKind? kind;

  /// What it says was paid, in the currency's smallest unit. Both or neither.
  final int? amount;
  final String? currency;
  final String? accountId;

  /// The day it is about, and when the message came if that is the same day.
  final String day;
  final String? localTime;
  final String? timeZone;

  /// Its text, only while it waits for the on-device model (ADR 0063). Never in
  /// a Backup.
  final String? message;

  /// How often the model was asked: one that keeps closing the app is given up.
  final int tries;

  /// What the model made of it, for the user to judge.
  final MessageKind? suggestedKind;
  final int? suggestedAmount;
  final String? suggestedCurrency;
  final String? suggestedTitle;

  /// The id of its [BankWordings], which holds nothing of its text (ADR 0066).
  final String? wording;
  const ReviewItem({
    required this.id,
    required this.reason,
    this.kind,
    this.amount,
    this.currency,
    this.accountId,
    required this.day,
    this.localTime,
    this.timeZone,
    this.message,
    required this.tries,
    this.suggestedKind,
    this.suggestedAmount,
    this.suggestedCurrency,
    this.suggestedTitle,
    this.wording,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['reason'] = Variable<String>(
        $ReviewItemsTable.$converterreason.toSql(reason),
      );
    }
    if (!nullToAbsent || kind != null) {
      map['kind'] = Variable<String>(
        $ReviewItemsTable.$converterkindn.toSql(kind),
      );
    }
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<int>(amount);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['day'] = Variable<String>(day);
    if (!nullToAbsent || localTime != null) {
      map['local_time'] = Variable<String>(localTime);
    }
    if (!nullToAbsent || timeZone != null) {
      map['time_zone'] = Variable<String>(timeZone);
    }
    if (!nullToAbsent || message != null) {
      map['message'] = Variable<String>(message);
    }
    map['tries'] = Variable<int>(tries);
    if (!nullToAbsent || suggestedKind != null) {
      map['suggested_kind'] = Variable<String>(
        $ReviewItemsTable.$convertersuggestedKindn.toSql(suggestedKind),
      );
    }
    if (!nullToAbsent || suggestedAmount != null) {
      map['suggested_amount'] = Variable<int>(suggestedAmount);
    }
    if (!nullToAbsent || suggestedCurrency != null) {
      map['suggested_currency'] = Variable<String>(suggestedCurrency);
    }
    if (!nullToAbsent || suggestedTitle != null) {
      map['suggested_title'] = Variable<String>(suggestedTitle);
    }
    if (!nullToAbsent || wording != null) {
      map['wording'] = Variable<String>(wording);
    }
    return map;
  }

  ReviewItemsCompanion toCompanion(bool nullToAbsent) {
    return ReviewItemsCompanion(
      id: Value(id),
      reason: Value(reason),
      kind: kind == null && nullToAbsent ? const Value.absent() : Value(kind),
      amount: amount == null && nullToAbsent
          ? const Value.absent()
          : Value(amount),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      day: Value(day),
      localTime: localTime == null && nullToAbsent
          ? const Value.absent()
          : Value(localTime),
      timeZone: timeZone == null && nullToAbsent
          ? const Value.absent()
          : Value(timeZone),
      message: message == null && nullToAbsent
          ? const Value.absent()
          : Value(message),
      tries: Value(tries),
      suggestedKind: suggestedKind == null && nullToAbsent
          ? const Value.absent()
          : Value(suggestedKind),
      suggestedAmount: suggestedAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(suggestedAmount),
      suggestedCurrency: suggestedCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(suggestedCurrency),
      suggestedTitle: suggestedTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(suggestedTitle),
      wording: wording == null && nullToAbsent
          ? const Value.absent()
          : Value(wording),
    );
  }

  factory ReviewItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewItem(
      id: serializer.fromJson<String>(json['id']),
      reason: $ReviewItemsTable.$converterreason.fromJson(
        serializer.fromJson<String>(json['reason']),
      ),
      kind: $ReviewItemsTable.$converterkindn.fromJson(
        serializer.fromJson<String?>(json['kind']),
      ),
      amount: serializer.fromJson<int?>(json['amount']),
      currency: serializer.fromJson<String?>(json['currency']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      day: serializer.fromJson<String>(json['day']),
      localTime: serializer.fromJson<String?>(json['localTime']),
      timeZone: serializer.fromJson<String?>(json['timeZone']),
      message: serializer.fromJson<String?>(json['message']),
      tries: serializer.fromJson<int>(json['tries']),
      suggestedKind: $ReviewItemsTable.$convertersuggestedKindn.fromJson(
        serializer.fromJson<String?>(json['suggestedKind']),
      ),
      suggestedAmount: serializer.fromJson<int?>(json['suggestedAmount']),
      suggestedCurrency: serializer.fromJson<String?>(
        json['suggestedCurrency'],
      ),
      suggestedTitle: serializer.fromJson<String?>(json['suggestedTitle']),
      wording: serializer.fromJson<String?>(json['wording']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'reason': serializer.toJson<String>(
        $ReviewItemsTable.$converterreason.toJson(reason),
      ),
      'kind': serializer.toJson<String?>(
        $ReviewItemsTable.$converterkindn.toJson(kind),
      ),
      'amount': serializer.toJson<int?>(amount),
      'currency': serializer.toJson<String?>(currency),
      'accountId': serializer.toJson<String?>(accountId),
      'day': serializer.toJson<String>(day),
      'localTime': serializer.toJson<String?>(localTime),
      'timeZone': serializer.toJson<String?>(timeZone),
      'message': serializer.toJson<String?>(message),
      'tries': serializer.toJson<int>(tries),
      'suggestedKind': serializer.toJson<String?>(
        $ReviewItemsTable.$convertersuggestedKindn.toJson(suggestedKind),
      ),
      'suggestedAmount': serializer.toJson<int?>(suggestedAmount),
      'suggestedCurrency': serializer.toJson<String?>(suggestedCurrency),
      'suggestedTitle': serializer.toJson<String?>(suggestedTitle),
      'wording': serializer.toJson<String?>(wording),
    };
  }

  ReviewItem copyWith({
    String? id,
    ReviewReason? reason,
    Value<MessageKind?> kind = const Value.absent(),
    Value<int?> amount = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    Value<String?> accountId = const Value.absent(),
    String? day,
    Value<String?> localTime = const Value.absent(),
    Value<String?> timeZone = const Value.absent(),
    Value<String?> message = const Value.absent(),
    int? tries,
    Value<MessageKind?> suggestedKind = const Value.absent(),
    Value<int?> suggestedAmount = const Value.absent(),
    Value<String?> suggestedCurrency = const Value.absent(),
    Value<String?> suggestedTitle = const Value.absent(),
    Value<String?> wording = const Value.absent(),
  }) => ReviewItem(
    id: id ?? this.id,
    reason: reason ?? this.reason,
    kind: kind.present ? kind.value : this.kind,
    amount: amount.present ? amount.value : this.amount,
    currency: currency.present ? currency.value : this.currency,
    accountId: accountId.present ? accountId.value : this.accountId,
    day: day ?? this.day,
    localTime: localTime.present ? localTime.value : this.localTime,
    timeZone: timeZone.present ? timeZone.value : this.timeZone,
    message: message.present ? message.value : this.message,
    tries: tries ?? this.tries,
    suggestedKind: suggestedKind.present
        ? suggestedKind.value
        : this.suggestedKind,
    suggestedAmount: suggestedAmount.present
        ? suggestedAmount.value
        : this.suggestedAmount,
    suggestedCurrency: suggestedCurrency.present
        ? suggestedCurrency.value
        : this.suggestedCurrency,
    suggestedTitle: suggestedTitle.present
        ? suggestedTitle.value
        : this.suggestedTitle,
    wording: wording.present ? wording.value : this.wording,
  );
  ReviewItem copyWithCompanion(ReviewItemsCompanion data) {
    return ReviewItem(
      id: data.id.present ? data.id.value : this.id,
      reason: data.reason.present ? data.reason.value : this.reason,
      kind: data.kind.present ? data.kind.value : this.kind,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      day: data.day.present ? data.day.value : this.day,
      localTime: data.localTime.present ? data.localTime.value : this.localTime,
      timeZone: data.timeZone.present ? data.timeZone.value : this.timeZone,
      message: data.message.present ? data.message.value : this.message,
      tries: data.tries.present ? data.tries.value : this.tries,
      suggestedKind: data.suggestedKind.present
          ? data.suggestedKind.value
          : this.suggestedKind,
      suggestedAmount: data.suggestedAmount.present
          ? data.suggestedAmount.value
          : this.suggestedAmount,
      suggestedCurrency: data.suggestedCurrency.present
          ? data.suggestedCurrency.value
          : this.suggestedCurrency,
      suggestedTitle: data.suggestedTitle.present
          ? data.suggestedTitle.value
          : this.suggestedTitle,
      wording: data.wording.present ? data.wording.value : this.wording,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewItem(')
          ..write('id: $id, ')
          ..write('reason: $reason, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('accountId: $accountId, ')
          ..write('day: $day, ')
          ..write('localTime: $localTime, ')
          ..write('timeZone: $timeZone, ')
          ..write('message: $message, ')
          ..write('tries: $tries, ')
          ..write('suggestedKind: $suggestedKind, ')
          ..write('suggestedAmount: $suggestedAmount, ')
          ..write('suggestedCurrency: $suggestedCurrency, ')
          ..write('suggestedTitle: $suggestedTitle, ')
          ..write('wording: $wording')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    reason,
    kind,
    amount,
    currency,
    accountId,
    day,
    localTime,
    timeZone,
    message,
    tries,
    suggestedKind,
    suggestedAmount,
    suggestedCurrency,
    suggestedTitle,
    wording,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewItem &&
          other.id == this.id &&
          other.reason == this.reason &&
          other.kind == this.kind &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.accountId == this.accountId &&
          other.day == this.day &&
          other.localTime == this.localTime &&
          other.timeZone == this.timeZone &&
          other.message == this.message &&
          other.tries == this.tries &&
          other.suggestedKind == this.suggestedKind &&
          other.suggestedAmount == this.suggestedAmount &&
          other.suggestedCurrency == this.suggestedCurrency &&
          other.suggestedTitle == this.suggestedTitle &&
          other.wording == this.wording);
}

class ReviewItemsCompanion extends UpdateCompanion<ReviewItem> {
  final Value<String> id;
  final Value<ReviewReason> reason;
  final Value<MessageKind?> kind;
  final Value<int?> amount;
  final Value<String?> currency;
  final Value<String?> accountId;
  final Value<String> day;
  final Value<String?> localTime;
  final Value<String?> timeZone;
  final Value<String?> message;
  final Value<int> tries;
  final Value<MessageKind?> suggestedKind;
  final Value<int?> suggestedAmount;
  final Value<String?> suggestedCurrency;
  final Value<String?> suggestedTitle;
  final Value<String?> wording;
  final Value<int> rowid;
  const ReviewItemsCompanion({
    this.id = const Value.absent(),
    this.reason = const Value.absent(),
    this.kind = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.accountId = const Value.absent(),
    this.day = const Value.absent(),
    this.localTime = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.message = const Value.absent(),
    this.tries = const Value.absent(),
    this.suggestedKind = const Value.absent(),
    this.suggestedAmount = const Value.absent(),
    this.suggestedCurrency = const Value.absent(),
    this.suggestedTitle = const Value.absent(),
    this.wording = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReviewItemsCompanion.insert({
    required String id,
    required ReviewReason reason,
    this.kind = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.accountId = const Value.absent(),
    required String day,
    this.localTime = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.message = const Value.absent(),
    this.tries = const Value.absent(),
    this.suggestedKind = const Value.absent(),
    this.suggestedAmount = const Value.absent(),
    this.suggestedCurrency = const Value.absent(),
    this.suggestedTitle = const Value.absent(),
    this.wording = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       reason = Value(reason),
       day = Value(day);
  static Insertable<ReviewItem> custom({
    Expression<String>? id,
    Expression<String>? reason,
    Expression<String>? kind,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<String>? accountId,
    Expression<String>? day,
    Expression<String>? localTime,
    Expression<String>? timeZone,
    Expression<String>? message,
    Expression<int>? tries,
    Expression<String>? suggestedKind,
    Expression<int>? suggestedAmount,
    Expression<String>? suggestedCurrency,
    Expression<String>? suggestedTitle,
    Expression<String>? wording,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reason != null) 'reason': reason,
      if (kind != null) 'kind': kind,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (accountId != null) 'account_id': accountId,
      if (day != null) 'day': day,
      if (localTime != null) 'local_time': localTime,
      if (timeZone != null) 'time_zone': timeZone,
      if (message != null) 'message': message,
      if (tries != null) 'tries': tries,
      if (suggestedKind != null) 'suggested_kind': suggestedKind,
      if (suggestedAmount != null) 'suggested_amount': suggestedAmount,
      if (suggestedCurrency != null) 'suggested_currency': suggestedCurrency,
      if (suggestedTitle != null) 'suggested_title': suggestedTitle,
      if (wording != null) 'wording': wording,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReviewItemsCompanion copyWith({
    Value<String>? id,
    Value<ReviewReason>? reason,
    Value<MessageKind?>? kind,
    Value<int?>? amount,
    Value<String?>? currency,
    Value<String?>? accountId,
    Value<String>? day,
    Value<String?>? localTime,
    Value<String?>? timeZone,
    Value<String?>? message,
    Value<int>? tries,
    Value<MessageKind?>? suggestedKind,
    Value<int?>? suggestedAmount,
    Value<String?>? suggestedCurrency,
    Value<String?>? suggestedTitle,
    Value<String?>? wording,
    Value<int>? rowid,
  }) {
    return ReviewItemsCompanion(
      id: id ?? this.id,
      reason: reason ?? this.reason,
      kind: kind ?? this.kind,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      accountId: accountId ?? this.accountId,
      day: day ?? this.day,
      localTime: localTime ?? this.localTime,
      timeZone: timeZone ?? this.timeZone,
      message: message ?? this.message,
      tries: tries ?? this.tries,
      suggestedKind: suggestedKind ?? this.suggestedKind,
      suggestedAmount: suggestedAmount ?? this.suggestedAmount,
      suggestedCurrency: suggestedCurrency ?? this.suggestedCurrency,
      suggestedTitle: suggestedTitle ?? this.suggestedTitle,
      wording: wording ?? this.wording,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(
        $ReviewItemsTable.$converterreason.toSql(reason.value),
      );
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $ReviewItemsTable.$converterkindn.toSql(kind.value),
      );
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (localTime.present) {
      map['local_time'] = Variable<String>(localTime.value);
    }
    if (timeZone.present) {
      map['time_zone'] = Variable<String>(timeZone.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (tries.present) {
      map['tries'] = Variable<int>(tries.value);
    }
    if (suggestedKind.present) {
      map['suggested_kind'] = Variable<String>(
        $ReviewItemsTable.$convertersuggestedKindn.toSql(suggestedKind.value),
      );
    }
    if (suggestedAmount.present) {
      map['suggested_amount'] = Variable<int>(suggestedAmount.value);
    }
    if (suggestedCurrency.present) {
      map['suggested_currency'] = Variable<String>(suggestedCurrency.value);
    }
    if (suggestedTitle.present) {
      map['suggested_title'] = Variable<String>(suggestedTitle.value);
    }
    if (wording.present) {
      map['wording'] = Variable<String>(wording.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewItemsCompanion(')
          ..write('id: $id, ')
          ..write('reason: $reason, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('accountId: $accountId, ')
          ..write('day: $day, ')
          ..write('localTime: $localTime, ')
          ..write('timeZone: $timeZone, ')
          ..write('message: $message, ')
          ..write('tries: $tries, ')
          ..write('suggestedKind: $suggestedKind, ')
          ..write('suggestedAmount: $suggestedAmount, ')
          ..write('suggestedCurrency: $suggestedCurrency, ')
          ..write('suggestedTitle: $suggestedTitle, ')
          ..write('wording: $wording, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingJobsTable extends ReadingJobs
    with TableInfo<$ReadingJobsTable, ReadingJobRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReadingState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ReadingState>($ReadingJobsTable.$converterstate);
  static const VerificationMeta _triesMeta = const VerificationMeta('tries');
  @override
  late final GeneratedColumn<int> tries = GeneratedColumn<int>(
    'tries',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _photoMeta = const VerificationMeta('photo');
  @override
  late final GeneratedColumn<Uint8List> photo = GeneratedColumn<Uint8List>(
    'photo',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localTimeMeta = const VerificationMeta(
    'localTime',
  );
  @override
  late final GeneratedColumn<String> localTime = GeneratedColumn<String>(
    'local_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeZoneMeta = const VerificationMeta(
    'timeZone',
  );
  @override
  late final GeneratedColumn<String> timeZone = GeneratedColumn<String>(
    'time_zone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _otherTitleMeta = const VerificationMeta(
    'otherTitle',
  );
  @override
  late final GeneratedColumn<String> otherTitle = GeneratedColumn<String>(
    'other_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _otherAmountMeta = const VerificationMeta(
    'otherAmount',
  );
  @override
  late final GeneratedColumn<int> otherAmount = GeneratedColumn<int>(
    'other_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _otherCurrencyMeta = const VerificationMeta(
    'otherCurrency',
  );
  @override
  late final GeneratedColumn<String> otherCurrency = GeneratedColumn<String>(
    'other_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _otherDayMeta = const VerificationMeta(
    'otherDay',
  );
  @override
  late final GeneratedColumn<String> otherDay = GeneratedColumn<String>(
    'other_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    state,
    tries,
    photo,
    title,
    description,
    amount,
    currency,
    day,
    localTime,
    timeZone,
    otherTitle,
    otherAmount,
    otherCurrency,
    otherDay,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingJobRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('tries')) {
      context.handle(
        _triesMeta,
        tries.isAcceptableOrUnknown(data['tries']!, _triesMeta),
      );
    }
    if (data.containsKey('photo')) {
      context.handle(
        _photoMeta,
        photo.isAcceptableOrUnknown(data['photo']!, _photoMeta),
      );
    } else if (isInserting) {
      context.missing(_photoMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('local_time')) {
      context.handle(
        _localTimeMeta,
        localTime.isAcceptableOrUnknown(data['local_time']!, _localTimeMeta),
      );
    }
    if (data.containsKey('time_zone')) {
      context.handle(
        _timeZoneMeta,
        timeZone.isAcceptableOrUnknown(data['time_zone']!, _timeZoneMeta),
      );
    }
    if (data.containsKey('other_title')) {
      context.handle(
        _otherTitleMeta,
        otherTitle.isAcceptableOrUnknown(data['other_title']!, _otherTitleMeta),
      );
    }
    if (data.containsKey('other_amount')) {
      context.handle(
        _otherAmountMeta,
        otherAmount.isAcceptableOrUnknown(
          data['other_amount']!,
          _otherAmountMeta,
        ),
      );
    }
    if (data.containsKey('other_currency')) {
      context.handle(
        _otherCurrencyMeta,
        otherCurrency.isAcceptableOrUnknown(
          data['other_currency']!,
          _otherCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('other_day')) {
      context.handle(
        _otherDayMeta,
        otherDay.isAcceptableOrUnknown(data['other_day']!, _otherDayMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReadingJobRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingJobRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      state: $ReadingJobsTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      tries: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tries'],
      )!,
      photo: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}photo'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      ),
      localTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_time'],
      ),
      timeZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone'],
      ),
      otherTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}other_title'],
      ),
      otherAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}other_amount'],
      ),
      otherCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}other_currency'],
      ),
      otherDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}other_day'],
      ),
    );
  }

  @override
  $ReadingJobsTable createAlias(String alias) {
    return $ReadingJobsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReadingState, String, String> $converterstate =
      const EnumNameConverter<ReadingState>(ReadingState.values);
}

class ReadingJobRow extends DataClass implements Insertable<ReadingJobRow> {
  final String id;

  /// When it was handed over, in milliseconds since the epoch.
  final int createdAt;
  final ReadingState state;

  /// How often reading it was started: one that keeps closing the app is
  /// given up.
  final int tries;
  final Uint8List photo;

  /// What was read, while the user still has to fill in the rest.
  final String? title;
  final String? description;
  final int? amount;
  final String? currency;
  final String? day;
  final String? localTime;
  final String? timeZone;

  /// Where the on-device model read something else (ADR 0063).
  final String? otherTitle;
  final int? otherAmount;
  final String? otherCurrency;
  final String? otherDay;
  const ReadingJobRow({
    required this.id,
    required this.createdAt,
    required this.state,
    required this.tries,
    required this.photo,
    this.title,
    this.description,
    this.amount,
    this.currency,
    this.day,
    this.localTime,
    this.timeZone,
    this.otherTitle,
    this.otherAmount,
    this.otherCurrency,
    this.otherDay,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<int>(createdAt);
    {
      map['state'] = Variable<String>(
        $ReadingJobsTable.$converterstate.toSql(state),
      );
    }
    map['tries'] = Variable<int>(tries);
    map['photo'] = Variable<Uint8List>(photo);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<int>(amount);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    if (!nullToAbsent || day != null) {
      map['day'] = Variable<String>(day);
    }
    if (!nullToAbsent || localTime != null) {
      map['local_time'] = Variable<String>(localTime);
    }
    if (!nullToAbsent || timeZone != null) {
      map['time_zone'] = Variable<String>(timeZone);
    }
    if (!nullToAbsent || otherTitle != null) {
      map['other_title'] = Variable<String>(otherTitle);
    }
    if (!nullToAbsent || otherAmount != null) {
      map['other_amount'] = Variable<int>(otherAmount);
    }
    if (!nullToAbsent || otherCurrency != null) {
      map['other_currency'] = Variable<String>(otherCurrency);
    }
    if (!nullToAbsent || otherDay != null) {
      map['other_day'] = Variable<String>(otherDay);
    }
    return map;
  }

  ReadingJobsCompanion toCompanion(bool nullToAbsent) {
    return ReadingJobsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      state: Value(state),
      tries: Value(tries),
      photo: Value(photo),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      amount: amount == null && nullToAbsent
          ? const Value.absent()
          : Value(amount),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      day: day == null && nullToAbsent ? const Value.absent() : Value(day),
      localTime: localTime == null && nullToAbsent
          ? const Value.absent()
          : Value(localTime),
      timeZone: timeZone == null && nullToAbsent
          ? const Value.absent()
          : Value(timeZone),
      otherTitle: otherTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(otherTitle),
      otherAmount: otherAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(otherAmount),
      otherCurrency: otherCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(otherCurrency),
      otherDay: otherDay == null && nullToAbsent
          ? const Value.absent()
          : Value(otherDay),
    );
  }

  factory ReadingJobRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingJobRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      state: $ReadingJobsTable.$converterstate.fromJson(
        serializer.fromJson<String>(json['state']),
      ),
      tries: serializer.fromJson<int>(json['tries']),
      photo: serializer.fromJson<Uint8List>(json['photo']),
      title: serializer.fromJson<String?>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      amount: serializer.fromJson<int?>(json['amount']),
      currency: serializer.fromJson<String?>(json['currency']),
      day: serializer.fromJson<String?>(json['day']),
      localTime: serializer.fromJson<String?>(json['localTime']),
      timeZone: serializer.fromJson<String?>(json['timeZone']),
      otherTitle: serializer.fromJson<String?>(json['otherTitle']),
      otherAmount: serializer.fromJson<int?>(json['otherAmount']),
      otherCurrency: serializer.fromJson<String?>(json['otherCurrency']),
      otherDay: serializer.fromJson<String?>(json['otherDay']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<int>(createdAt),
      'state': serializer.toJson<String>(
        $ReadingJobsTable.$converterstate.toJson(state),
      ),
      'tries': serializer.toJson<int>(tries),
      'photo': serializer.toJson<Uint8List>(photo),
      'title': serializer.toJson<String?>(title),
      'description': serializer.toJson<String?>(description),
      'amount': serializer.toJson<int?>(amount),
      'currency': serializer.toJson<String?>(currency),
      'day': serializer.toJson<String?>(day),
      'localTime': serializer.toJson<String?>(localTime),
      'timeZone': serializer.toJson<String?>(timeZone),
      'otherTitle': serializer.toJson<String?>(otherTitle),
      'otherAmount': serializer.toJson<int?>(otherAmount),
      'otherCurrency': serializer.toJson<String?>(otherCurrency),
      'otherDay': serializer.toJson<String?>(otherDay),
    };
  }

  ReadingJobRow copyWith({
    String? id,
    int? createdAt,
    ReadingState? state,
    int? tries,
    Uint8List? photo,
    Value<String?> title = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<int?> amount = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    Value<String?> day = const Value.absent(),
    Value<String?> localTime = const Value.absent(),
    Value<String?> timeZone = const Value.absent(),
    Value<String?> otherTitle = const Value.absent(),
    Value<int?> otherAmount = const Value.absent(),
    Value<String?> otherCurrency = const Value.absent(),
    Value<String?> otherDay = const Value.absent(),
  }) => ReadingJobRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    state: state ?? this.state,
    tries: tries ?? this.tries,
    photo: photo ?? this.photo,
    title: title.present ? title.value : this.title,
    description: description.present ? description.value : this.description,
    amount: amount.present ? amount.value : this.amount,
    currency: currency.present ? currency.value : this.currency,
    day: day.present ? day.value : this.day,
    localTime: localTime.present ? localTime.value : this.localTime,
    timeZone: timeZone.present ? timeZone.value : this.timeZone,
    otherTitle: otherTitle.present ? otherTitle.value : this.otherTitle,
    otherAmount: otherAmount.present ? otherAmount.value : this.otherAmount,
    otherCurrency: otherCurrency.present
        ? otherCurrency.value
        : this.otherCurrency,
    otherDay: otherDay.present ? otherDay.value : this.otherDay,
  );
  ReadingJobRow copyWithCompanion(ReadingJobsCompanion data) {
    return ReadingJobRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      state: data.state.present ? data.state.value : this.state,
      tries: data.tries.present ? data.tries.value : this.tries,
      photo: data.photo.present ? data.photo.value : this.photo,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      day: data.day.present ? data.day.value : this.day,
      localTime: data.localTime.present ? data.localTime.value : this.localTime,
      timeZone: data.timeZone.present ? data.timeZone.value : this.timeZone,
      otherTitle: data.otherTitle.present
          ? data.otherTitle.value
          : this.otherTitle,
      otherAmount: data.otherAmount.present
          ? data.otherAmount.value
          : this.otherAmount,
      otherCurrency: data.otherCurrency.present
          ? data.otherCurrency.value
          : this.otherCurrency,
      otherDay: data.otherDay.present ? data.otherDay.value : this.otherDay,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingJobRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('state: $state, ')
          ..write('tries: $tries, ')
          ..write('photo: $photo, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('day: $day, ')
          ..write('localTime: $localTime, ')
          ..write('timeZone: $timeZone, ')
          ..write('otherTitle: $otherTitle, ')
          ..write('otherAmount: $otherAmount, ')
          ..write('otherCurrency: $otherCurrency, ')
          ..write('otherDay: $otherDay')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    state,
    tries,
    $driftBlobEquality.hash(photo),
    title,
    description,
    amount,
    currency,
    day,
    localTime,
    timeZone,
    otherTitle,
    otherAmount,
    otherCurrency,
    otherDay,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingJobRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.state == this.state &&
          other.tries == this.tries &&
          $driftBlobEquality.equals(other.photo, this.photo) &&
          other.title == this.title &&
          other.description == this.description &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.day == this.day &&
          other.localTime == this.localTime &&
          other.timeZone == this.timeZone &&
          other.otherTitle == this.otherTitle &&
          other.otherAmount == this.otherAmount &&
          other.otherCurrency == this.otherCurrency &&
          other.otherDay == this.otherDay);
}

class ReadingJobsCompanion extends UpdateCompanion<ReadingJobRow> {
  final Value<String> id;
  final Value<int> createdAt;
  final Value<ReadingState> state;
  final Value<int> tries;
  final Value<Uint8List> photo;
  final Value<String?> title;
  final Value<String?> description;
  final Value<int?> amount;
  final Value<String?> currency;
  final Value<String?> day;
  final Value<String?> localTime;
  final Value<String?> timeZone;
  final Value<String?> otherTitle;
  final Value<int?> otherAmount;
  final Value<String?> otherCurrency;
  final Value<String?> otherDay;
  final Value<int> rowid;
  const ReadingJobsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.state = const Value.absent(),
    this.tries = const Value.absent(),
    this.photo = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.day = const Value.absent(),
    this.localTime = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.otherTitle = const Value.absent(),
    this.otherAmount = const Value.absent(),
    this.otherCurrency = const Value.absent(),
    this.otherDay = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingJobsCompanion.insert({
    required String id,
    required int createdAt,
    required ReadingState state,
    this.tries = const Value.absent(),
    required Uint8List photo,
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.day = const Value.absent(),
    this.localTime = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.otherTitle = const Value.absent(),
    this.otherAmount = const Value.absent(),
    this.otherCurrency = const Value.absent(),
    this.otherDay = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       state = Value(state),
       photo = Value(photo);
  static Insertable<ReadingJobRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<String>? state,
    Expression<int>? tries,
    Expression<Uint8List>? photo,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? amount,
    Expression<String>? currency,
    Expression<String>? day,
    Expression<String>? localTime,
    Expression<String>? timeZone,
    Expression<String>? otherTitle,
    Expression<int>? otherAmount,
    Expression<String>? otherCurrency,
    Expression<String>? otherDay,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (state != null) 'state': state,
      if (tries != null) 'tries': tries,
      if (photo != null) 'photo': photo,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (day != null) 'day': day,
      if (localTime != null) 'local_time': localTime,
      if (timeZone != null) 'time_zone': timeZone,
      if (otherTitle != null) 'other_title': otherTitle,
      if (otherAmount != null) 'other_amount': otherAmount,
      if (otherCurrency != null) 'other_currency': otherCurrency,
      if (otherDay != null) 'other_day': otherDay,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingJobsCompanion copyWith({
    Value<String>? id,
    Value<int>? createdAt,
    Value<ReadingState>? state,
    Value<int>? tries,
    Value<Uint8List>? photo,
    Value<String?>? title,
    Value<String?>? description,
    Value<int?>? amount,
    Value<String?>? currency,
    Value<String?>? day,
    Value<String?>? localTime,
    Value<String?>? timeZone,
    Value<String?>? otherTitle,
    Value<int?>? otherAmount,
    Value<String?>? otherCurrency,
    Value<String?>? otherDay,
    Value<int>? rowid,
  }) {
    return ReadingJobsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      state: state ?? this.state,
      tries: tries ?? this.tries,
      photo: photo ?? this.photo,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      day: day ?? this.day,
      localTime: localTime ?? this.localTime,
      timeZone: timeZone ?? this.timeZone,
      otherTitle: otherTitle ?? this.otherTitle,
      otherAmount: otherAmount ?? this.otherAmount,
      otherCurrency: otherCurrency ?? this.otherCurrency,
      otherDay: otherDay ?? this.otherDay,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $ReadingJobsTable.$converterstate.toSql(state.value),
      );
    }
    if (tries.present) {
      map['tries'] = Variable<int>(tries.value);
    }
    if (photo.present) {
      map['photo'] = Variable<Uint8List>(photo.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (localTime.present) {
      map['local_time'] = Variable<String>(localTime.value);
    }
    if (timeZone.present) {
      map['time_zone'] = Variable<String>(timeZone.value);
    }
    if (otherTitle.present) {
      map['other_title'] = Variable<String>(otherTitle.value);
    }
    if (otherAmount.present) {
      map['other_amount'] = Variable<int>(otherAmount.value);
    }
    if (otherCurrency.present) {
      map['other_currency'] = Variable<String>(otherCurrency.value);
    }
    if (otherDay.present) {
      map['other_day'] = Variable<String>(otherDay.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingJobsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('state: $state, ')
          ..write('tries: $tries, ')
          ..write('photo: $photo, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('day: $day, ')
          ..write('localTime: $localTime, ')
          ..write('timeZone: $timeZone, ')
          ..write('otherTitle: $otherTitle, ')
          ..write('otherAmount: $otherAmount, ')
          ..write('otherCurrency: $otherCurrency, ')
          ..write('otherDay: $otherDay, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReceiptLayoutsTable extends ReceiptLayouts
    with TableInfo<$ReceiptLayoutsTable, ReceiptLayout> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReceiptLayoutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _shopMeta = const VerificationMeta('shop');
  @override
  late final GeneratedColumn<String> shop = GeneratedColumn<String>(
    'shop',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shapeMeta = const VerificationMeta('shape');
  @override
  late final GeneratedColumn<String> shape = GeneratedColumn<String>(
    'shape',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _matchesMeta = const VerificationMeta(
    'matches',
  );
  @override
  late final GeneratedColumn<int> matches = GeneratedColumn<int>(
    'matches',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    shop,
    shape,
    total,
    quantity,
    matches,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'receipt_layouts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReceiptLayout> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('shop')) {
      context.handle(
        _shopMeta,
        shop.isAcceptableOrUnknown(data['shop']!, _shopMeta),
      );
    } else if (isInserting) {
      context.missing(_shopMeta);
    }
    if (data.containsKey('shape')) {
      context.handle(
        _shapeMeta,
        shape.isAcceptableOrUnknown(data['shape']!, _shapeMeta),
      );
    } else if (isInserting) {
      context.missing(_shapeMeta);
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('matches')) {
      context.handle(
        _matchesMeta,
        matches.isAcceptableOrUnknown(data['matches']!, _matchesMeta),
      );
    } else if (isInserting) {
      context.missing(_matchesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReceiptLayout map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReceiptLayout(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      shop: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shop'],
      )!,
      shape: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shape'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      ),
      matches: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}matches'],
      )!,
    );
  }

  @override
  $ReceiptLayoutsTable createAlias(String alias) {
    return $ReceiptLayoutsTable(attachedDatabase, alias);
  }
}

class ReceiptLayout extends DataClass implements Insertable<ReceiptLayout> {
  final String id;
  final String hlc;
  final bool deleted;
  final String shop;

  /// Where a line's numbers stand around the name: `ReceiptLine.shape`.
  final String shape;

  /// Which of the numbers is the total, and which the quantity.
  final int total;
  final int? quantity;

  /// How many answers in a row were the same.
  final int matches;
  const ReceiptLayout({
    required this.id,
    required this.hlc,
    required this.deleted,
    required this.shop,
    required this.shape,
    required this.total,
    this.quantity,
    required this.matches,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    map['shop'] = Variable<String>(shop);
    map['shape'] = Variable<String>(shape);
    map['total'] = Variable<int>(total);
    if (!nullToAbsent || quantity != null) {
      map['quantity'] = Variable<int>(quantity);
    }
    map['matches'] = Variable<int>(matches);
    return map;
  }

  ReceiptLayoutsCompanion toCompanion(bool nullToAbsent) {
    return ReceiptLayoutsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      shop: Value(shop),
      shape: Value(shape),
      total: Value(total),
      quantity: quantity == null && nullToAbsent
          ? const Value.absent()
          : Value(quantity),
      matches: Value(matches),
    );
  }

  factory ReceiptLayout.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReceiptLayout(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      shop: serializer.fromJson<String>(json['shop']),
      shape: serializer.fromJson<String>(json['shape']),
      total: serializer.fromJson<int>(json['total']),
      quantity: serializer.fromJson<int?>(json['quantity']),
      matches: serializer.fromJson<int>(json['matches']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'shop': serializer.toJson<String>(shop),
      'shape': serializer.toJson<String>(shape),
      'total': serializer.toJson<int>(total),
      'quantity': serializer.toJson<int?>(quantity),
      'matches': serializer.toJson<int>(matches),
    };
  }

  ReceiptLayout copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    String? shop,
    String? shape,
    int? total,
    Value<int?> quantity = const Value.absent(),
    int? matches,
  }) => ReceiptLayout(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    shop: shop ?? this.shop,
    shape: shape ?? this.shape,
    total: total ?? this.total,
    quantity: quantity.present ? quantity.value : this.quantity,
    matches: matches ?? this.matches,
  );
  ReceiptLayout copyWithCompanion(ReceiptLayoutsCompanion data) {
    return ReceiptLayout(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      shop: data.shop.present ? data.shop.value : this.shop,
      shape: data.shape.present ? data.shape.value : this.shape,
      total: data.total.present ? data.total.value : this.total,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      matches: data.matches.present ? data.matches.value : this.matches,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReceiptLayout(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('shop: $shop, ')
          ..write('shape: $shape, ')
          ..write('total: $total, ')
          ..write('quantity: $quantity, ')
          ..write('matches: $matches')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, hlc, deleted, shop, shape, total, quantity, matches);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReceiptLayout &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.shop == this.shop &&
          other.shape == this.shape &&
          other.total == this.total &&
          other.quantity == this.quantity &&
          other.matches == this.matches);
}

class ReceiptLayoutsCompanion extends UpdateCompanion<ReceiptLayout> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<String> shop;
  final Value<String> shape;
  final Value<int> total;
  final Value<int?> quantity;
  final Value<int> matches;
  final Value<int> rowid;
  const ReceiptLayoutsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.shop = const Value.absent(),
    this.shape = const Value.absent(),
    this.total = const Value.absent(),
    this.quantity = const Value.absent(),
    this.matches = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReceiptLayoutsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    required String shop,
    required String shape,
    required int total,
    this.quantity = const Value.absent(),
    required int matches,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       shop = Value(shop),
       shape = Value(shape),
       total = Value(total),
       matches = Value(matches);
  static Insertable<ReceiptLayout> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? shop,
    Expression<String>? shape,
    Expression<int>? total,
    Expression<int>? quantity,
    Expression<int>? matches,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (shop != null) 'shop': shop,
      if (shape != null) 'shape': shape,
      if (total != null) 'total': total,
      if (quantity != null) 'quantity': quantity,
      if (matches != null) 'matches': matches,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReceiptLayoutsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<String>? shop,
    Value<String>? shape,
    Value<int>? total,
    Value<int?>? quantity,
    Value<int>? matches,
    Value<int>? rowid,
  }) {
    return ReceiptLayoutsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      shop: shop ?? this.shop,
      shape: shape ?? this.shape,
      total: total ?? this.total,
      quantity: quantity ?? this.quantity,
      matches: matches ?? this.matches,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (shop.present) {
      map['shop'] = Variable<String>(shop.value);
    }
    if (shape.present) {
      map['shape'] = Variable<String>(shape.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (matches.present) {
      map['matches'] = Variable<int>(matches.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReceiptLayoutsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('shop: $shop, ')
          ..write('shape: $shape, ')
          ..write('total: $total, ')
          ..write('quantity: $quantity, ')
          ..write('matches: $matches, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BankWordingsTable extends BankWordings
    with TableInfo<$BankWordingsTable, BankWording> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BankWordingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hlcMeta = const VerificationMeta('hlc');
  @override
  late final GeneratedColumn<String> hlc = GeneratedColumn<String>(
    'hlc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<MessageKind?, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<MessageKind?>($BankWordingsTable.$converterkindn);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _matchesMeta = const VerificationMeta(
    'matches',
  );
  @override
  late final GeneratedColumn<int> matches = GeneratedColumn<int>(
    'matches',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hlc,
    deleted,
    kind,
    accountId,
    matches,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bank_wordings';
  @override
  VerificationContext validateIntegrity(
    Insertable<BankWording> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('hlc')) {
      context.handle(
        _hlcMeta,
        hlc.isAcceptableOrUnknown(data['hlc']!, _hlcMeta),
      );
    } else if (isInserting) {
      context.missing(_hlcMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('matches')) {
      context.handle(
        _matchesMeta,
        matches.isAcceptableOrUnknown(data['matches']!, _matchesMeta),
      );
    } else if (isInserting) {
      context.missing(_matchesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BankWording map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BankWording(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hlc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hlc'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      kind: $BankWordingsTable.$converterkindn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        ),
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      matches: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}matches'],
      )!,
    );
  }

  @override
  $BankWordingsTable createAlias(String alias) {
    return $BankWordingsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MessageKind, String, String> $converterkind =
      const EnumNameConverter<MessageKind>(MessageKind.values);
  static JsonTypeConverter2<MessageKind?, String?, String?> $converterkindn =
      JsonTypeConverter2.asNullable($converterkind);
}

class BankWording extends DataClass implements Insertable<BankWording> {
  final String id;
  final String hlc;
  final bool deleted;

  /// Null for no transaction at all.
  final MessageKind? kind;

  /// An Account it was about, to name it by in the list.
  final String? accountId;
  final int matches;
  const BankWording({
    required this.id,
    required this.hlc,
    required this.deleted,
    this.kind,
    this.accountId,
    required this.matches,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['hlc'] = Variable<String>(hlc);
    map['deleted'] = Variable<bool>(deleted);
    if (!nullToAbsent || kind != null) {
      map['kind'] = Variable<String>(
        $BankWordingsTable.$converterkindn.toSql(kind),
      );
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['matches'] = Variable<int>(matches);
    return map;
  }

  BankWordingsCompanion toCompanion(bool nullToAbsent) {
    return BankWordingsCompanion(
      id: Value(id),
      hlc: Value(hlc),
      deleted: Value(deleted),
      kind: kind == null && nullToAbsent ? const Value.absent() : Value(kind),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      matches: Value(matches),
    );
  }

  factory BankWording.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BankWording(
      id: serializer.fromJson<String>(json['id']),
      hlc: serializer.fromJson<String>(json['hlc']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      kind: $BankWordingsTable.$converterkindn.fromJson(
        serializer.fromJson<String?>(json['kind']),
      ),
      accountId: serializer.fromJson<String?>(json['accountId']),
      matches: serializer.fromJson<int>(json['matches']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hlc': serializer.toJson<String>(hlc),
      'deleted': serializer.toJson<bool>(deleted),
      'kind': serializer.toJson<String?>(
        $BankWordingsTable.$converterkindn.toJson(kind),
      ),
      'accountId': serializer.toJson<String?>(accountId),
      'matches': serializer.toJson<int>(matches),
    };
  }

  BankWording copyWith({
    String? id,
    String? hlc,
    bool? deleted,
    Value<MessageKind?> kind = const Value.absent(),
    Value<String?> accountId = const Value.absent(),
    int? matches,
  }) => BankWording(
    id: id ?? this.id,
    hlc: hlc ?? this.hlc,
    deleted: deleted ?? this.deleted,
    kind: kind.present ? kind.value : this.kind,
    accountId: accountId.present ? accountId.value : this.accountId,
    matches: matches ?? this.matches,
  );
  BankWording copyWithCompanion(BankWordingsCompanion data) {
    return BankWording(
      id: data.id.present ? data.id.value : this.id,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      kind: data.kind.present ? data.kind.value : this.kind,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      matches: data.matches.present ? data.matches.value : this.matches,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BankWording(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('kind: $kind, ')
          ..write('accountId: $accountId, ')
          ..write('matches: $matches')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hlc, deleted, kind, accountId, matches);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BankWording &&
          other.id == this.id &&
          other.hlc == this.hlc &&
          other.deleted == this.deleted &&
          other.kind == this.kind &&
          other.accountId == this.accountId &&
          other.matches == this.matches);
}

class BankWordingsCompanion extends UpdateCompanion<BankWording> {
  final Value<String> id;
  final Value<String> hlc;
  final Value<bool> deleted;
  final Value<MessageKind?> kind;
  final Value<String?> accountId;
  final Value<int> matches;
  final Value<int> rowid;
  const BankWordingsCompanion({
    this.id = const Value.absent(),
    this.hlc = const Value.absent(),
    this.deleted = const Value.absent(),
    this.kind = const Value.absent(),
    this.accountId = const Value.absent(),
    this.matches = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BankWordingsCompanion.insert({
    required String id,
    required String hlc,
    this.deleted = const Value.absent(),
    this.kind = const Value.absent(),
    this.accountId = const Value.absent(),
    required int matches,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hlc = Value(hlc),
       matches = Value(matches);
  static Insertable<BankWording> custom({
    Expression<String>? id,
    Expression<String>? hlc,
    Expression<bool>? deleted,
    Expression<String>? kind,
    Expression<String>? accountId,
    Expression<int>? matches,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hlc != null) 'hlc': hlc,
      if (deleted != null) 'deleted': deleted,
      if (kind != null) 'kind': kind,
      if (accountId != null) 'account_id': accountId,
      if (matches != null) 'matches': matches,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BankWordingsCompanion copyWith({
    Value<String>? id,
    Value<String>? hlc,
    Value<bool>? deleted,
    Value<MessageKind?>? kind,
    Value<String?>? accountId,
    Value<int>? matches,
    Value<int>? rowid,
  }) {
    return BankWordingsCompanion(
      id: id ?? this.id,
      hlc: hlc ?? this.hlc,
      deleted: deleted ?? this.deleted,
      kind: kind ?? this.kind,
      accountId: accountId ?? this.accountId,
      matches: matches ?? this.matches,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(hlc.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $BankWordingsTable.$converterkindn.toSql(kind.value),
      );
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (matches.present) {
      map['matches'] = Variable<int>(matches.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BankWordingsCompanion(')
          ..write('id: $id, ')
          ..write('hlc: $hlc, ')
          ..write('deleted: $deleted, ')
          ..write('kind: $kind, ')
          ..write('accountId: $accountId, ')
          ..write('matches: $matches, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WordingEntriesTable extends WordingEntries
    with TableInfo<$WordingEntriesTable, WordingEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WordingEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wordingIdMeta = const VerificationMeta(
    'wordingId',
  );
  @override
  late final GeneratedColumn<String> wordingId = GeneratedColumn<String>(
    'wording_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryType>($WordingEntriesTable.$convertertype);
  @override
  List<GeneratedColumn> get $columns => [entryId, wordingId, type];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wording_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<WordingEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('wording_id')) {
      context.handle(
        _wordingIdMeta,
        wordingId.isAcceptableOrUnknown(data['wording_id']!, _wordingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_wordingIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId};
  @override
  WordingEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WordingEntry(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      wordingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wording_id'],
      )!,
      type: $WordingEntriesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
    );
  }

  @override
  $WordingEntriesTable createAlias(String alias) {
    return $WordingEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntryType, String, String> $convertertype =
      const EnumNameConverter<EntryType>(EntryType.values);
}

class WordingEntry extends DataClass implements Insertable<WordingEntry> {
  final String entryId;
  final String wordingId;

  /// What it was made as.
  final EntryType type;
  const WordingEntry({
    required this.entryId,
    required this.wordingId,
    required this.type,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['wording_id'] = Variable<String>(wordingId);
    {
      map['type'] = Variable<String>(
        $WordingEntriesTable.$convertertype.toSql(type),
      );
    }
    return map;
  }

  WordingEntriesCompanion toCompanion(bool nullToAbsent) {
    return WordingEntriesCompanion(
      entryId: Value(entryId),
      wordingId: Value(wordingId),
      type: Value(type),
    );
  }

  factory WordingEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WordingEntry(
      entryId: serializer.fromJson<String>(json['entryId']),
      wordingId: serializer.fromJson<String>(json['wordingId']),
      type: $WordingEntriesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'wordingId': serializer.toJson<String>(wordingId),
      'type': serializer.toJson<String>(
        $WordingEntriesTable.$convertertype.toJson(type),
      ),
    };
  }

  WordingEntry copyWith({
    String? entryId,
    String? wordingId,
    EntryType? type,
  }) => WordingEntry(
    entryId: entryId ?? this.entryId,
    wordingId: wordingId ?? this.wordingId,
    type: type ?? this.type,
  );
  WordingEntry copyWithCompanion(WordingEntriesCompanion data) {
    return WordingEntry(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      wordingId: data.wordingId.present ? data.wordingId.value : this.wordingId,
      type: data.type.present ? data.type.value : this.type,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WordingEntry(')
          ..write('entryId: $entryId, ')
          ..write('wordingId: $wordingId, ')
          ..write('type: $type')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entryId, wordingId, type);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WordingEntry &&
          other.entryId == this.entryId &&
          other.wordingId == this.wordingId &&
          other.type == this.type);
}

class WordingEntriesCompanion extends UpdateCompanion<WordingEntry> {
  final Value<String> entryId;
  final Value<String> wordingId;
  final Value<EntryType> type;
  final Value<int> rowid;
  const WordingEntriesCompanion({
    this.entryId = const Value.absent(),
    this.wordingId = const Value.absent(),
    this.type = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WordingEntriesCompanion.insert({
    required String entryId,
    required String wordingId,
    required EntryType type,
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       wordingId = Value(wordingId),
       type = Value(type);
  static Insertable<WordingEntry> custom({
    Expression<String>? entryId,
    Expression<String>? wordingId,
    Expression<String>? type,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (wordingId != null) 'wording_id': wordingId,
      if (type != null) 'type': type,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WordingEntriesCompanion copyWith({
    Value<String>? entryId,
    Value<String>? wordingId,
    Value<EntryType>? type,
    Value<int>? rowid,
  }) {
    return WordingEntriesCompanion(
      entryId: entryId ?? this.entryId,
      wordingId: wordingId ?? this.wordingId,
      type: type ?? this.type,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (wordingId.present) {
      map['wording_id'] = Variable<String>(wordingId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $WordingEntriesTable.$convertertype.toSql(type.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordingEntriesCompanion(')
          ..write('entryId: $entryId, ')
          ..write('wordingId: $wordingId, ')
          ..write('type: $type, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $MonthlyBudgetsTable monthlyBudgets = $MonthlyBudgetsTable(this);
  late final $LimitsTable limits = $LimitsTable(this);
  late final $TripsTable trips = $TripsTable(this);
  late final $GoalsTable goals = $GoalsTable(this);
  late final $DebitCardsTable debitCards = $DebitCardsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $CategoryRulesTable categoryRules = $CategoryRulesTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $EntriesTable entries = $EntriesTable(this);
  late final $EntryTagsTable entryTags = $EntryTagsTable(this);
  late final $RecurringRulesTable recurringRules = $RecurringRulesTable(this);
  late final $InstallmentPlansTable installmentPlans = $InstallmentPlansTable(
    this,
  );
  late final $InstallmentPaymentsTable installmentPayments =
      $InstallmentPaymentsTable(this);
  late final $InstallmentFeesTable installmentFees = $InstallmentFeesTable(
    this,
  );
  late final $InstallmentFeePaymentsTable installmentFeePayments =
      $InstallmentFeePaymentsTable(this);
  late final $LegsTable legs = $LegsTable(this);
  late final $DeleteMarkersTable deleteMarkers = $DeleteMarkersTable(this);
  late final $CachedRatesTable cachedRates = $CachedRatesTable(this);
  late final $MergeSeenTable mergeSeen = $MergeSeenTable(this);
  late final $MergeConflictsTable mergeConflicts = $MergeConflictsTable(this);
  late final $PeopleTable people = $PeopleTable(this);
  late final $BillDraftsTable billDrafts = $BillDraftsTable(this);
  late final $ReviewItemsTable reviewItems = $ReviewItemsTable(this);
  late final $ReadingJobsTable readingJobs = $ReadingJobsTable(this);
  late final $ReceiptLayoutsTable receiptLayouts = $ReceiptLayoutsTable(this);
  late final $BankWordingsTable bankWordings = $BankWordingsTable(this);
  late final $WordingEntriesTable wordingEntries = $WordingEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    appSettings,
    accounts,
    monthlyBudgets,
    limits,
    trips,
    goals,
    debitCards,
    categories,
    categoryRules,
    tags,
    entries,
    entryTags,
    recurringRules,
    installmentPlans,
    installmentPayments,
    installmentFees,
    installmentFeePayments,
    legs,
    deleteMarkers,
    cachedRates,
    mergeSeen,
    mergeConflicts,
    people,
    billDrafts,
    reviewItems,
    readingJobs,
    receiptLayouts,
    bankWordings,
    wordingEntries,
  ];
}

typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required String defaultCurrency,
      Value<String?> displayCurrency,
      Value<bool> locationBasedCurrency,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<String> defaultCurrency,
      Value<String?> displayCurrency,
      Value<bool> locationBasedCurrency,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultCurrency => $composableBuilder(
    column: $table.defaultCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayCurrency => $composableBuilder(
    column: $table.displayCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get locationBasedCurrency => $composableBuilder(
    column: $table.locationBasedCurrency,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultCurrency => $composableBuilder(
    column: $table.defaultCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayCurrency => $composableBuilder(
    column: $table.displayCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get locationBasedCurrency => $composableBuilder(
    column: $table.locationBasedCurrency,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get defaultCurrency => $composableBuilder(
    column: $table.defaultCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayCurrency => $composableBuilder(
    column: $table.displayCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get locationBasedCurrency => $composableBuilder(
    column: $table.locationBasedCurrency,
    builder: (column) => column,
  );
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> defaultCurrency = const Value.absent(),
                Value<String?> displayCurrency = const Value.absent(),
                Value<bool> locationBasedCurrency = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                defaultCurrency: defaultCurrency,
                displayCurrency: displayCurrency,
                locationBasedCurrency: locationBasedCurrency,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String defaultCurrency,
                Value<String?> displayCurrency = const Value.absent(),
                Value<bool> locationBasedCurrency = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                defaultCurrency: defaultCurrency,
                displayCurrency: displayCurrency,
                locationBasedCurrency: locationBasedCurrency,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSetting>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  required AccountType type,
  required String currency,
  Value<String?> name,
  Value<int> openingBalance,
  Value<int?> creditLimit,
  Value<int?> statementDay,
  Value<int?> dueDay,
  Value<String?> last4,
  Value<bool> isDefault,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<AccountType> type,
  Value<String> currency,
  Value<String?> name,
  Value<int> openingBalance,
  Value<int?> creditLimit,
  Value<int?> statementDay,
  Value<int?> dueDay,
  Value<String?> last4,
  Value<bool> isDefault,
  Value<int> rowid,
});

final class $$AccountsTableReferences
    extends BaseReferences<_$AppDatabase, $AccountsTable, Account> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$DebitCardsTable, List<DebitCard>>
  _debitCardsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.debitCards,
    aliasName: 'accounts__id__debit_cards__bank_account_id',
  );

  $$DebitCardsTableProcessedTableManager get debitCardsRefs {
    final manager = $$DebitCardsTableTableManager(
      $_db,
      $_db.debitCards,
    ).filter((f) => f.bankAccountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_debitCardsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RecurringRulesTable, List<RuleRow>>
  _recurringRulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.recurringRules,
    aliasName: 'accounts__id__recurring_rules__account_id',
  );

  $$RecurringRulesTableProcessedTableManager get recurringRulesRefs {
    final manager = $$RecurringRulesTableTableManager(
      $_db,
      $_db.recurringRules,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_recurringRulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$InstallmentPlansTable, List<InstallmentPlanRow>>
  _installmentPlansRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.installmentPlans,
    aliasName: 'accounts__id__installment_plans__account_id',
  );

  $$InstallmentPlansTableProcessedTableManager get installmentPlansRefs {
    final manager = $$InstallmentPlansTableTableManager(
      $_db,
      $_db.installmentPlans,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _installmentPlansRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LegsTable, List<Leg>> _legsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.legs,
    aliasName: 'accounts__id__legs__account_id',
  );

  $$LegsTableProcessedTableManager get legsRefs {
    final manager = $$LegsTableTableManager(
      $_db,
      $_db.legs,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_legsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AccountType, AccountType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openingBalance => $composableBuilder(
    column: $table.openingBalance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> debitCardsRefs(
    Expression<bool> Function($$DebitCardsTableFilterComposer f) f,
  ) {
    final $$DebitCardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitCards,
      getReferencedColumn: (t) => t.bankAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebitCardsTableFilterComposer(
            $db: $db,
            $table: $db.debitCards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> recurringRulesRefs(
    Expression<bool> Function($$RecurringRulesTableFilterComposer f) f,
  ) {
    final $$RecurringRulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recurringRules,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringRulesTableFilterComposer(
            $db: $db,
            $table: $db.recurringRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> installmentPlansRefs(
    Expression<bool> Function($$InstallmentPlansTableFilterComposer f) f,
  ) {
    final $$InstallmentPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableFilterComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> legsRefs(
    Expression<bool> Function($$LegsTableFilterComposer f) f,
  ) {
    final $$LegsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.legs,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LegsTableFilterComposer(
            $db: $db,
            $table: $db.legs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openingBalance => $composableBuilder(
    column: $table.openingBalance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AccountType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get openingBalance => $composableBuilder(
    column: $table.openingBalance,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => column,
  );

  GeneratedColumn<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => column);

  GeneratedColumn<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  Expression<T> debitCardsRefs<T extends Object>(
    Expression<T> Function($$DebitCardsTableAnnotationComposer a) f,
  ) {
    final $$DebitCardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.debitCards,
      getReferencedColumn: (t) => t.bankAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DebitCardsTableAnnotationComposer(
            $db: $db,
            $table: $db.debitCards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> recurringRulesRefs<T extends Object>(
    Expression<T> Function($$RecurringRulesTableAnnotationComposer a) f,
  ) {
    final $$RecurringRulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recurringRules,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringRulesTableAnnotationComposer(
            $db: $db,
            $table: $db.recurringRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> installmentPlansRefs<T extends Object>(
    Expression<T> Function($$InstallmentPlansTableAnnotationComposer a) f,
  ) {
    final $$InstallmentPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> legsRefs<T extends Object>(
    Expression<T> Function($$LegsTableAnnotationComposer a) f,
  ) {
    final $$LegsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.legs,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LegsTableAnnotationComposer(
            $db: $db,
            $table: $db.legs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          Account,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (Account, $$AccountsTableReferences),
          Account,
          PrefetchHooks Function({
            bool debitCardsRefs,
            bool recurringRulesRefs,
            bool installmentPlansRefs,
            bool legsRefs,
          })
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<AccountType> type = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<int> openingBalance = const Value.absent(),
                Value<int?> creditLimit = const Value.absent(),
                Value<int?> statementDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                type: type,
                currency: currency,
                name: name,
                openingBalance: openingBalance,
                creditLimit: creditLimit,
                statementDay: statementDay,
                dueDay: dueDay,
                last4: last4,
                isDefault: isDefault,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required AccountType type,
                required String currency,
                Value<String?> name = const Value.absent(),
                Value<int> openingBalance = const Value.absent(),
                Value<int?> creditLimit = const Value.absent(),
                Value<int?> statementDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                type: type,
                currency: currency,
                name: name,
                openingBalance: openingBalance,
                creditLimit: creditLimit,
                statementDay: statementDay,
                dueDay: dueDay,
                last4: last4,
                isDefault: isDefault,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, Account>(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                debitCardsRefs = false,
                recurringRulesRefs = false,
                installmentPlansRefs = false,
                legsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (debitCardsRefs) db.debitCards,
                    if (recurringRulesRefs) db.recurringRules,
                    if (installmentPlansRefs) db.installmentPlans,
                    if (legsRefs) db.legs,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (debitCardsRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          DebitCard,
                          $DebitCardsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._debitCardsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).debitCardsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'bank_account_id',
                          typedResults: items,
                        ),
                      if (recurringRulesRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          RuleRow,
                          $RecurringRulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._recurringRulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).recurringRulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (installmentPlansRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          InstallmentPlanRow,
                          $InstallmentPlansTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._installmentPlansRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).installmentPlansRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (legsRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          Leg,
                          $LegsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._legsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(db, table, p0).legsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      Account,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (Account, $$AccountsTableReferences),
      Account,
      PrefetchHooks Function({
        bool debitCardsRefs,
        bool recurringRulesRefs,
        bool installmentPlansRefs,
        bool legsRefs,
      })
    >;
typedef $$MonthlyBudgetsTableCreateCompanionBuilder =
    MonthlyBudgetsCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required String month,
      required int amount,
      required String currency,
      Value<int> rowid,
    });
typedef $$MonthlyBudgetsTableUpdateCompanionBuilder =
    MonthlyBudgetsCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<String> month,
      Value<int> amount,
      Value<String> currency,
      Value<int> rowid,
    });

class $$MonthlyBudgetsTableFilterComposer
    extends Composer<_$AppDatabase, $MonthlyBudgetsTable> {
  $$MonthlyBudgetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MonthlyBudgetsTableOrderingComposer
    extends Composer<_$AppDatabase, $MonthlyBudgetsTable> {
  $$MonthlyBudgetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MonthlyBudgetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonthlyBudgetsTable> {
  $$MonthlyBudgetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);
}

class $$MonthlyBudgetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonthlyBudgetsTable,
          MonthlyBudget,
          $$MonthlyBudgetsTableFilterComposer,
          $$MonthlyBudgetsTableOrderingComposer,
          $$MonthlyBudgetsTableAnnotationComposer,
          $$MonthlyBudgetsTableCreateCompanionBuilder,
          $$MonthlyBudgetsTableUpdateCompanionBuilder,
          (
            MonthlyBudget,
            BaseReferences<_$AppDatabase, $MonthlyBudgetsTable, MonthlyBudget>,
          ),
          MonthlyBudget,
          PrefetchHooks Function()
        > {
  $$MonthlyBudgetsTableTableManager(
    _$AppDatabase db,
    $MonthlyBudgetsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonthlyBudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonthlyBudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonthlyBudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> month = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MonthlyBudgetsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                month: month,
                amount: amount,
                currency: currency,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String month,
                required int amount,
                required String currency,
                Value<int> rowid = const Value.absent(),
              }) => MonthlyBudgetsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                month: month,
                amount: amount,
                currency: currency,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MonthlyBudgetsTable, MonthlyBudget>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MonthlyBudgetsTable,
                    MonthlyBudget
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MonthlyBudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonthlyBudgetsTable,
      MonthlyBudget,
      $$MonthlyBudgetsTableFilterComposer,
      $$MonthlyBudgetsTableOrderingComposer,
      $$MonthlyBudgetsTableAnnotationComposer,
      $$MonthlyBudgetsTableCreateCompanionBuilder,
      $$MonthlyBudgetsTableUpdateCompanionBuilder,
      (
        MonthlyBudget,
        BaseReferences<_$AppDatabase, $MonthlyBudgetsTable, MonthlyBudget>,
      ),
      MonthlyBudget,
      PrefetchHooks Function()
    >;
typedef $$LimitsTableCreateCompanionBuilder = LimitsCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  required LimitKind kind,
  required String targetId,
  required int amount,
  required String currency,
  Value<int> rowid,
});
typedef $$LimitsTableUpdateCompanionBuilder = LimitsCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<LimitKind> kind,
  Value<String> targetId,
  Value<int> amount,
  Value<String> currency,
  Value<int> rowid,
});

class $$LimitsTableFilterComposer
    extends Composer<_$AppDatabase, $LimitsTable> {
  $$LimitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LimitKind, LimitKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LimitsTableOrderingComposer
    extends Composer<_$AppDatabase, $LimitsTable> {
  $$LimitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LimitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LimitsTable> {
  $$LimitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LimitKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);
}

class $$LimitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LimitsTable,
          Limit,
          $$LimitsTableFilterComposer,
          $$LimitsTableOrderingComposer,
          $$LimitsTableAnnotationComposer,
          $$LimitsTableCreateCompanionBuilder,
          $$LimitsTableUpdateCompanionBuilder,
          (Limit, BaseReferences<_$AppDatabase, $LimitsTable, Limit>),
          Limit,
          PrefetchHooks Function()
        > {
  $$LimitsTableTableManager(_$AppDatabase db, $LimitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LimitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LimitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LimitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<LimitKind> kind = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LimitsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                kind: kind,
                targetId: targetId,
                amount: amount,
                currency: currency,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required LimitKind kind,
                required String targetId,
                required int amount,
                required String currency,
                Value<int> rowid = const Value.absent(),
              }) => LimitsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                kind: kind,
                targetId: targetId,
                amount: amount,
                currency: currency,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LimitsTable, Limit>(table),
                  BaseReferences<_$AppDatabase, $LimitsTable, Limit>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LimitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LimitsTable,
      Limit,
      $$LimitsTableFilterComposer,
      $$LimitsTableOrderingComposer,
      $$LimitsTableAnnotationComposer,
      $$LimitsTableCreateCompanionBuilder,
      $$LimitsTableUpdateCompanionBuilder,
      (Limit, BaseReferences<_$AppDatabase, $LimitsTable, Limit>),
      Limit,
      PrefetchHooks Function()
    >;
typedef $$TripsTableCreateCompanionBuilder = TripsCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  required String name,
  required String startDate,
  Value<String?> endDate,
  Value<int?> amount,
  Value<int?> dailyAmount,
  required String currency,
  required String currencies,
  Value<String?> endedOn,
  Value<int> rowid,
});
typedef $$TripsTableUpdateCompanionBuilder = TripsCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<String> name,
  Value<String> startDate,
  Value<String?> endDate,
  Value<int?> amount,
  Value<int?> dailyAmount,
  Value<String> currency,
  Value<String> currencies,
  Value<String?> endedOn,
  Value<int> rowid,
});

class $$TripsTableFilterComposer extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyAmount => $composableBuilder(
    column: $table.dailyAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencies => $composableBuilder(
    column: $table.currencies,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endedOn => $composableBuilder(
    column: $table.endedOn,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TripsTableOrderingComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyAmount => $composableBuilder(
    column: $table.dailyAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencies => $composableBuilder(
    column: $table.currencies,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endedOn => $composableBuilder(
    column: $table.endedOn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TripsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<String> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get dailyAmount => $composableBuilder(
    column: $table.dailyAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get currencies => $composableBuilder(
    column: $table.currencies,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endedOn =>
      $composableBuilder(column: $table.endedOn, builder: (column) => column);
}

class $$TripsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TripsTable,
          TripRow,
          $$TripsTableFilterComposer,
          $$TripsTableOrderingComposer,
          $$TripsTableAnnotationComposer,
          $$TripsTableCreateCompanionBuilder,
          $$TripsTableUpdateCompanionBuilder,
          (TripRow, BaseReferences<_$AppDatabase, $TripsTable, TripRow>),
          TripRow,
          PrefetchHooks Function()
        > {
  $$TripsTableTableManager(_$AppDatabase db, $TripsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TripsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TripsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TripsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> startDate = const Value.absent(),
                Value<String?> endDate = const Value.absent(),
                Value<int?> amount = const Value.absent(),
                Value<int?> dailyAmount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String> currencies = const Value.absent(),
                Value<String?> endedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TripsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                name: name,
                startDate: startDate,
                endDate: endDate,
                amount: amount,
                dailyAmount: dailyAmount,
                currency: currency,
                currencies: currencies,
                endedOn: endedOn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String name,
                required String startDate,
                Value<String?> endDate = const Value.absent(),
                Value<int?> amount = const Value.absent(),
                Value<int?> dailyAmount = const Value.absent(),
                required String currency,
                required String currencies,
                Value<String?> endedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TripsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                name: name,
                startDate: startDate,
                endDate: endDate,
                amount: amount,
                dailyAmount: dailyAmount,
                currency: currency,
                currencies: currencies,
                endedOn: endedOn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TripsTable, TripRow>(table),
                  BaseReferences<_$AppDatabase, $TripsTable, TripRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TripsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TripsTable,
      TripRow,
      $$TripsTableFilterComposer,
      $$TripsTableOrderingComposer,
      $$TripsTableAnnotationComposer,
      $$TripsTableCreateCompanionBuilder,
      $$TripsTableUpdateCompanionBuilder,
      (TripRow, BaseReferences<_$AppDatabase, $TripsTable, TripRow>),
      TripRow,
      PrefetchHooks Function()
    >;
typedef $$GoalsTableCreateCompanionBuilder = GoalsCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  required String accountId,
  Value<String?> parentId,
  required int target,
  Value<int?> affordable,
  required String currency,
  Value<String?> targetDate,
  Value<GoalEvery?> every,
  Value<String?> startedOn,
  Value<String?> closedOn,
  Value<bool> reached,
  Value<String?> usedByEntryId,
  Value<bool> forTrip,
  Value<String?> tripId,
  Value<String?> askedTripId,
  Value<bool> notes,
  Value<int> rowid,
});
typedef $$GoalsTableUpdateCompanionBuilder = GoalsCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<String> accountId,
  Value<String?> parentId,
  Value<int> target,
  Value<int?> affordable,
  Value<String> currency,
  Value<String?> targetDate,
  Value<GoalEvery?> every,
  Value<String?> startedOn,
  Value<String?> closedOn,
  Value<bool> reached,
  Value<String?> usedByEntryId,
  Value<bool> forTrip,
  Value<String?> tripId,
  Value<String?> askedTripId,
  Value<bool> notes,
  Value<int> rowid,
});

final class $$GoalsTableReferences
    extends BaseReferences<_$AppDatabase, $GoalsTable, GoalRow> {
  $$GoalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('goals__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AccountsTable _parentIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('goals__parent_id__accounts__id');

  $$AccountsTableProcessedTableManager? get parentId {
    final $_column = $_itemColumn<String>('parent_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GoalsTableFilterComposer extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get affordable => $composableBuilder(
    column: $table.affordable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GoalEvery?, GoalEvery, String> get every =>
      $composableBuilder(
        column: $table.every,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get startedOn => $composableBuilder(
    column: $table.startedOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get closedOn => $composableBuilder(
    column: $table.closedOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reached => $composableBuilder(
    column: $table.reached,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get usedByEntryId => $composableBuilder(
    column: $table.usedByEntryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get forTrip => $composableBuilder(
    column: $table.forTrip,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get askedTripId => $composableBuilder(
    column: $table.askedTripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableFilterComposer get parentId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalsTableOrderingComposer
    extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get affordable => $composableBuilder(
    column: $table.affordable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get every => $composableBuilder(
    column: $table.every,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startedOn => $composableBuilder(
    column: $table.startedOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get closedOn => $composableBuilder(
    column: $table.closedOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reached => $composableBuilder(
    column: $table.reached,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get usedByEntryId => $composableBuilder(
    column: $table.usedByEntryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get forTrip => $composableBuilder(
    column: $table.forTrip,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get askedTripId => $composableBuilder(
    column: $table.askedTripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableOrderingComposer get parentId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<int> get affordable => $composableBuilder(
    column: $table.affordable,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<GoalEvery?, String> get every =>
      $composableBuilder(column: $table.every, builder: (column) => column);

  GeneratedColumn<String> get startedOn =>
      $composableBuilder(column: $table.startedOn, builder: (column) => column);

  GeneratedColumn<String> get closedOn =>
      $composableBuilder(column: $table.closedOn, builder: (column) => column);

  GeneratedColumn<bool> get reached =>
      $composableBuilder(column: $table.reached, builder: (column) => column);

  GeneratedColumn<String> get usedByEntryId => $composableBuilder(
    column: $table.usedByEntryId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get forTrip =>
      $composableBuilder(column: $table.forTrip, builder: (column) => column);

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<String> get askedTripId => $composableBuilder(
    column: $table.askedTripId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableAnnotationComposer get parentId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GoalsTable,
          GoalRow,
          $$GoalsTableFilterComposer,
          $$GoalsTableOrderingComposer,
          $$GoalsTableAnnotationComposer,
          $$GoalsTableCreateCompanionBuilder,
          $$GoalsTableUpdateCompanionBuilder,
          (GoalRow, $$GoalsTableReferences),
          GoalRow,
          PrefetchHooks Function({bool accountId, bool parentId})
        > {
  $$GoalsTableTableManager(_$AppDatabase db, $GoalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GoalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GoalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GoalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<int> target = const Value.absent(),
                Value<int?> affordable = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String?> targetDate = const Value.absent(),
                Value<GoalEvery?> every = const Value.absent(),
                Value<String?> startedOn = const Value.absent(),
                Value<String?> closedOn = const Value.absent(),
                Value<bool> reached = const Value.absent(),
                Value<String?> usedByEntryId = const Value.absent(),
                Value<bool> forTrip = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<String?> askedTripId = const Value.absent(),
                Value<bool> notes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                accountId: accountId,
                parentId: parentId,
                target: target,
                affordable: affordable,
                currency: currency,
                targetDate: targetDate,
                every: every,
                startedOn: startedOn,
                closedOn: closedOn,
                reached: reached,
                usedByEntryId: usedByEntryId,
                forTrip: forTrip,
                tripId: tripId,
                askedTripId: askedTripId,
                notes: notes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String accountId,
                Value<String?> parentId = const Value.absent(),
                required int target,
                Value<int?> affordable = const Value.absent(),
                required String currency,
                Value<String?> targetDate = const Value.absent(),
                Value<GoalEvery?> every = const Value.absent(),
                Value<String?> startedOn = const Value.absent(),
                Value<String?> closedOn = const Value.absent(),
                Value<bool> reached = const Value.absent(),
                Value<String?> usedByEntryId = const Value.absent(),
                Value<bool> forTrip = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<String?> askedTripId = const Value.absent(),
                Value<bool> notes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                accountId: accountId,
                parentId: parentId,
                target: target,
                affordable: affordable,
                currency: currency,
                targetDate: targetDate,
                every: every,
                startedOn: startedOn,
                closedOn: closedOn,
                reached: reached,
                usedByEntryId: usedByEntryId,
                forTrip: forTrip,
                tripId: tripId,
                askedTripId: askedTripId,
                notes: notes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GoalsTable, GoalRow>(table),
                  $$GoalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false, parentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$GoalsTableReferences._accountIdTable(
                          db,
                        ),
                        referencedColumn: $$GoalsTableReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (parentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.parentId,
                        referencedTable: $$GoalsTableReferences._parentIdTable(
                          db,
                        ),
                        referencedColumn: $$GoalsTableReferences
                            ._parentIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GoalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GoalsTable,
      GoalRow,
      $$GoalsTableFilterComposer,
      $$GoalsTableOrderingComposer,
      $$GoalsTableAnnotationComposer,
      $$GoalsTableCreateCompanionBuilder,
      $$GoalsTableUpdateCompanionBuilder,
      (GoalRow, $$GoalsTableReferences),
      GoalRow,
      PrefetchHooks Function({bool accountId, bool parentId})
    >;
typedef $$DebitCardsTableCreateCompanionBuilder = DebitCardsCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  required String bankAccountId,
  required String name,
  required String last4,
  Value<int> rowid,
});
typedef $$DebitCardsTableUpdateCompanionBuilder = DebitCardsCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<String> bankAccountId,
  Value<String> name,
  Value<String> last4,
  Value<int> rowid,
});

final class $$DebitCardsTableReferences
    extends BaseReferences<_$AppDatabase, $DebitCardsTable, DebitCard> {
  $$DebitCardsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _bankAccountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('debit_cards__bank_account_id__accounts__id');

  $$AccountsTableProcessedTableManager get bankAccountId {
    final $_column = $_itemColumn<String>('bank_account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bankAccountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DebitCardsTableFilterComposer
    extends Composer<_$AppDatabase, $DebitCardsTable> {
  $$DebitCardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get bankAccountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bankAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebitCardsTableOrderingComposer
    extends Composer<_$AppDatabase, $DebitCardsTable> {
  $$DebitCardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get bankAccountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bankAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebitCardsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DebitCardsTable> {
  $$DebitCardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => column);

  $$AccountsTableAnnotationComposer get bankAccountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bankAccountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DebitCardsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DebitCardsTable,
          DebitCard,
          $$DebitCardsTableFilterComposer,
          $$DebitCardsTableOrderingComposer,
          $$DebitCardsTableAnnotationComposer,
          $$DebitCardsTableCreateCompanionBuilder,
          $$DebitCardsTableUpdateCompanionBuilder,
          (DebitCard, $$DebitCardsTableReferences),
          DebitCard,
          PrefetchHooks Function({bool bankAccountId})
        > {
  $$DebitCardsTableTableManager(_$AppDatabase db, $DebitCardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DebitCardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DebitCardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DebitCardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> bankAccountId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> last4 = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DebitCardsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                bankAccountId: bankAccountId,
                name: name,
                last4: last4,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String bankAccountId,
                required String name,
                required String last4,
                Value<int> rowid = const Value.absent(),
              }) => DebitCardsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                bankAccountId: bankAccountId,
                name: name,
                last4: last4,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DebitCardsTable, DebitCard>(table),
                  $$DebitCardsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bankAccountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bankAccountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bankAccountId,
                        referencedTable: $$DebitCardsTableReferences
                            ._bankAccountIdTable(db),
                        referencedColumn: $$DebitCardsTableReferences
                            ._bankAccountIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DebitCardsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DebitCardsTable,
      DebitCard,
      $$DebitCardsTableFilterComposer,
      $$DebitCardsTableOrderingComposer,
      $$DebitCardsTableAnnotationComposer,
      $$DebitCardsTableCreateCompanionBuilder,
      $$DebitCardsTableUpdateCompanionBuilder,
      (DebitCard, $$DebitCardsTableReferences),
      DebitCard,
      PrefetchHooks Function({bool bankAccountId})
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  Value<String?> builtIn,
  Value<String?> name,
  Value<int?> colour,
  Value<String?> icon,
  Value<int> sortOrder,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<String?> builtIn,
  Value<String?> name,
  Value<int?> colour,
  Value<String?> icon,
  Value<int> sortOrder,
  Value<int> rowid,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CategoryRulesTable, List<CategoryRule>>
  _categoryRulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.categoryRules,
    aliasName: 'categories__id__category_rules__category_id',
  );

  $$CategoryRulesTableProcessedTableManager get categoryRulesRefs {
    final manager = $$CategoryRulesTableTableManager(
      $_db,
      $_db.categoryRules,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_categoryRulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$EntriesTable, List<Entry>> _entriesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.entries,
    aliasName: 'categories__id__entries__category_id',
  );

  $$EntriesTableProcessedTableManager get entriesRefs {
    final manager = $$EntriesTableTableManager(
      $_db,
      $_db.entries,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_entriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RecurringRulesTable, List<RuleRow>>
  _recurringRulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.recurringRules,
    aliasName: 'categories__id__recurring_rules__category_id',
  );

  $$RecurringRulesTableProcessedTableManager get recurringRulesRefs {
    final manager = $$RecurringRulesTableTableManager(
      $_db,
      $_db.recurringRules,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_recurringRulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get builtIn => $composableBuilder(
    column: $table.builtIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colour => $composableBuilder(
    column: $table.colour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> categoryRulesRefs(
    Expression<bool> Function($$CategoryRulesTableFilterComposer f) f,
  ) {
    final $$CategoryRulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categoryRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoryRulesTableFilterComposer(
            $db: $db,
            $table: $db.categoryRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> entriesRefs(
    Expression<bool> Function($$EntriesTableFilterComposer f) f,
  ) {
    final $$EntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableFilterComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> recurringRulesRefs(
    Expression<bool> Function($$RecurringRulesTableFilterComposer f) f,
  ) {
    final $$RecurringRulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recurringRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringRulesTableFilterComposer(
            $db: $db,
            $table: $db.recurringRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get builtIn => $composableBuilder(
    column: $table.builtIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colour => $composableBuilder(
    column: $table.colour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get builtIn =>
      $composableBuilder(column: $table.builtIn, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get colour =>
      $composableBuilder(column: $table.colour, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  Expression<T> categoryRulesRefs<T extends Object>(
    Expression<T> Function($$CategoryRulesTableAnnotationComposer a) f,
  ) {
    final $$CategoryRulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categoryRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoryRulesTableAnnotationComposer(
            $db: $db,
            $table: $db.categoryRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> entriesRefs<T extends Object>(
    Expression<T> Function($$EntriesTableAnnotationComposer a) f,
  ) {
    final $$EntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> recurringRulesRefs<T extends Object>(
    Expression<T> Function($$RecurringRulesTableAnnotationComposer a) f,
  ) {
    final $$RecurringRulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recurringRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringRulesTableAnnotationComposer(
            $db: $db,
            $table: $db.recurringRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, $$CategoriesTableReferences),
          Category,
          PrefetchHooks Function({
            bool categoryRulesRefs,
            bool entriesRefs,
            bool recurringRulesRefs,
          })
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String?> builtIn = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<int?> colour = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                builtIn: builtIn,
                name: name,
                colour: colour,
                icon: icon,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                Value<String?> builtIn = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<int?> colour = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                builtIn: builtIn,
                name: name,
                colour: colour,
                icon: icon,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, Category>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categoryRulesRefs = false,
                entriesRefs = false,
                recurringRulesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (categoryRulesRefs) db.categoryRules,
                    if (entriesRefs) db.entries,
                    if (recurringRulesRefs) db.recurringRules,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (categoryRulesRefs)
                        await $_getPrefetchedDataByColumns<
                          Category,
                          $CategoriesTable,
                          CategoryRule,
                          $CategoryRulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._categoryRulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).categoryRulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (entriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Category,
                          $CategoriesTable,
                          Entry,
                          $EntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._entriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).entriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (recurringRulesRefs)
                        await $_getPrefetchedDataByColumns<
                          Category,
                          $CategoriesTable,
                          RuleRow,
                          $RecurringRulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._recurringRulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).recurringRulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, $$CategoriesTableReferences),
      Category,
      PrefetchHooks Function({
        bool categoryRulesRefs,
        bool entriesRefs,
        bool recurringRulesRefs,
      })
    >;
typedef $$CategoryRulesTableCreateCompanionBuilder =
    CategoryRulesCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required String keyword,
      required String categoryId,
      Value<int> rowid,
    });
typedef $$CategoryRulesTableUpdateCompanionBuilder =
    CategoryRulesCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<String> keyword,
      Value<String> categoryId,
      Value<int> rowid,
    });

final class $$CategoryRulesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoryRulesTable, CategoryRule> {
  $$CategoryRulesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('category_rules__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CategoryRulesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoryRulesTable> {
  $$CategoryRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoryRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoryRulesTable> {
  $$CategoryRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoryRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoryRulesTable> {
  $$CategoryRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get keyword =>
      $composableBuilder(column: $table.keyword, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoryRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoryRulesTable,
          CategoryRule,
          $$CategoryRulesTableFilterComposer,
          $$CategoryRulesTableOrderingComposer,
          $$CategoryRulesTableAnnotationComposer,
          $$CategoryRulesTableCreateCompanionBuilder,
          $$CategoryRulesTableUpdateCompanionBuilder,
          (CategoryRule, $$CategoryRulesTableReferences),
          CategoryRule,
          PrefetchHooks Function({bool categoryId})
        > {
  $$CategoryRulesTableTableManager(_$AppDatabase db, $CategoryRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoryRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoryRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoryRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> keyword = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoryRulesCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                keyword: keyword,
                categoryId: categoryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String keyword,
                required String categoryId,
                Value<int> rowid = const Value.absent(),
              }) => CategoryRulesCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                keyword: keyword,
                categoryId: categoryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoryRulesTable, CategoryRule>(table),
                  $$CategoryRulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.categoryId,
                        referencedTable: $$CategoryRulesTableReferences
                            ._categoryIdTable(db),
                        referencedColumn: $$CategoryRulesTableReferences
                            ._categoryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CategoryRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoryRulesTable,
      CategoryRule,
      $$CategoryRulesTableFilterComposer,
      $$CategoryRulesTableOrderingComposer,
      $$CategoryRulesTableAnnotationComposer,
      $$CategoryRulesTableCreateCompanionBuilder,
      $$CategoryRulesTableUpdateCompanionBuilder,
      (CategoryRule, $$CategoryRulesTableReferences),
      CategoryRule,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$TagsTableCreateCompanionBuilder = TagsCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  required String name,
  Value<int?> colour,
  Value<int> sortOrder,
  Value<int> rowid,
});
typedef $$TagsTableUpdateCompanionBuilder = TagsCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<String> name,
  Value<int?> colour,
  Value<int> sortOrder,
  Value<int> rowid,
});

final class $$TagsTableReferences
    extends BaseReferences<_$AppDatabase, $TagsTable, Tag> {
  $$TagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$EntryTagsTable, List<EntryTag>>
  _entryTagsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.entryTags,
    aliasName: 'tags__id__entry_tags__tag_id',
  );

  $$EntryTagsTableProcessedTableManager get entryTagsRefs {
    final manager = $$EntryTagsTableTableManager(
      $_db,
      $_db.entryTags,
    ).filter((f) => f.tagId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_entryTagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TagsTableFilterComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get colour => $composableBuilder(
    column: $table.colour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> entryTagsRefs(
    Expression<bool> Function($$EntryTagsTableFilterComposer f) f,
  ) {
    final $$EntryTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.entryTags,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntryTagsTableFilterComposer(
            $db: $db,
            $table: $db.entryTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TagsTableOrderingComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get colour => $composableBuilder(
    column: $table.colour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get colour =>
      $composableBuilder(column: $table.colour, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  Expression<T> entryTagsRefs<T extends Object>(
    Expression<T> Function($$EntryTagsTableAnnotationComposer a) f,
  ) {
    final $$EntryTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.entryTags,
      getReferencedColumn: (t) => t.tagId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntryTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.entryTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagsTable,
          Tag,
          $$TagsTableFilterComposer,
          $$TagsTableOrderingComposer,
          $$TagsTableAnnotationComposer,
          $$TagsTableCreateCompanionBuilder,
          $$TagsTableUpdateCompanionBuilder,
          (Tag, $$TagsTableReferences),
          Tag,
          PrefetchHooks Function({bool entryTagsRefs})
        > {
  $$TagsTableTableManager(_$AppDatabase db, $TagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int?> colour = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                name: name,
                colour: colour,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String name,
                Value<int?> colour = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                name: name,
                colour: colour,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TagsTable, Tag>(table),
                  $$TagsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryTagsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (entryTagsRefs) db.entryTags],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (entryTagsRefs)
                    await $_getPrefetchedDataByColumns<
                      Tag,
                      $TagsTable,
                      EntryTag,
                      $EntryTagsTable
                    >(
                      currentTable: table,
                      referencedTable: $$TagsTableReferences
                          ._entryTagsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TagsTableReferences(db, table, p0).entryTagsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'tag_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagsTable,
      Tag,
      $$TagsTableFilterComposer,
      $$TagsTableOrderingComposer,
      $$TagsTableAnnotationComposer,
      $$TagsTableCreateCompanionBuilder,
      $$TagsTableUpdateCompanionBuilder,
      (Tag, $$TagsTableReferences),
      Tag,
      PrefetchHooks Function({bool entryTagsRefs})
    >;
typedef $$EntriesTableCreateCompanionBuilder = EntriesCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  required EntryType type,
  Value<String> title,
  Value<String?> description,
  Value<EntryStatus> status,
  Value<String?> categoryId,
  Value<String?> refundOfEntryId,
  required String paidDate,
  Value<String?> coverageStart,
  Value<String?> coverageEnd,
  Value<CoverageUnit?> coverageUnit,
  Value<String?> dayRate,
  Value<String?> dayRateTo,
  Value<RateKind?> dayRateKind,
  Value<int?> originalAmount,
  Value<String?> originalCurrency,
  Value<String?> originalRate,
  Value<RateKind?> originalRateKind,
  Value<String?> localTime,
  Value<String?> timeZone,
  Value<String?> tripId,
  Value<bool> oneOff,
  Value<String?> recurringRuleId,
  Value<bool> estimated,
  Value<String?> debitCardId,
  Value<String?> installmentPlanId,
  Value<int?> installmentIndex,
  Value<String?> personId,
  Value<String?> billId,
  Value<int> rowid,
});
typedef $$EntriesTableUpdateCompanionBuilder = EntriesCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<EntryType> type,
  Value<String> title,
  Value<String?> description,
  Value<EntryStatus> status,
  Value<String?> categoryId,
  Value<String?> refundOfEntryId,
  Value<String> paidDate,
  Value<String?> coverageStart,
  Value<String?> coverageEnd,
  Value<CoverageUnit?> coverageUnit,
  Value<String?> dayRate,
  Value<String?> dayRateTo,
  Value<RateKind?> dayRateKind,
  Value<int?> originalAmount,
  Value<String?> originalCurrency,
  Value<String?> originalRate,
  Value<RateKind?> originalRateKind,
  Value<String?> localTime,
  Value<String?> timeZone,
  Value<String?> tripId,
  Value<bool> oneOff,
  Value<String?> recurringRuleId,
  Value<bool> estimated,
  Value<String?> debitCardId,
  Value<String?> installmentPlanId,
  Value<int?> installmentIndex,
  Value<String?> personId,
  Value<String?> billId,
  Value<int> rowid,
});

final class $$EntriesTableReferences
    extends BaseReferences<_$AppDatabase, $EntriesTable, Entry> {
  $$EntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('entries__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<String>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $EntriesTable _refundOfEntryIdTable(_$AppDatabase db) =>
      db.entries.createAlias('entries__refund_of_entry_id__entries__id');

  $$EntriesTableProcessedTableManager? get refundOfEntryId {
    final $_column = $_itemColumn<String>('refund_of_entry_id');
    if ($_column == null) return null;
    final manager = $$EntriesTableTableManager(
      $_db,
      $_db.entries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_refundOfEntryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$EntryTagsTable, List<EntryTag>>
  _entryTagsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.entryTags,
    aliasName: 'entries__id__entry_tags__entry_id',
  );

  $$EntryTagsTableProcessedTableManager get entryTagsRefs {
    final manager = $$EntryTagsTableTableManager(
      $_db,
      $_db.entryTags,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_entryTagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LegsTable, List<Leg>> _legsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.legs,
    aliasName: 'entries__id__legs__entry_id',
  );

  $$LegsTableProcessedTableManager get legsRefs {
    final manager = $$LegsTableTableManager(
      $_db,
      $_db.legs,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_legsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$EntriesTableFilterComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntryType, EntryType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntryStatus, EntryStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get paidDate => $composableBuilder(
    column: $table.paidDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverageStart => $composableBuilder(
    column: $table.coverageStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverageEnd => $composableBuilder(
    column: $table.coverageEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CoverageUnit?, CoverageUnit, String>
  get coverageUnit => $composableBuilder(
    column: $table.coverageUnit,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get dayRate => $composableBuilder(
    column: $table.dayRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dayRateTo => $composableBuilder(
    column: $table.dayRateTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RateKind?, RateKind, String> get dayRateKind =>
      $composableBuilder(
        column: $table.dayRateKind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get originalAmount => $composableBuilder(
    column: $table.originalAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalCurrency => $composableBuilder(
    column: $table.originalCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalRate => $composableBuilder(
    column: $table.originalRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RateKind?, RateKind, String>
  get originalRateKind => $composableBuilder(
    column: $table.originalRateKind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get localTime => $composableBuilder(
    column: $table.localTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get oneOff => $composableBuilder(
    column: $table.oneOff,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurringRuleId => $composableBuilder(
    column: $table.recurringRuleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get estimated => $composableBuilder(
    column: $table.estimated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get debitCardId => $composableBuilder(
    column: $table.debitCardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get installmentPlanId => $composableBuilder(
    column: $table.installmentPlanId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$EntriesTableFilterComposer get refundOfEntryId {
    final $$EntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.refundOfEntryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableFilterComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> entryTagsRefs(
    Expression<bool> Function($$EntryTagsTableFilterComposer f) f,
  ) {
    final $$EntryTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.entryTags,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntryTagsTableFilterComposer(
            $db: $db,
            $table: $db.entryTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> legsRefs(
    Expression<bool> Function($$LegsTableFilterComposer f) f,
  ) {
    final $$LegsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.legs,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LegsTableFilterComposer(
            $db: $db,
            $table: $db.legs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$EntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paidDate => $composableBuilder(
    column: $table.paidDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverageStart => $composableBuilder(
    column: $table.coverageStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverageEnd => $composableBuilder(
    column: $table.coverageEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverageUnit => $composableBuilder(
    column: $table.coverageUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayRate => $composableBuilder(
    column: $table.dayRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayRateTo => $composableBuilder(
    column: $table.dayRateTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dayRateKind => $composableBuilder(
    column: $table.dayRateKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originalAmount => $composableBuilder(
    column: $table.originalAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalCurrency => $composableBuilder(
    column: $table.originalCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalRate => $composableBuilder(
    column: $table.originalRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalRateKind => $composableBuilder(
    column: $table.originalRateKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localTime => $composableBuilder(
    column: $table.localTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get oneOff => $composableBuilder(
    column: $table.oneOff,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurringRuleId => $composableBuilder(
    column: $table.recurringRuleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get estimated => $composableBuilder(
    column: $table.estimated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get debitCardId => $composableBuilder(
    column: $table.debitCardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get installmentPlanId => $composableBuilder(
    column: $table.installmentPlanId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$EntriesTableOrderingComposer get refundOfEntryId {
    final $$EntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.refundOfEntryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableOrderingComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntryType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<EntryStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get paidDate =>
      $composableBuilder(column: $table.paidDate, builder: (column) => column);

  GeneratedColumn<String> get coverageStart => $composableBuilder(
    column: $table.coverageStart,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverageEnd => $composableBuilder(
    column: $table.coverageEnd,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CoverageUnit?, String> get coverageUnit =>
      $composableBuilder(
        column: $table.coverageUnit,
        builder: (column) => column,
      );

  GeneratedColumn<String> get dayRate =>
      $composableBuilder(column: $table.dayRate, builder: (column) => column);

  GeneratedColumn<String> get dayRateTo =>
      $composableBuilder(column: $table.dayRateTo, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RateKind?, String> get dayRateKind =>
      $composableBuilder(
        column: $table.dayRateKind,
        builder: (column) => column,
      );

  GeneratedColumn<int> get originalAmount => $composableBuilder(
    column: $table.originalAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get originalCurrency => $composableBuilder(
    column: $table.originalCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get originalRate => $composableBuilder(
    column: $table.originalRate,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<RateKind?, String> get originalRateKind =>
      $composableBuilder(
        column: $table.originalRateKind,
        builder: (column) => column,
      );

  GeneratedColumn<String> get localTime =>
      $composableBuilder(column: $table.localTime, builder: (column) => column);

  GeneratedColumn<String> get timeZone =>
      $composableBuilder(column: $table.timeZone, builder: (column) => column);

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<bool> get oneOff =>
      $composableBuilder(column: $table.oneOff, builder: (column) => column);

  GeneratedColumn<String> get recurringRuleId => $composableBuilder(
    column: $table.recurringRuleId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get estimated =>
      $composableBuilder(column: $table.estimated, builder: (column) => column);

  GeneratedColumn<String> get debitCardId => $composableBuilder(
    column: $table.debitCardId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get installmentPlanId => $composableBuilder(
    column: $table.installmentPlanId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$EntriesTableAnnotationComposer get refundOfEntryId {
    final $$EntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.refundOfEntryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> entryTagsRefs<T extends Object>(
    Expression<T> Function($$EntryTagsTableAnnotationComposer a) f,
  ) {
    final $$EntryTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.entryTags,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntryTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.entryTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> legsRefs<T extends Object>(
    Expression<T> Function($$LegsTableAnnotationComposer a) f,
  ) {
    final $$LegsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.legs,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LegsTableAnnotationComposer(
            $db: $db,
            $table: $db.legs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$EntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntriesTable,
          Entry,
          $$EntriesTableFilterComposer,
          $$EntriesTableOrderingComposer,
          $$EntriesTableAnnotationComposer,
          $$EntriesTableCreateCompanionBuilder,
          $$EntriesTableUpdateCompanionBuilder,
          (Entry, $$EntriesTableReferences),
          Entry,
          PrefetchHooks Function({
            bool categoryId,
            bool refundOfEntryId,
            bool entryTagsRefs,
            bool legsRefs,
          })
        > {
  $$EntriesTableTableManager(_$AppDatabase db, $EntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<EntryType> type = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<EntryStatus> status = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> refundOfEntryId = const Value.absent(),
                Value<String> paidDate = const Value.absent(),
                Value<String?> coverageStart = const Value.absent(),
                Value<String?> coverageEnd = const Value.absent(),
                Value<CoverageUnit?> coverageUnit = const Value.absent(),
                Value<String?> dayRate = const Value.absent(),
                Value<String?> dayRateTo = const Value.absent(),
                Value<RateKind?> dayRateKind = const Value.absent(),
                Value<int?> originalAmount = const Value.absent(),
                Value<String?> originalCurrency = const Value.absent(),
                Value<String?> originalRate = const Value.absent(),
                Value<RateKind?> originalRateKind = const Value.absent(),
                Value<String?> localTime = const Value.absent(),
                Value<String?> timeZone = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<bool> oneOff = const Value.absent(),
                Value<String?> recurringRuleId = const Value.absent(),
                Value<bool> estimated = const Value.absent(),
                Value<String?> debitCardId = const Value.absent(),
                Value<String?> installmentPlanId = const Value.absent(),
                Value<int?> installmentIndex = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntriesCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                type: type,
                title: title,
                description: description,
                status: status,
                categoryId: categoryId,
                refundOfEntryId: refundOfEntryId,
                paidDate: paidDate,
                coverageStart: coverageStart,
                coverageEnd: coverageEnd,
                coverageUnit: coverageUnit,
                dayRate: dayRate,
                dayRateTo: dayRateTo,
                dayRateKind: dayRateKind,
                originalAmount: originalAmount,
                originalCurrency: originalCurrency,
                originalRate: originalRate,
                originalRateKind: originalRateKind,
                localTime: localTime,
                timeZone: timeZone,
                tripId: tripId,
                oneOff: oneOff,
                recurringRuleId: recurringRuleId,
                estimated: estimated,
                debitCardId: debitCardId,
                installmentPlanId: installmentPlanId,
                installmentIndex: installmentIndex,
                personId: personId,
                billId: billId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required EntryType type,
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<EntryStatus> status = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> refundOfEntryId = const Value.absent(),
                required String paidDate,
                Value<String?> coverageStart = const Value.absent(),
                Value<String?> coverageEnd = const Value.absent(),
                Value<CoverageUnit?> coverageUnit = const Value.absent(),
                Value<String?> dayRate = const Value.absent(),
                Value<String?> dayRateTo = const Value.absent(),
                Value<RateKind?> dayRateKind = const Value.absent(),
                Value<int?> originalAmount = const Value.absent(),
                Value<String?> originalCurrency = const Value.absent(),
                Value<String?> originalRate = const Value.absent(),
                Value<RateKind?> originalRateKind = const Value.absent(),
                Value<String?> localTime = const Value.absent(),
                Value<String?> timeZone = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<bool> oneOff = const Value.absent(),
                Value<String?> recurringRuleId = const Value.absent(),
                Value<bool> estimated = const Value.absent(),
                Value<String?> debitCardId = const Value.absent(),
                Value<String?> installmentPlanId = const Value.absent(),
                Value<int?> installmentIndex = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntriesCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                type: type,
                title: title,
                description: description,
                status: status,
                categoryId: categoryId,
                refundOfEntryId: refundOfEntryId,
                paidDate: paidDate,
                coverageStart: coverageStart,
                coverageEnd: coverageEnd,
                coverageUnit: coverageUnit,
                dayRate: dayRate,
                dayRateTo: dayRateTo,
                dayRateKind: dayRateKind,
                originalAmount: originalAmount,
                originalCurrency: originalCurrency,
                originalRate: originalRate,
                originalRateKind: originalRateKind,
                localTime: localTime,
                timeZone: timeZone,
                tripId: tripId,
                oneOff: oneOff,
                recurringRuleId: recurringRuleId,
                estimated: estimated,
                debitCardId: debitCardId,
                installmentPlanId: installmentPlanId,
                installmentIndex: installmentIndex,
                personId: personId,
                billId: billId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EntriesTable, Entry>(table),
                  $$EntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                categoryId = false,
                refundOfEntryId = false,
                entryTagsRefs = false,
                legsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (entryTagsRefs) db.entryTags,
                    if (legsRefs) db.legs,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.categoryId,
                            referencedTable: $$EntriesTableReferences
                                ._categoryIdTable(db),
                            referencedColumn: $$EntriesTableReferences
                                ._categoryIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (refundOfEntryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.refundOfEntryId,
                            referencedTable: $$EntriesTableReferences
                                ._refundOfEntryIdTable(db),
                            referencedColumn: $$EntriesTableReferences
                                ._refundOfEntryIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (entryTagsRefs)
                        await $_getPrefetchedDataByColumns<
                          Entry,
                          $EntriesTable,
                          EntryTag,
                          $EntryTagsTable
                        >(
                          currentTable: table,
                          referencedTable: $$EntriesTableReferences
                              ._entryTagsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$EntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).entryTagsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'entry_id',
                          typedResults: items,
                        ),
                      if (legsRefs)
                        await $_getPrefetchedDataByColumns<
                          Entry,
                          $EntriesTable,
                          Leg,
                          $LegsTable
                        >(
                          currentTable: table,
                          referencedTable: $$EntriesTableReferences
                              ._legsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$EntriesTableReferences(db, table, p0).legsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'entry_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$EntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntriesTable,
      Entry,
      $$EntriesTableFilterComposer,
      $$EntriesTableOrderingComposer,
      $$EntriesTableAnnotationComposer,
      $$EntriesTableCreateCompanionBuilder,
      $$EntriesTableUpdateCompanionBuilder,
      (Entry, $$EntriesTableReferences),
      Entry,
      PrefetchHooks Function({
        bool categoryId,
        bool refundOfEntryId,
        bool entryTagsRefs,
        bool legsRefs,
      })
    >;
typedef $$EntryTagsTableCreateCompanionBuilder = EntryTagsCompanion Function({
  required String entryId,
  required String tagId,
  Value<int> rowid,
});
typedef $$EntryTagsTableUpdateCompanionBuilder = EntryTagsCompanion Function({
  Value<String> entryId,
  Value<String> tagId,
  Value<int> rowid,
});

final class $$EntryTagsTableReferences
    extends BaseReferences<_$AppDatabase, $EntryTagsTable, EntryTag> {
  $$EntryTagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $EntriesTable _entryIdTable(_$AppDatabase db) =>
      db.entries.createAlias('entry_tags__entry_id__entries__id');

  $$EntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<String>('entry_id')!;

    final manager = $$EntriesTableTableManager(
      $_db,
      $_db.entries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TagsTable _tagIdTable(_$AppDatabase db) =>
      db.tags.createAlias('entry_tags__tag_id__tags__id');

  $$TagsTableProcessedTableManager get tagId {
    final $_column = $_itemColumn<String>('tag_id')!;

    final manager = $$TagsTableTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_tagIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$EntryTagsTableFilterComposer
    extends Composer<_$AppDatabase, $EntryTagsTable> {
  $$EntryTagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$EntriesTableFilterComposer get entryId {
    final $$EntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableFilterComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableFilterComposer get tagId {
    final $$TagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EntryTagsTableOrderingComposer
    extends Composer<_$AppDatabase, $EntryTagsTable> {
  $$EntryTagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$EntriesTableOrderingComposer get entryId {
    final $$EntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableOrderingComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableOrderingComposer get tagId {
    final $$TagsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableOrderingComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EntryTagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntryTagsTable> {
  $$EntryTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$EntriesTableAnnotationComposer get entryId {
    final $$EntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TagsTableAnnotationComposer get tagId {
    final $$TagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.tagId,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EntryTagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntryTagsTable,
          EntryTag,
          $$EntryTagsTableFilterComposer,
          $$EntryTagsTableOrderingComposer,
          $$EntryTagsTableAnnotationComposer,
          $$EntryTagsTableCreateCompanionBuilder,
          $$EntryTagsTableUpdateCompanionBuilder,
          (EntryTag, $$EntryTagsTableReferences),
          EntryTag,
          PrefetchHooks Function({bool entryId, bool tagId})
        > {
  $$EntryTagsTableTableManager(_$AppDatabase db, $EntryTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntryTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntryTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntryTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<String> tagId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EntryTagsCompanion(
                entryId: entryId,
                tagId: tagId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                required String tagId,
                Value<int> rowid = const Value.absent(),
              }) => EntryTagsCompanion.insert(
                entryId: entryId,
                tagId: tagId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EntryTagsTable, EntryTag>(table),
                  $$EntryTagsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false, tagId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$EntryTagsTableReferences
                            ._entryIdTable(db),
                        referencedColumn: $$EntryTagsTableReferences
                            ._entryIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (tagId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.tagId,
                        referencedTable: $$EntryTagsTableReferences._tagIdTable(
                          db,
                        ),
                        referencedColumn: $$EntryTagsTableReferences
                            ._tagIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$EntryTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntryTagsTable,
      EntryTag,
      $$EntryTagsTableFilterComposer,
      $$EntryTagsTableOrderingComposer,
      $$EntryTagsTableAnnotationComposer,
      $$EntryTagsTableCreateCompanionBuilder,
      $$EntryTagsTableUpdateCompanionBuilder,
      (EntryTag, $$EntryTagsTableReferences),
      EntryTag,
      PrefetchHooks Function({bool entryId, bool tagId})
    >;
typedef $$RecurringRulesTableCreateCompanionBuilder =
    RecurringRulesCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required EntryType kind,
      required String name,
      required String accountId,
      required int amount,
      required String currency,
      Value<String?> categoryId,
      required RecurrenceUnit unit,
      Value<int> every,
      required String startDate,
      Value<bool> estimated,
      Value<int?> remindDaysBefore,
      Value<String?> editedOn,
      Value<int> rowid,
    });
typedef $$RecurringRulesTableUpdateCompanionBuilder =
    RecurringRulesCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<EntryType> kind,
      Value<String> name,
      Value<String> accountId,
      Value<int> amount,
      Value<String> currency,
      Value<String?> categoryId,
      Value<RecurrenceUnit> unit,
      Value<int> every,
      Value<String> startDate,
      Value<bool> estimated,
      Value<int?> remindDaysBefore,
      Value<String?> editedOn,
      Value<int> rowid,
    });

final class $$RecurringRulesTableReferences
    extends BaseReferences<_$AppDatabase, $RecurringRulesTable, RuleRow> {
  $$RecurringRulesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('recurring_rules__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('recurring_rules__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<String>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RecurringRulesTableFilterComposer
    extends Composer<_$AppDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntryType, EntryType, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RecurrenceUnit, RecurrenceUnit, String>
  get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get every => $composableBuilder(
    column: $table.every,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get estimated => $composableBuilder(
    column: $table.estimated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remindDaysBefore => $composableBuilder(
    column: $table.remindDaysBefore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get editedOn => $composableBuilder(
    column: $table.editedOn,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecurringRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get every => $composableBuilder(
    column: $table.every,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get estimated => $composableBuilder(
    column: $table.estimated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remindDaysBefore => $composableBuilder(
    column: $table.remindDaysBefore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get editedOn => $composableBuilder(
    column: $table.editedOn,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecurringRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntryType, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RecurrenceUnit, String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<int> get every =>
      $composableBuilder(column: $table.every, builder: (column) => column);

  GeneratedColumn<String> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<bool> get estimated =>
      $composableBuilder(column: $table.estimated, builder: (column) => column);

  GeneratedColumn<int> get remindDaysBefore => $composableBuilder(
    column: $table.remindDaysBefore,
    builder: (column) => column,
  );

  GeneratedColumn<String> get editedOn =>
      $composableBuilder(column: $table.editedOn, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecurringRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecurringRulesTable,
          RuleRow,
          $$RecurringRulesTableFilterComposer,
          $$RecurringRulesTableOrderingComposer,
          $$RecurringRulesTableAnnotationComposer,
          $$RecurringRulesTableCreateCompanionBuilder,
          $$RecurringRulesTableUpdateCompanionBuilder,
          (RuleRow, $$RecurringRulesTableReferences),
          RuleRow,
          PrefetchHooks Function({bool accountId, bool categoryId})
        > {
  $$RecurringRulesTableTableManager(
    _$AppDatabase db,
    $RecurringRulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecurringRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<EntryType> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<RecurrenceUnit> unit = const Value.absent(),
                Value<int> every = const Value.absent(),
                Value<String> startDate = const Value.absent(),
                Value<bool> estimated = const Value.absent(),
                Value<int?> remindDaysBefore = const Value.absent(),
                Value<String?> editedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecurringRulesCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                kind: kind,
                name: name,
                accountId: accountId,
                amount: amount,
                currency: currency,
                categoryId: categoryId,
                unit: unit,
                every: every,
                startDate: startDate,
                estimated: estimated,
                remindDaysBefore: remindDaysBefore,
                editedOn: editedOn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required EntryType kind,
                required String name,
                required String accountId,
                required int amount,
                required String currency,
                Value<String?> categoryId = const Value.absent(),
                required RecurrenceUnit unit,
                Value<int> every = const Value.absent(),
                required String startDate,
                Value<bool> estimated = const Value.absent(),
                Value<int?> remindDaysBefore = const Value.absent(),
                Value<String?> editedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecurringRulesCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                kind: kind,
                name: name,
                accountId: accountId,
                amount: amount,
                currency: currency,
                categoryId: categoryId,
                unit: unit,
                every: every,
                startDate: startDate,
                estimated: estimated,
                remindDaysBefore: remindDaysBefore,
                editedOn: editedOn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecurringRulesTable, RuleRow>(table),
                  $$RecurringRulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false, categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$RecurringRulesTableReferences
                            ._accountIdTable(db),
                        referencedColumn: $$RecurringRulesTableReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (categoryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.categoryId,
                        referencedTable: $$RecurringRulesTableReferences
                            ._categoryIdTable(db),
                        referencedColumn: $$RecurringRulesTableReferences
                            ._categoryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RecurringRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecurringRulesTable,
      RuleRow,
      $$RecurringRulesTableFilterComposer,
      $$RecurringRulesTableOrderingComposer,
      $$RecurringRulesTableAnnotationComposer,
      $$RecurringRulesTableCreateCompanionBuilder,
      $$RecurringRulesTableUpdateCompanionBuilder,
      (RuleRow, $$RecurringRulesTableReferences),
      RuleRow,
      PrefetchHooks Function({bool accountId, bool categoryId})
    >;
typedef $$InstallmentPlansTableCreateCompanionBuilder =
    InstallmentPlansCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required String name,
      required int principal,
      required String currency,
      required int rateBp,
      required FinancingMethod rateType,
      Value<RateBasis> rateBasis,
      required int months,
      required String firstDue,
      required String accountId,
      Value<int?> purchaseAmount,
      Value<String?> purchaseCurrency,
      Value<String?> purchaseDate,
      Value<String?> exchangeRate,
      Value<RateKind?> exchangeRateKind,
      Value<String?> exchangeRateEffectiveDate,
      Value<String?> exchangeRateRecordedDate,
      Value<SchedulePolicyKind> policyKind,
      Value<String?> requestDate,
      Value<int> graceDaysPrincipal,
      Value<int> graceDaysCommission,
      Value<int> rowid,
    });
typedef $$InstallmentPlansTableUpdateCompanionBuilder =
    InstallmentPlansCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<String> name,
      Value<int> principal,
      Value<String> currency,
      Value<int> rateBp,
      Value<FinancingMethod> rateType,
      Value<RateBasis> rateBasis,
      Value<int> months,
      Value<String> firstDue,
      Value<String> accountId,
      Value<int?> purchaseAmount,
      Value<String?> purchaseCurrency,
      Value<String?> purchaseDate,
      Value<String?> exchangeRate,
      Value<RateKind?> exchangeRateKind,
      Value<String?> exchangeRateEffectiveDate,
      Value<String?> exchangeRateRecordedDate,
      Value<SchedulePolicyKind> policyKind,
      Value<String?> requestDate,
      Value<int> graceDaysPrincipal,
      Value<int> graceDaysCommission,
      Value<int> rowid,
    });

final class $$InstallmentPlansTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $InstallmentPlansTable,
          InstallmentPlanRow
        > {
  $$InstallmentPlansTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('installment_plans__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $InstallmentPaymentsTable,
    List<InstallmentPaymentRow>
  >
  _installmentPaymentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.installmentPayments,
        aliasName: 'installment_plans__id__installment_payments__plan_id',
      );

  $$InstallmentPaymentsTableProcessedTableManager get installmentPaymentsRefs {
    final manager = $$InstallmentPaymentsTableTableManager(
      $_db,
      $_db.installmentPayments,
    ).filter((f) => f.planId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _installmentPaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$InstallmentFeesTable, List<InstallmentFeeRow>>
  _installmentFeesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.installmentFees,
    aliasName: 'installment_plans__id__installment_fees__plan_id',
  );

  $$InstallmentFeesTableProcessedTableManager get installmentFeesRefs {
    final manager = $$InstallmentFeesTableTableManager(
      $_db,
      $_db.installmentFees,
    ).filter((f) => f.planId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _installmentFeesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $InstallmentFeePaymentsTable,
    List<InstallmentFeePaymentRow>
  >
  _installmentFeePaymentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.installmentFeePayments,
        aliasName: 'installment_plans__id__installment_fee_payments__plan_id',
      );

  $$InstallmentFeePaymentsTableProcessedTableManager
  get installmentFeePaymentsRefs {
    final manager = $$InstallmentFeePaymentsTableTableManager(
      $_db,
      $_db.installmentFeePayments,
    ).filter((f) => f.planId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _installmentFeePaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$InstallmentPlansTableFilterComposer
    extends Composer<_$AppDatabase, $InstallmentPlansTable> {
  $$InstallmentPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get principal => $composableBuilder(
    column: $table.principal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rateBp => $composableBuilder(
    column: $table.rateBp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FinancingMethod, FinancingMethod, String>
  get rateType => $composableBuilder(
    column: $table.rateType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<RateBasis, RateBasis, String> get rateBasis =>
      $composableBuilder(
        column: $table.rateBasis,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get months => $composableBuilder(
    column: $table.months,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get firstDue => $composableBuilder(
    column: $table.firstDue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get purchaseAmount => $composableBuilder(
    column: $table.purchaseAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get purchaseCurrency => $composableBuilder(
    column: $table.purchaseCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exchangeRate => $composableBuilder(
    column: $table.exchangeRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RateKind?, RateKind, String>
  get exchangeRateKind => $composableBuilder(
    column: $table.exchangeRateKind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get exchangeRateEffectiveDate => $composableBuilder(
    column: $table.exchangeRateEffectiveDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exchangeRateRecordedDate => $composableBuilder(
    column: $table.exchangeRateRecordedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SchedulePolicyKind, SchedulePolicyKind, String>
  get policyKind => $composableBuilder(
    column: $table.policyKind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get requestDate => $composableBuilder(
    column: $table.requestDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get graceDaysPrincipal => $composableBuilder(
    column: $table.graceDaysPrincipal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get graceDaysCommission => $composableBuilder(
    column: $table.graceDaysCommission,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> installmentPaymentsRefs(
    Expression<bool> Function($$InstallmentPaymentsTableFilterComposer f) f,
  ) {
    final $$InstallmentPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.installmentPayments,
      getReferencedColumn: (t) => t.planId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.installmentPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> installmentFeesRefs(
    Expression<bool> Function($$InstallmentFeesTableFilterComposer f) f,
  ) {
    final $$InstallmentFeesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.installmentFees,
      getReferencedColumn: (t) => t.planId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentFeesTableFilterComposer(
            $db: $db,
            $table: $db.installmentFees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> installmentFeePaymentsRefs(
    Expression<bool> Function($$InstallmentFeePaymentsTableFilterComposer f) f,
  ) {
    final $$InstallmentFeePaymentsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.installmentFeePayments,
          getReferencedColumn: (t) => t.planId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InstallmentFeePaymentsTableFilterComposer(
                $db: $db,
                $table: $db.installmentFeePayments,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$InstallmentPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $InstallmentPlansTable> {
  $$InstallmentPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get principal => $composableBuilder(
    column: $table.principal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rateBp => $composableBuilder(
    column: $table.rateBp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rateType => $composableBuilder(
    column: $table.rateType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rateBasis => $composableBuilder(
    column: $table.rateBasis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get months => $composableBuilder(
    column: $table.months,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get firstDue => $composableBuilder(
    column: $table.firstDue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get purchaseAmount => $composableBuilder(
    column: $table.purchaseAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get purchaseCurrency => $composableBuilder(
    column: $table.purchaseCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exchangeRate => $composableBuilder(
    column: $table.exchangeRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exchangeRateKind => $composableBuilder(
    column: $table.exchangeRateKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exchangeRateEffectiveDate => $composableBuilder(
    column: $table.exchangeRateEffectiveDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exchangeRateRecordedDate => $composableBuilder(
    column: $table.exchangeRateRecordedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get policyKind => $composableBuilder(
    column: $table.policyKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestDate => $composableBuilder(
    column: $table.requestDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get graceDaysPrincipal => $composableBuilder(
    column: $table.graceDaysPrincipal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get graceDaysCommission => $composableBuilder(
    column: $table.graceDaysCommission,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstallmentPlansTable> {
  $$InstallmentPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get principal =>
      $composableBuilder(column: $table.principal, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<int> get rateBp =>
      $composableBuilder(column: $table.rateBp, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FinancingMethod, String> get rateType =>
      $composableBuilder(column: $table.rateType, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RateBasis, String> get rateBasis =>
      $composableBuilder(column: $table.rateBasis, builder: (column) => column);

  GeneratedColumn<int> get months =>
      $composableBuilder(column: $table.months, builder: (column) => column);

  GeneratedColumn<String> get firstDue =>
      $composableBuilder(column: $table.firstDue, builder: (column) => column);

  GeneratedColumn<int> get purchaseAmount => $composableBuilder(
    column: $table.purchaseAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get purchaseCurrency => $composableBuilder(
    column: $table.purchaseCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get purchaseDate => $composableBuilder(
    column: $table.purchaseDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exchangeRate => $composableBuilder(
    column: $table.exchangeRate,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<RateKind?, String> get exchangeRateKind =>
      $composableBuilder(
        column: $table.exchangeRateKind,
        builder: (column) => column,
      );

  GeneratedColumn<String> get exchangeRateEffectiveDate => $composableBuilder(
    column: $table.exchangeRateEffectiveDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exchangeRateRecordedDate => $composableBuilder(
    column: $table.exchangeRateRecordedDate,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SchedulePolicyKind, String> get policyKind =>
      $composableBuilder(
        column: $table.policyKind,
        builder: (column) => column,
      );

  GeneratedColumn<String> get requestDate => $composableBuilder(
    column: $table.requestDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get graceDaysPrincipal => $composableBuilder(
    column: $table.graceDaysPrincipal,
    builder: (column) => column,
  );

  GeneratedColumn<int> get graceDaysCommission => $composableBuilder(
    column: $table.graceDaysCommission,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> installmentPaymentsRefs<T extends Object>(
    Expression<T> Function($$InstallmentPaymentsTableAnnotationComposer a) f,
  ) {
    final $$InstallmentPaymentsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.installmentPayments,
          getReferencedColumn: (t) => t.planId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InstallmentPaymentsTableAnnotationComposer(
                $db: $db,
                $table: $db.installmentPayments,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> installmentFeesRefs<T extends Object>(
    Expression<T> Function($$InstallmentFeesTableAnnotationComposer a) f,
  ) {
    final $$InstallmentFeesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.installmentFees,
      getReferencedColumn: (t) => t.planId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentFeesTableAnnotationComposer(
            $db: $db,
            $table: $db.installmentFees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> installmentFeePaymentsRefs<T extends Object>(
    Expression<T> Function($$InstallmentFeePaymentsTableAnnotationComposer a) f,
  ) {
    final $$InstallmentFeePaymentsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.installmentFeePayments,
          getReferencedColumn: (t) => t.planId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InstallmentFeePaymentsTableAnnotationComposer(
                $db: $db,
                $table: $db.installmentFeePayments,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$InstallmentPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InstallmentPlansTable,
          InstallmentPlanRow,
          $$InstallmentPlansTableFilterComposer,
          $$InstallmentPlansTableOrderingComposer,
          $$InstallmentPlansTableAnnotationComposer,
          $$InstallmentPlansTableCreateCompanionBuilder,
          $$InstallmentPlansTableUpdateCompanionBuilder,
          (InstallmentPlanRow, $$InstallmentPlansTableReferences),
          InstallmentPlanRow,
          PrefetchHooks Function({
            bool accountId,
            bool installmentPaymentsRefs,
            bool installmentFeesRefs,
            bool installmentFeePaymentsRefs,
          })
        > {
  $$InstallmentPlansTableTableManager(
    _$AppDatabase db,
    $InstallmentPlansTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstallmentPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InstallmentPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InstallmentPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> principal = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> rateBp = const Value.absent(),
                Value<FinancingMethod> rateType = const Value.absent(),
                Value<RateBasis> rateBasis = const Value.absent(),
                Value<int> months = const Value.absent(),
                Value<String> firstDue = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int?> purchaseAmount = const Value.absent(),
                Value<String?> purchaseCurrency = const Value.absent(),
                Value<String?> purchaseDate = const Value.absent(),
                Value<String?> exchangeRate = const Value.absent(),
                Value<RateKind?> exchangeRateKind = const Value.absent(),
                Value<String?> exchangeRateEffectiveDate = const Value.absent(),
                Value<String?> exchangeRateRecordedDate = const Value.absent(),
                Value<SchedulePolicyKind> policyKind = const Value.absent(),
                Value<String?> requestDate = const Value.absent(),
                Value<int> graceDaysPrincipal = const Value.absent(),
                Value<int> graceDaysCommission = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentPlansCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                name: name,
                principal: principal,
                currency: currency,
                rateBp: rateBp,
                rateType: rateType,
                rateBasis: rateBasis,
                months: months,
                firstDue: firstDue,
                accountId: accountId,
                purchaseAmount: purchaseAmount,
                purchaseCurrency: purchaseCurrency,
                purchaseDate: purchaseDate,
                exchangeRate: exchangeRate,
                exchangeRateKind: exchangeRateKind,
                exchangeRateEffectiveDate: exchangeRateEffectiveDate,
                exchangeRateRecordedDate: exchangeRateRecordedDate,
                policyKind: policyKind,
                requestDate: requestDate,
                graceDaysPrincipal: graceDaysPrincipal,
                graceDaysCommission: graceDaysCommission,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String name,
                required int principal,
                required String currency,
                required int rateBp,
                required FinancingMethod rateType,
                Value<RateBasis> rateBasis = const Value.absent(),
                required int months,
                required String firstDue,
                required String accountId,
                Value<int?> purchaseAmount = const Value.absent(),
                Value<String?> purchaseCurrency = const Value.absent(),
                Value<String?> purchaseDate = const Value.absent(),
                Value<String?> exchangeRate = const Value.absent(),
                Value<RateKind?> exchangeRateKind = const Value.absent(),
                Value<String?> exchangeRateEffectiveDate = const Value.absent(),
                Value<String?> exchangeRateRecordedDate = const Value.absent(),
                Value<SchedulePolicyKind> policyKind = const Value.absent(),
                Value<String?> requestDate = const Value.absent(),
                Value<int> graceDaysPrincipal = const Value.absent(),
                Value<int> graceDaysCommission = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentPlansCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                name: name,
                principal: principal,
                currency: currency,
                rateBp: rateBp,
                rateType: rateType,
                rateBasis: rateBasis,
                months: months,
                firstDue: firstDue,
                accountId: accountId,
                purchaseAmount: purchaseAmount,
                purchaseCurrency: purchaseCurrency,
                purchaseDate: purchaseDate,
                exchangeRate: exchangeRate,
                exchangeRateKind: exchangeRateKind,
                exchangeRateEffectiveDate: exchangeRateEffectiveDate,
                exchangeRateRecordedDate: exchangeRateRecordedDate,
                policyKind: policyKind,
                requestDate: requestDate,
                graceDaysPrincipal: graceDaysPrincipal,
                graceDaysCommission: graceDaysCommission,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InstallmentPlansTable, InstallmentPlanRow>(
                    table,
                  ),
                  $$InstallmentPlansTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                installmentPaymentsRefs = false,
                installmentFeesRefs = false,
                installmentFeePaymentsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (installmentPaymentsRefs) db.installmentPayments,
                    if (installmentFeesRefs) db.installmentFees,
                    if (installmentFeePaymentsRefs) db.installmentFeePayments,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.accountId,
                            referencedTable: $$InstallmentPlansTableReferences
                                ._accountIdTable(db),
                            referencedColumn: $$InstallmentPlansTableReferences
                                ._accountIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (installmentPaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          InstallmentPlanRow,
                          $InstallmentPlansTable,
                          InstallmentPaymentRow,
                          $InstallmentPaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$InstallmentPlansTableReferences
                              ._installmentPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$InstallmentPlansTableReferences(
                                db,
                                table,
                                p0,
                              ).installmentPaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'plan_id',
                          typedResults: items,
                        ),
                      if (installmentFeesRefs)
                        await $_getPrefetchedDataByColumns<
                          InstallmentPlanRow,
                          $InstallmentPlansTable,
                          InstallmentFeeRow,
                          $InstallmentFeesTable
                        >(
                          currentTable: table,
                          referencedTable: $$InstallmentPlansTableReferences
                              ._installmentFeesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$InstallmentPlansTableReferences(
                                db,
                                table,
                                p0,
                              ).installmentFeesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'plan_id',
                          typedResults: items,
                        ),
                      if (installmentFeePaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          InstallmentPlanRow,
                          $InstallmentPlansTable,
                          InstallmentFeePaymentRow,
                          $InstallmentFeePaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$InstallmentPlansTableReferences
                              ._installmentFeePaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$InstallmentPlansTableReferences(
                                db,
                                table,
                                p0,
                              ).installmentFeePaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'plan_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$InstallmentPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InstallmentPlansTable,
      InstallmentPlanRow,
      $$InstallmentPlansTableFilterComposer,
      $$InstallmentPlansTableOrderingComposer,
      $$InstallmentPlansTableAnnotationComposer,
      $$InstallmentPlansTableCreateCompanionBuilder,
      $$InstallmentPlansTableUpdateCompanionBuilder,
      (InstallmentPlanRow, $$InstallmentPlansTableReferences),
      InstallmentPlanRow,
      PrefetchHooks Function({
        bool accountId,
        bool installmentPaymentsRefs,
        bool installmentFeesRefs,
        bool installmentFeePaymentsRefs,
      })
    >;
typedef $$InstallmentPaymentsTableCreateCompanionBuilder =
    InstallmentPaymentsCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required String planId,
      required int installmentIndex,
      required int amount,
      required String currency,
      Value<String?> accountId,
      required String paidDate,
      Value<String?> entryId,
      Value<int> rowid,
    });
typedef $$InstallmentPaymentsTableUpdateCompanionBuilder =
    InstallmentPaymentsCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<String> planId,
      Value<int> installmentIndex,
      Value<int> amount,
      Value<String> currency,
      Value<String?> accountId,
      Value<String> paidDate,
      Value<String?> entryId,
      Value<int> rowid,
    });

final class $$InstallmentPaymentsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $InstallmentPaymentsTable,
          InstallmentPaymentRow
        > {
  $$InstallmentPaymentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $InstallmentPlansTable _planIdTable(_$AppDatabase db) => db
      .installmentPlans
      .createAlias('installment_payments__plan_id__installment_plans__id');

  $$InstallmentPlansTableProcessedTableManager get planId {
    final $_column = $_itemColumn<String>('plan_id')!;

    final manager = $$InstallmentPlansTableTableManager(
      $_db,
      $_db.installmentPlans,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_planIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$InstallmentPaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $InstallmentPaymentsTable> {
  $$InstallmentPaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paidDate => $composableBuilder(
    column: $table.paidDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  $$InstallmentPlansTableFilterComposer get planId {
    final $$InstallmentPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableFilterComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentPaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $InstallmentPaymentsTable> {
  $$InstallmentPaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paidDate => $composableBuilder(
    column: $table.paidDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  $$InstallmentPlansTableOrderingComposer get planId {
    final $$InstallmentPlansTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableOrderingComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentPaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstallmentPaymentsTable> {
  $$InstallmentPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get installmentIndex => $composableBuilder(
    column: $table.installmentIndex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get paidDate =>
      $composableBuilder(column: $table.paidDate, builder: (column) => column);

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  $$InstallmentPlansTableAnnotationComposer get planId {
    final $$InstallmentPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InstallmentPaymentsTable,
          InstallmentPaymentRow,
          $$InstallmentPaymentsTableFilterComposer,
          $$InstallmentPaymentsTableOrderingComposer,
          $$InstallmentPaymentsTableAnnotationComposer,
          $$InstallmentPaymentsTableCreateCompanionBuilder,
          $$InstallmentPaymentsTableUpdateCompanionBuilder,
          (InstallmentPaymentRow, $$InstallmentPaymentsTableReferences),
          InstallmentPaymentRow,
          PrefetchHooks Function({bool planId})
        > {
  $$InstallmentPaymentsTableTableManager(
    _$AppDatabase db,
    $InstallmentPaymentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstallmentPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InstallmentPaymentsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$InstallmentPaymentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<int> installmentIndex = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String> paidDate = const Value.absent(),
                Value<String?> entryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentPaymentsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                planId: planId,
                installmentIndex: installmentIndex,
                amount: amount,
                currency: currency,
                accountId: accountId,
                paidDate: paidDate,
                entryId: entryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String planId,
                required int installmentIndex,
                required int amount,
                required String currency,
                Value<String?> accountId = const Value.absent(),
                required String paidDate,
                Value<String?> entryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentPaymentsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                planId: planId,
                installmentIndex: installmentIndex,
                amount: amount,
                currency: currency,
                accountId: accountId,
                paidDate: paidDate,
                entryId: entryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InstallmentPaymentsTable, InstallmentPaymentRow>(
                    table,
                  ),
                  $$InstallmentPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({planId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (planId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.planId,
                        referencedTable: $$InstallmentPaymentsTableReferences
                            ._planIdTable(db),
                        referencedColumn: $$InstallmentPaymentsTableReferences
                            ._planIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$InstallmentPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InstallmentPaymentsTable,
      InstallmentPaymentRow,
      $$InstallmentPaymentsTableFilterComposer,
      $$InstallmentPaymentsTableOrderingComposer,
      $$InstallmentPaymentsTableAnnotationComposer,
      $$InstallmentPaymentsTableCreateCompanionBuilder,
      $$InstallmentPaymentsTableUpdateCompanionBuilder,
      (InstallmentPaymentRow, $$InstallmentPaymentsTableReferences),
      InstallmentPaymentRow,
      PrefetchHooks Function({bool planId})
    >;
typedef $$InstallmentFeesTableCreateCompanionBuilder =
    InstallmentFeesCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required String planId,
      required FeeKind kind,
      required String label,
      required int amount,
      required String currency,
      required PaymentTiming timing,
      Value<RecurrenceUnit?> unit,
      Value<int?> every,
      Value<int> rowid,
    });
typedef $$InstallmentFeesTableUpdateCompanionBuilder =
    InstallmentFeesCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<String> planId,
      Value<FeeKind> kind,
      Value<String> label,
      Value<int> amount,
      Value<String> currency,
      Value<PaymentTiming> timing,
      Value<RecurrenceUnit?> unit,
      Value<int?> every,
      Value<int> rowid,
    });

final class $$InstallmentFeesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $InstallmentFeesTable,
          InstallmentFeeRow
        > {
  $$InstallmentFeesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $InstallmentPlansTable _planIdTable(_$AppDatabase db) => db
      .installmentPlans
      .createAlias('installment_fees__plan_id__installment_plans__id');

  $$InstallmentPlansTableProcessedTableManager get planId {
    final $_column = $_itemColumn<String>('plan_id')!;

    final manager = $$InstallmentPlansTableTableManager(
      $_db,
      $_db.installmentPlans,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_planIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $InstallmentFeePaymentsTable,
    List<InstallmentFeePaymentRow>
  >
  _installmentFeePaymentsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.installmentFeePayments,
        aliasName: 'installment_fees__id__installment_fee_payments__fee_id',
      );

  $$InstallmentFeePaymentsTableProcessedTableManager
  get installmentFeePaymentsRefs {
    final manager = $$InstallmentFeePaymentsTableTableManager(
      $_db,
      $_db.installmentFeePayments,
    ).filter((f) => f.feeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _installmentFeePaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$InstallmentFeesTableFilterComposer
    extends Composer<_$AppDatabase, $InstallmentFeesTable> {
  $$InstallmentFeesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FeeKind, FeeKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PaymentTiming, PaymentTiming, String>
  get timing => $composableBuilder(
    column: $table.timing,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<RecurrenceUnit?, RecurrenceUnit, String>
  get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get every => $composableBuilder(
    column: $table.every,
    builder: (column) => ColumnFilters(column),
  );

  $$InstallmentPlansTableFilterComposer get planId {
    final $$InstallmentPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableFilterComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> installmentFeePaymentsRefs(
    Expression<bool> Function($$InstallmentFeePaymentsTableFilterComposer f) f,
  ) {
    final $$InstallmentFeePaymentsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.installmentFeePayments,
          getReferencedColumn: (t) => t.feeId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InstallmentFeePaymentsTableFilterComposer(
                $db: $db,
                $table: $db.installmentFeePayments,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$InstallmentFeesTableOrderingComposer
    extends Composer<_$AppDatabase, $InstallmentFeesTable> {
  $$InstallmentFeesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timing => $composableBuilder(
    column: $table.timing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get every => $composableBuilder(
    column: $table.every,
    builder: (column) => ColumnOrderings(column),
  );

  $$InstallmentPlansTableOrderingComposer get planId {
    final $$InstallmentPlansTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableOrderingComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentFeesTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstallmentFeesTable> {
  $$InstallmentFeesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FeeKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PaymentTiming, String> get timing =>
      $composableBuilder(column: $table.timing, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RecurrenceUnit?, String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<int> get every =>
      $composableBuilder(column: $table.every, builder: (column) => column);

  $$InstallmentPlansTableAnnotationComposer get planId {
    final $$InstallmentPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> installmentFeePaymentsRefs<T extends Object>(
    Expression<T> Function($$InstallmentFeePaymentsTableAnnotationComposer a) f,
  ) {
    final $$InstallmentFeePaymentsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.installmentFeePayments,
          getReferencedColumn: (t) => t.feeId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$InstallmentFeePaymentsTableAnnotationComposer(
                $db: $db,
                $table: $db.installmentFeePayments,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$InstallmentFeesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InstallmentFeesTable,
          InstallmentFeeRow,
          $$InstallmentFeesTableFilterComposer,
          $$InstallmentFeesTableOrderingComposer,
          $$InstallmentFeesTableAnnotationComposer,
          $$InstallmentFeesTableCreateCompanionBuilder,
          $$InstallmentFeesTableUpdateCompanionBuilder,
          (InstallmentFeeRow, $$InstallmentFeesTableReferences),
          InstallmentFeeRow,
          PrefetchHooks Function({bool planId, bool installmentFeePaymentsRefs})
        > {
  $$InstallmentFeesTableTableManager(
    _$AppDatabase db,
    $InstallmentFeesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstallmentFeesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InstallmentFeesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InstallmentFeesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<FeeKind> kind = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<PaymentTiming> timing = const Value.absent(),
                Value<RecurrenceUnit?> unit = const Value.absent(),
                Value<int?> every = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentFeesCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                planId: planId,
                kind: kind,
                label: label,
                amount: amount,
                currency: currency,
                timing: timing,
                unit: unit,
                every: every,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String planId,
                required FeeKind kind,
                required String label,
                required int amount,
                required String currency,
                required PaymentTiming timing,
                Value<RecurrenceUnit?> unit = const Value.absent(),
                Value<int?> every = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentFeesCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                planId: planId,
                kind: kind,
                label: label,
                amount: amount,
                currency: currency,
                timing: timing,
                unit: unit,
                every: every,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InstallmentFeesTable, InstallmentFeeRow>(table),
                  $$InstallmentFeesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({planId = false, installmentFeePaymentsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (installmentFeePaymentsRefs) db.installmentFeePayments,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (planId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.planId,
                            referencedTable: $$InstallmentFeesTableReferences
                                ._planIdTable(db),
                            referencedColumn: $$InstallmentFeesTableReferences
                                ._planIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (installmentFeePaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          InstallmentFeeRow,
                          $InstallmentFeesTable,
                          InstallmentFeePaymentRow,
                          $InstallmentFeePaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$InstallmentFeesTableReferences
                              ._installmentFeePaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$InstallmentFeesTableReferences(
                                db,
                                table,
                                p0,
                              ).installmentFeePaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'fee_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$InstallmentFeesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InstallmentFeesTable,
      InstallmentFeeRow,
      $$InstallmentFeesTableFilterComposer,
      $$InstallmentFeesTableOrderingComposer,
      $$InstallmentFeesTableAnnotationComposer,
      $$InstallmentFeesTableCreateCompanionBuilder,
      $$InstallmentFeesTableUpdateCompanionBuilder,
      (InstallmentFeeRow, $$InstallmentFeesTableReferences),
      InstallmentFeeRow,
      PrefetchHooks Function({bool planId, bool installmentFeePaymentsRefs})
    >;
typedef $$InstallmentFeePaymentsTableCreateCompanionBuilder =
    InstallmentFeePaymentsCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required String planId,
      Value<String?> feeId,
      required int occurrenceIndex,
      required int amount,
      required String currency,
      Value<String?> accountId,
      required String paidDate,
      Value<String?> entryId,
      Value<int> rowid,
    });
typedef $$InstallmentFeePaymentsTableUpdateCompanionBuilder =
    InstallmentFeePaymentsCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<String> planId,
      Value<String?> feeId,
      Value<int> occurrenceIndex,
      Value<int> amount,
      Value<String> currency,
      Value<String?> accountId,
      Value<String> paidDate,
      Value<String?> entryId,
      Value<int> rowid,
    });

final class $$InstallmentFeePaymentsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $InstallmentFeePaymentsTable,
          InstallmentFeePaymentRow
        > {
  $$InstallmentFeePaymentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $InstallmentPlansTable _planIdTable(_$AppDatabase db) => db
      .installmentPlans
      .createAlias('installment_fee_payments__plan_id__installment_plans__id');

  $$InstallmentPlansTableProcessedTableManager get planId {
    final $_column = $_itemColumn<String>('plan_id')!;

    final manager = $$InstallmentPlansTableTableManager(
      $_db,
      $_db.installmentPlans,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_planIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $InstallmentFeesTable _feeIdTable(_$AppDatabase db) => db
      .installmentFees
      .createAlias('installment_fee_payments__fee_id__installment_fees__id');

  $$InstallmentFeesTableProcessedTableManager? get feeId {
    final $_column = $_itemColumn<String>('fee_id');
    if ($_column == null) return null;
    final manager = $$InstallmentFeesTableTableManager(
      $_db,
      $_db.installmentFees,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_feeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$InstallmentFeePaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $InstallmentFeePaymentsTable> {
  $$InstallmentFeePaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurrenceIndex => $composableBuilder(
    column: $table.occurrenceIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paidDate => $composableBuilder(
    column: $table.paidDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  $$InstallmentPlansTableFilterComposer get planId {
    final $$InstallmentPlansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableFilterComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InstallmentFeesTableFilterComposer get feeId {
    final $$InstallmentFeesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.feeId,
      referencedTable: $db.installmentFees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentFeesTableFilterComposer(
            $db: $db,
            $table: $db.installmentFees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentFeePaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $InstallmentFeePaymentsTable> {
  $$InstallmentFeePaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurrenceIndex => $composableBuilder(
    column: $table.occurrenceIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paidDate => $composableBuilder(
    column: $table.paidDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  $$InstallmentPlansTableOrderingComposer get planId {
    final $$InstallmentPlansTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableOrderingComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InstallmentFeesTableOrderingComposer get feeId {
    final $$InstallmentFeesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.feeId,
      referencedTable: $db.installmentFees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentFeesTableOrderingComposer(
            $db: $db,
            $table: $db.installmentFees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentFeePaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstallmentFeePaymentsTable> {
  $$InstallmentFeePaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get occurrenceIndex => $composableBuilder(
    column: $table.occurrenceIndex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get paidDate =>
      $composableBuilder(column: $table.paidDate, builder: (column) => column);

  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  $$InstallmentPlansTableAnnotationComposer get planId {
    final $$InstallmentPlansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.planId,
      referencedTable: $db.installmentPlans,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentPlansTableAnnotationComposer(
            $db: $db,
            $table: $db.installmentPlans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$InstallmentFeesTableAnnotationComposer get feeId {
    final $$InstallmentFeesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.feeId,
      referencedTable: $db.installmentFees,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InstallmentFeesTableAnnotationComposer(
            $db: $db,
            $table: $db.installmentFees,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InstallmentFeePaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InstallmentFeePaymentsTable,
          InstallmentFeePaymentRow,
          $$InstallmentFeePaymentsTableFilterComposer,
          $$InstallmentFeePaymentsTableOrderingComposer,
          $$InstallmentFeePaymentsTableAnnotationComposer,
          $$InstallmentFeePaymentsTableCreateCompanionBuilder,
          $$InstallmentFeePaymentsTableUpdateCompanionBuilder,
          (InstallmentFeePaymentRow, $$InstallmentFeePaymentsTableReferences),
          InstallmentFeePaymentRow,
          PrefetchHooks Function({bool planId, bool feeId})
        > {
  $$InstallmentFeePaymentsTableTableManager(
    _$AppDatabase db,
    $InstallmentFeePaymentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstallmentFeePaymentsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$InstallmentFeePaymentsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$InstallmentFeePaymentsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<String?> feeId = const Value.absent(),
                Value<int> occurrenceIndex = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String> paidDate = const Value.absent(),
                Value<String?> entryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentFeePaymentsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                planId: planId,
                feeId: feeId,
                occurrenceIndex: occurrenceIndex,
                amount: amount,
                currency: currency,
                accountId: accountId,
                paidDate: paidDate,
                entryId: entryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String planId,
                Value<String?> feeId = const Value.absent(),
                required int occurrenceIndex,
                required int amount,
                required String currency,
                Value<String?> accountId = const Value.absent(),
                required String paidDate,
                Value<String?> entryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstallmentFeePaymentsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                planId: planId,
                feeId: feeId,
                occurrenceIndex: occurrenceIndex,
                amount: amount,
                currency: currency,
                accountId: accountId,
                paidDate: paidDate,
                entryId: entryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $InstallmentFeePaymentsTable,
                    InstallmentFeePaymentRow
                  >(table),
                  $$InstallmentFeePaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({planId = false, feeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (planId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.planId,
                        referencedTable: $$InstallmentFeePaymentsTableReferences
                            ._planIdTable(db),
                        referencedColumn:
                            $$InstallmentFeePaymentsTableReferences
                                ._planIdTable(db)
                                .id,
                      ) as T;
                    }
                    if (feeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.feeId,
                        referencedTable: $$InstallmentFeePaymentsTableReferences
                            ._feeIdTable(db),
                        referencedColumn:
                            $$InstallmentFeePaymentsTableReferences
                                ._feeIdTable(db)
                                .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$InstallmentFeePaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InstallmentFeePaymentsTable,
      InstallmentFeePaymentRow,
      $$InstallmentFeePaymentsTableFilterComposer,
      $$InstallmentFeePaymentsTableOrderingComposer,
      $$InstallmentFeePaymentsTableAnnotationComposer,
      $$InstallmentFeePaymentsTableCreateCompanionBuilder,
      $$InstallmentFeePaymentsTableUpdateCompanionBuilder,
      (InstallmentFeePaymentRow, $$InstallmentFeePaymentsTableReferences),
      InstallmentFeePaymentRow,
      PrefetchHooks Function({bool planId, bool feeId})
    >;
typedef $$LegsTableCreateCompanionBuilder = LegsCompanion Function({
  required String id,
  required String entryId,
  required String accountId,
  required int amount,
  required String currency,
  Value<int> rowid,
});
typedef $$LegsTableUpdateCompanionBuilder = LegsCompanion Function({
  Value<String> id,
  Value<String> entryId,
  Value<String> accountId,
  Value<int> amount,
  Value<String> currency,
  Value<int> rowid,
});

final class $$LegsTableReferences
    extends BaseReferences<_$AppDatabase, $LegsTable, Leg> {
  $$LegsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $EntriesTable _entryIdTable(_$AppDatabase db) =>
      db.entries.createAlias('legs__entry_id__entries__id');

  $$EntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<String>('entry_id')!;

    final manager = $$EntriesTableTableManager(
      $_db,
      $_db.entries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('legs__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LegsTableFilterComposer extends Composer<_$AppDatabase, $LegsTable> {
  $$LegsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  $$EntriesTableFilterComposer get entryId {
    final $$EntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableFilterComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LegsTableOrderingComposer extends Composer<_$AppDatabase, $LegsTable> {
  $$LegsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  $$EntriesTableOrderingComposer get entryId {
    final $$EntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableOrderingComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LegsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LegsTable> {
  $$LegsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  $$EntriesTableAnnotationComposer get entryId {
    final $$EntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LegsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LegsTable,
          Leg,
          $$LegsTableFilterComposer,
          $$LegsTableOrderingComposer,
          $$LegsTableAnnotationComposer,
          $$LegsTableCreateCompanionBuilder,
          $$LegsTableUpdateCompanionBuilder,
          (Leg, $$LegsTableReferences),
          Leg,
          PrefetchHooks Function({bool entryId, bool accountId})
        > {
  $$LegsTableTableManager(_$AppDatabase db, $LegsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LegsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LegsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LegsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LegsCompanion(
                id: id,
                entryId: entryId,
                accountId: accountId,
                amount: amount,
                currency: currency,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entryId,
                required String accountId,
                required int amount,
                required String currency,
                Value<int> rowid = const Value.absent(),
              }) => LegsCompanion.insert(
                id: id,
                entryId: entryId,
                accountId: accountId,
                amount: amount,
                currency: currency,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LegsTable, Leg>(table),
                  $$LegsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false, accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$LegsTableReferences._entryIdTable(
                          db,
                        ),
                        referencedColumn: $$LegsTableReferences
                            ._entryIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$LegsTableReferences._accountIdTable(
                          db,
                        ),
                        referencedColumn: $$LegsTableReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LegsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LegsTable,
      Leg,
      $$LegsTableFilterComposer,
      $$LegsTableOrderingComposer,
      $$LegsTableAnnotationComposer,
      $$LegsTableCreateCompanionBuilder,
      $$LegsTableUpdateCompanionBuilder,
      (Leg, $$LegsTableReferences),
      Leg,
      PrefetchHooks Function({bool entryId, bool accountId})
    >;
typedef $$DeleteMarkersTableCreateCompanionBuilder =
    DeleteMarkersCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      Value<int> rowid,
    });
typedef $$DeleteMarkersTableUpdateCompanionBuilder =
    DeleteMarkersCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<int> rowid,
    });

class $$DeleteMarkersTableFilterComposer
    extends Composer<_$AppDatabase, $DeleteMarkersTable> {
  $$DeleteMarkersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeleteMarkersTableOrderingComposer
    extends Composer<_$AppDatabase, $DeleteMarkersTable> {
  $$DeleteMarkersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeleteMarkersTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeleteMarkersTable> {
  $$DeleteMarkersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$DeleteMarkersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeleteMarkersTable,
          DeleteMarker,
          $$DeleteMarkersTableFilterComposer,
          $$DeleteMarkersTableOrderingComposer,
          $$DeleteMarkersTableAnnotationComposer,
          $$DeleteMarkersTableCreateCompanionBuilder,
          $$DeleteMarkersTableUpdateCompanionBuilder,
          (
            DeleteMarker,
            BaseReferences<_$AppDatabase, $DeleteMarkersTable, DeleteMarker>,
          ),
          DeleteMarker,
          PrefetchHooks Function()
        > {
  $$DeleteMarkersTableTableManager(_$AppDatabase db, $DeleteMarkersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeleteMarkersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeleteMarkersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeleteMarkersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeleteMarkersCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeleteMarkersCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeleteMarkersTable, DeleteMarker>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DeleteMarkersTable,
                    DeleteMarker
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeleteMarkersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeleteMarkersTable,
      DeleteMarker,
      $$DeleteMarkersTableFilterComposer,
      $$DeleteMarkersTableOrderingComposer,
      $$DeleteMarkersTableAnnotationComposer,
      $$DeleteMarkersTableCreateCompanionBuilder,
      $$DeleteMarkersTableUpdateCompanionBuilder,
      (
        DeleteMarker,
        BaseReferences<_$AppDatabase, $DeleteMarkersTable, DeleteMarker>,
      ),
      DeleteMarker,
      PrefetchHooks Function()
    >;
typedef $$CachedRatesTableCreateCompanionBuilder =
    CachedRatesCompanion Function({
      required String base,
      required String quote,
      required String day,
      required String rate,
      Value<int> rowid,
    });
typedef $$CachedRatesTableUpdateCompanionBuilder =
    CachedRatesCompanion Function({
      Value<String> base,
      Value<String> quote,
      Value<String> day,
      Value<String> rate,
      Value<int> rowid,
    });

class $$CachedRatesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedRatesTable> {
  $$CachedRatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get base => $composableBuilder(
    column: $table.base,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quote => $composableBuilder(
    column: $table.quote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rate => $composableBuilder(
    column: $table.rate,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedRatesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedRatesTable> {
  $$CachedRatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get base => $composableBuilder(
    column: $table.base,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quote => $composableBuilder(
    column: $table.quote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rate => $composableBuilder(
    column: $table.rate,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedRatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedRatesTable> {
  $$CachedRatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get base =>
      $composableBuilder(column: $table.base, builder: (column) => column);

  GeneratedColumn<String> get quote =>
      $composableBuilder(column: $table.quote, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get rate =>
      $composableBuilder(column: $table.rate, builder: (column) => column);
}

class $$CachedRatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedRatesTable,
          CachedRate,
          $$CachedRatesTableFilterComposer,
          $$CachedRatesTableOrderingComposer,
          $$CachedRatesTableAnnotationComposer,
          $$CachedRatesTableCreateCompanionBuilder,
          $$CachedRatesTableUpdateCompanionBuilder,
          (
            CachedRate,
            BaseReferences<_$AppDatabase, $CachedRatesTable, CachedRate>,
          ),
          CachedRate,
          PrefetchHooks Function()
        > {
  $$CachedRatesTableTableManager(_$AppDatabase db, $CachedRatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedRatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedRatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedRatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> base = const Value.absent(),
                Value<String> quote = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<String> rate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedRatesCompanion(
                base: base,
                quote: quote,
                day: day,
                rate: rate,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String base,
                required String quote,
                required String day,
                required String rate,
                Value<int> rowid = const Value.absent(),
              }) => CachedRatesCompanion.insert(
                base: base,
                quote: quote,
                day: day,
                rate: rate,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedRatesTable, CachedRate>(table),
                  BaseReferences<_$AppDatabase, $CachedRatesTable, CachedRate>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedRatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedRatesTable,
      CachedRate,
      $$CachedRatesTableFilterComposer,
      $$CachedRatesTableOrderingComposer,
      $$CachedRatesTableAnnotationComposer,
      $$CachedRatesTableCreateCompanionBuilder,
      $$CachedRatesTableUpdateCompanionBuilder,
      (
        CachedRate,
        BaseReferences<_$AppDatabase, $CachedRatesTable, CachedRate>,
      ),
      CachedRate,
      PrefetchHooks Function()
    >;
typedef $$MergeSeenTableCreateCompanionBuilder = MergeSeenCompanion Function({
  required String node,
  required String hlc,
  Value<int> rowid,
});
typedef $$MergeSeenTableUpdateCompanionBuilder = MergeSeenCompanion Function({
  Value<String> node,
  Value<String> hlc,
  Value<int> rowid,
});

class $$MergeSeenTableFilterComposer
    extends Composer<_$AppDatabase, $MergeSeenTable> {
  $$MergeSeenTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get node => $composableBuilder(
    column: $table.node,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MergeSeenTableOrderingComposer
    extends Composer<_$AppDatabase, $MergeSeenTable> {
  $$MergeSeenTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get node => $composableBuilder(
    column: $table.node,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MergeSeenTableAnnotationComposer
    extends Composer<_$AppDatabase, $MergeSeenTable> {
  $$MergeSeenTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get node =>
      $composableBuilder(column: $table.node, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);
}

class $$MergeSeenTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MergeSeenTable,
          SeenRow,
          $$MergeSeenTableFilterComposer,
          $$MergeSeenTableOrderingComposer,
          $$MergeSeenTableAnnotationComposer,
          $$MergeSeenTableCreateCompanionBuilder,
          $$MergeSeenTableUpdateCompanionBuilder,
          (SeenRow, BaseReferences<_$AppDatabase, $MergeSeenTable, SeenRow>),
          SeenRow,
          PrefetchHooks Function()
        > {
  $$MergeSeenTableTableManager(_$AppDatabase db, $MergeSeenTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MergeSeenTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MergeSeenTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MergeSeenTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> node = const Value.absent(),
            Value<String> hlc = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => MergeSeenCompanion(node: node, hlc: hlc, rowid: rowid),
          createCompanionCallback: ({
            required String node,
            required String hlc,
            Value<int> rowid = const Value.absent(),
          }) => MergeSeenCompanion.insert(node: node, hlc: hlc, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MergeSeenTable, SeenRow>(table),
                  BaseReferences<_$AppDatabase, $MergeSeenTable, SeenRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MergeSeenTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MergeSeenTable,
      SeenRow,
      $$MergeSeenTableFilterComposer,
      $$MergeSeenTableOrderingComposer,
      $$MergeSeenTableAnnotationComposer,
      $$MergeSeenTableCreateCompanionBuilder,
      $$MergeSeenTableUpdateCompanionBuilder,
      (SeenRow, BaseReferences<_$AppDatabase, $MergeSeenTable, SeenRow>),
      SeenRow,
      PrefetchHooks Function()
    >;
typedef $$MergeConflictsTableCreateCompanionBuilder =
    MergeConflictsCompanion Function({
      required String id,
      required String hlc,
      required String version,
      Value<int> rowid,
    });
typedef $$MergeConflictsTableUpdateCompanionBuilder =
    MergeConflictsCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<String> version,
      Value<int> rowid,
    });

class $$MergeConflictsTableFilterComposer
    extends Composer<_$AppDatabase, $MergeConflictsTable> {
  $$MergeConflictsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MergeConflictsTableOrderingComposer
    extends Composer<_$AppDatabase, $MergeConflictsTable> {
  $$MergeConflictsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MergeConflictsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MergeConflictsTable> {
  $$MergeConflictsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);
}

class $$MergeConflictsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MergeConflictsTable,
          ConflictRow,
          $$MergeConflictsTableFilterComposer,
          $$MergeConflictsTableOrderingComposer,
          $$MergeConflictsTableAnnotationComposer,
          $$MergeConflictsTableCreateCompanionBuilder,
          $$MergeConflictsTableUpdateCompanionBuilder,
          (
            ConflictRow,
            BaseReferences<_$AppDatabase, $MergeConflictsTable, ConflictRow>,
          ),
          ConflictRow,
          PrefetchHooks Function()
        > {
  $$MergeConflictsTableTableManager(
    _$AppDatabase db,
    $MergeConflictsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MergeConflictsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MergeConflictsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MergeConflictsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<String> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MergeConflictsCompanion(
                id: id,
                hlc: hlc,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                required String version,
                Value<int> rowid = const Value.absent(),
              }) => MergeConflictsCompanion.insert(
                id: id,
                hlc: hlc,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MergeConflictsTable, ConflictRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MergeConflictsTable,
                    ConflictRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MergeConflictsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MergeConflictsTable,
      ConflictRow,
      $$MergeConflictsTableFilterComposer,
      $$MergeConflictsTableOrderingComposer,
      $$MergeConflictsTableAnnotationComposer,
      $$MergeConflictsTableCreateCompanionBuilder,
      $$MergeConflictsTableUpdateCompanionBuilder,
      (
        ConflictRow,
        BaseReferences<_$AppDatabase, $MergeConflictsTable, ConflictRow>,
      ),
      ConflictRow,
      PrefetchHooks Function()
    >;
typedef $$PeopleTableCreateCompanionBuilder = PeopleCompanion Function({
  required String id,
  required String hlc,
  Value<bool> deleted,
  required String name,
  Value<int> rowid,
});
typedef $$PeopleTableUpdateCompanionBuilder = PeopleCompanion Function({
  Value<String> id,
  Value<String> hlc,
  Value<bool> deleted,
  Value<String> name,
  Value<int> rowid,
});

class $$PeopleTableFilterComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PeopleTableOrderingComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeopleTableAnnotationComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $$PeopleTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeopleTable,
          PersonRow,
          $$PeopleTableFilterComposer,
          $$PeopleTableOrderingComposer,
          $$PeopleTableAnnotationComposer,
          $$PeopleTableCreateCompanionBuilder,
          $$PeopleTableUpdateCompanionBuilder,
          (PersonRow, BaseReferences<_$AppDatabase, $PeopleTable, PersonRow>),
          PersonRow,
          PrefetchHooks Function()
        > {
  $$PeopleTableTableManager(_$AppDatabase db, $PeopleTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeopleTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeopleTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeopleTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                name: name,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String name,
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                name: name,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeopleTable, PersonRow>(table),
                  BaseReferences<_$AppDatabase, $PeopleTable, PersonRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PeopleTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeopleTable,
      PersonRow,
      $$PeopleTableFilterComposer,
      $$PeopleTableOrderingComposer,
      $$PeopleTableAnnotationComposer,
      $$PeopleTableCreateCompanionBuilder,
      $$PeopleTableUpdateCompanionBuilder,
      (PersonRow, BaseReferences<_$AppDatabase, $PeopleTable, PersonRow>),
      PersonRow,
      PrefetchHooks Function()
    >;
typedef $$BillDraftsTableCreateCompanionBuilder = BillDraftsCompanion Function({
  Value<int> id,
  required String draft,
});
typedef $$BillDraftsTableUpdateCompanionBuilder = BillDraftsCompanion Function({
  Value<int> id,
  Value<String> draft,
});

class $$BillDraftsTableFilterComposer
    extends Composer<_$AppDatabase, $BillDraftsTable> {
  $$BillDraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draft => $composableBuilder(
    column: $table.draft,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BillDraftsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillDraftsTable> {
  $$BillDraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draft => $composableBuilder(
    column: $table.draft,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BillDraftsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillDraftsTable> {
  $$BillDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get draft =>
      $composableBuilder(column: $table.draft, builder: (column) => column);
}

class $$BillDraftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillDraftsTable,
          BillDraft,
          $$BillDraftsTableFilterComposer,
          $$BillDraftsTableOrderingComposer,
          $$BillDraftsTableAnnotationComposer,
          $$BillDraftsTableCreateCompanionBuilder,
          $$BillDraftsTableUpdateCompanionBuilder,
          (
            BillDraft,
            BaseReferences<_$AppDatabase, $BillDraftsTable, BillDraft>,
          ),
          BillDraft,
          PrefetchHooks Function()
        > {
  $$BillDraftsTableTableManager(_$AppDatabase db, $BillDraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillDraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> draft = const Value.absent(),
          }) => BillDraftsCompanion(id: id, draft: draft),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String draft,
          }) => BillDraftsCompanion.insert(id: id, draft: draft),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BillDraftsTable, BillDraft>(table),
                  BaseReferences<_$AppDatabase, $BillDraftsTable, BillDraft>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BillDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillDraftsTable,
      BillDraft,
      $$BillDraftsTableFilterComposer,
      $$BillDraftsTableOrderingComposer,
      $$BillDraftsTableAnnotationComposer,
      $$BillDraftsTableCreateCompanionBuilder,
      $$BillDraftsTableUpdateCompanionBuilder,
      (BillDraft, BaseReferences<_$AppDatabase, $BillDraftsTable, BillDraft>),
      BillDraft,
      PrefetchHooks Function()
    >;
typedef $$ReviewItemsTableCreateCompanionBuilder =
    ReviewItemsCompanion Function({
      required String id,
      required ReviewReason reason,
      Value<MessageKind?> kind,
      Value<int?> amount,
      Value<String?> currency,
      Value<String?> accountId,
      required String day,
      Value<String?> localTime,
      Value<String?> timeZone,
      Value<String?> message,
      Value<int> tries,
      Value<MessageKind?> suggestedKind,
      Value<int?> suggestedAmount,
      Value<String?> suggestedCurrency,
      Value<String?> suggestedTitle,
      Value<String?> wording,
      Value<int> rowid,
    });
typedef $$ReviewItemsTableUpdateCompanionBuilder =
    ReviewItemsCompanion Function({
      Value<String> id,
      Value<ReviewReason> reason,
      Value<MessageKind?> kind,
      Value<int?> amount,
      Value<String?> currency,
      Value<String?> accountId,
      Value<String> day,
      Value<String?> localTime,
      Value<String?> timeZone,
      Value<String?> message,
      Value<int> tries,
      Value<MessageKind?> suggestedKind,
      Value<int?> suggestedAmount,
      Value<String?> suggestedCurrency,
      Value<String?> suggestedTitle,
      Value<String?> wording,
      Value<int> rowid,
    });

class $$ReviewItemsTableFilterComposer
    extends Composer<_$AppDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ReviewReason, ReviewReason, String>
  get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<MessageKind?, MessageKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localTime => $composableBuilder(
    column: $table.localTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tries => $composableBuilder(
    column: $table.tries,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MessageKind?, MessageKind, String>
  get suggestedKind => $composableBuilder(
    column: $table.suggestedKind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get suggestedAmount => $composableBuilder(
    column: $table.suggestedAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suggestedCurrency => $composableBuilder(
    column: $table.suggestedCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suggestedTitle => $composableBuilder(
    column: $table.suggestedTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wording => $composableBuilder(
    column: $table.wording,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReviewItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localTime => $composableBuilder(
    column: $table.localTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tries => $composableBuilder(
    column: $table.tries,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suggestedKind => $composableBuilder(
    column: $table.suggestedKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get suggestedAmount => $composableBuilder(
    column: $table.suggestedAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suggestedCurrency => $composableBuilder(
    column: $table.suggestedCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suggestedTitle => $composableBuilder(
    column: $table.suggestedTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wording => $composableBuilder(
    column: $table.wording,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReviewItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ReviewReason, String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MessageKind?, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get localTime =>
      $composableBuilder(column: $table.localTime, builder: (column) => column);

  GeneratedColumn<String> get timeZone =>
      $composableBuilder(column: $table.timeZone, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<int> get tries =>
      $composableBuilder(column: $table.tries, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MessageKind?, String> get suggestedKind =>
      $composableBuilder(
        column: $table.suggestedKind,
        builder: (column) => column,
      );

  GeneratedColumn<int> get suggestedAmount => $composableBuilder(
    column: $table.suggestedAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get suggestedCurrency => $composableBuilder(
    column: $table.suggestedCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get suggestedTitle => $composableBuilder(
    column: $table.suggestedTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get wording =>
      $composableBuilder(column: $table.wording, builder: (column) => column);
}

class $$ReviewItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReviewItemsTable,
          ReviewItem,
          $$ReviewItemsTableFilterComposer,
          $$ReviewItemsTableOrderingComposer,
          $$ReviewItemsTableAnnotationComposer,
          $$ReviewItemsTableCreateCompanionBuilder,
          $$ReviewItemsTableUpdateCompanionBuilder,
          (
            ReviewItem,
            BaseReferences<_$AppDatabase, $ReviewItemsTable, ReviewItem>,
          ),
          ReviewItem,
          PrefetchHooks Function()
        > {
  $$ReviewItemsTableTableManager(_$AppDatabase db, $ReviewItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<ReviewReason> reason = const Value.absent(),
                Value<MessageKind?> kind = const Value.absent(),
                Value<int?> amount = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<String?> localTime = const Value.absent(),
                Value<String?> timeZone = const Value.absent(),
                Value<String?> message = const Value.absent(),
                Value<int> tries = const Value.absent(),
                Value<MessageKind?> suggestedKind = const Value.absent(),
                Value<int?> suggestedAmount = const Value.absent(),
                Value<String?> suggestedCurrency = const Value.absent(),
                Value<String?> suggestedTitle = const Value.absent(),
                Value<String?> wording = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReviewItemsCompanion(
                id: id,
                reason: reason,
                kind: kind,
                amount: amount,
                currency: currency,
                accountId: accountId,
                day: day,
                localTime: localTime,
                timeZone: timeZone,
                message: message,
                tries: tries,
                suggestedKind: suggestedKind,
                suggestedAmount: suggestedAmount,
                suggestedCurrency: suggestedCurrency,
                suggestedTitle: suggestedTitle,
                wording: wording,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required ReviewReason reason,
                Value<MessageKind?> kind = const Value.absent(),
                Value<int?> amount = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                required String day,
                Value<String?> localTime = const Value.absent(),
                Value<String?> timeZone = const Value.absent(),
                Value<String?> message = const Value.absent(),
                Value<int> tries = const Value.absent(),
                Value<MessageKind?> suggestedKind = const Value.absent(),
                Value<int?> suggestedAmount = const Value.absent(),
                Value<String?> suggestedCurrency = const Value.absent(),
                Value<String?> suggestedTitle = const Value.absent(),
                Value<String?> wording = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReviewItemsCompanion.insert(
                id: id,
                reason: reason,
                kind: kind,
                amount: amount,
                currency: currency,
                accountId: accountId,
                day: day,
                localTime: localTime,
                timeZone: timeZone,
                message: message,
                tries: tries,
                suggestedKind: suggestedKind,
                suggestedAmount: suggestedAmount,
                suggestedCurrency: suggestedCurrency,
                suggestedTitle: suggestedTitle,
                wording: wording,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReviewItemsTable, ReviewItem>(table),
                  BaseReferences<_$AppDatabase, $ReviewItemsTable, ReviewItem>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReviewItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReviewItemsTable,
      ReviewItem,
      $$ReviewItemsTableFilterComposer,
      $$ReviewItemsTableOrderingComposer,
      $$ReviewItemsTableAnnotationComposer,
      $$ReviewItemsTableCreateCompanionBuilder,
      $$ReviewItemsTableUpdateCompanionBuilder,
      (
        ReviewItem,
        BaseReferences<_$AppDatabase, $ReviewItemsTable, ReviewItem>,
      ),
      ReviewItem,
      PrefetchHooks Function()
    >;
typedef $$ReadingJobsTableCreateCompanionBuilder =
    ReadingJobsCompanion Function({
      required String id,
      required int createdAt,
      required ReadingState state,
      Value<int> tries,
      required Uint8List photo,
      Value<String?> title,
      Value<String?> description,
      Value<int?> amount,
      Value<String?> currency,
      Value<String?> day,
      Value<String?> localTime,
      Value<String?> timeZone,
      Value<String?> otherTitle,
      Value<int?> otherAmount,
      Value<String?> otherCurrency,
      Value<String?> otherDay,
      Value<int> rowid,
    });
typedef $$ReadingJobsTableUpdateCompanionBuilder =
    ReadingJobsCompanion Function({
      Value<String> id,
      Value<int> createdAt,
      Value<ReadingState> state,
      Value<int> tries,
      Value<Uint8List> photo,
      Value<String?> title,
      Value<String?> description,
      Value<int?> amount,
      Value<String?> currency,
      Value<String?> day,
      Value<String?> localTime,
      Value<String?> timeZone,
      Value<String?> otherTitle,
      Value<int?> otherAmount,
      Value<String?> otherCurrency,
      Value<String?> otherDay,
      Value<int> rowid,
    });

class $$ReadingJobsTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingJobsTable> {
  $$ReadingJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ReadingState, ReadingState, String>
  get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get tries => $composableBuilder(
    column: $table.tries,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localTime => $composableBuilder(
    column: $table.localTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get otherTitle => $composableBuilder(
    column: $table.otherTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get otherAmount => $composableBuilder(
    column: $table.otherAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get otherCurrency => $composableBuilder(
    column: $table.otherCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get otherDay => $composableBuilder(
    column: $table.otherDay,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadingJobsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingJobsTable> {
  $$ReadingJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tries => $composableBuilder(
    column: $table.tries,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get photo => $composableBuilder(
    column: $table.photo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localTime => $composableBuilder(
    column: $table.localTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get otherTitle => $composableBuilder(
    column: $table.otherTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get otherAmount => $composableBuilder(
    column: $table.otherAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get otherCurrency => $composableBuilder(
    column: $table.otherCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get otherDay => $composableBuilder(
    column: $table.otherDay,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadingJobsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingJobsTable> {
  $$ReadingJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ReadingState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get tries =>
      $composableBuilder(column: $table.tries, builder: (column) => column);

  GeneratedColumn<Uint8List> get photo =>
      $composableBuilder(column: $table.photo, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get localTime =>
      $composableBuilder(column: $table.localTime, builder: (column) => column);

  GeneratedColumn<String> get timeZone =>
      $composableBuilder(column: $table.timeZone, builder: (column) => column);

  GeneratedColumn<String> get otherTitle => $composableBuilder(
    column: $table.otherTitle,
    builder: (column) => column,
  );

  GeneratedColumn<int> get otherAmount => $composableBuilder(
    column: $table.otherAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get otherCurrency => $composableBuilder(
    column: $table.otherCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get otherDay =>
      $composableBuilder(column: $table.otherDay, builder: (column) => column);
}

class $$ReadingJobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingJobsTable,
          ReadingJobRow,
          $$ReadingJobsTableFilterComposer,
          $$ReadingJobsTableOrderingComposer,
          $$ReadingJobsTableAnnotationComposer,
          $$ReadingJobsTableCreateCompanionBuilder,
          $$ReadingJobsTableUpdateCompanionBuilder,
          (
            ReadingJobRow,
            BaseReferences<_$AppDatabase, $ReadingJobsTable, ReadingJobRow>,
          ),
          ReadingJobRow,
          PrefetchHooks Function()
        > {
  $$ReadingJobsTableTableManager(_$AppDatabase db, $ReadingJobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<ReadingState> state = const Value.absent(),
                Value<int> tries = const Value.absent(),
                Value<Uint8List> photo = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int?> amount = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String?> day = const Value.absent(),
                Value<String?> localTime = const Value.absent(),
                Value<String?> timeZone = const Value.absent(),
                Value<String?> otherTitle = const Value.absent(),
                Value<int?> otherAmount = const Value.absent(),
                Value<String?> otherCurrency = const Value.absent(),
                Value<String?> otherDay = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingJobsCompanion(
                id: id,
                createdAt: createdAt,
                state: state,
                tries: tries,
                photo: photo,
                title: title,
                description: description,
                amount: amount,
                currency: currency,
                day: day,
                localTime: localTime,
                timeZone: timeZone,
                otherTitle: otherTitle,
                otherAmount: otherAmount,
                otherCurrency: otherCurrency,
                otherDay: otherDay,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int createdAt,
                required ReadingState state,
                Value<int> tries = const Value.absent(),
                required Uint8List photo,
                Value<String?> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int?> amount = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String?> day = const Value.absent(),
                Value<String?> localTime = const Value.absent(),
                Value<String?> timeZone = const Value.absent(),
                Value<String?> otherTitle = const Value.absent(),
                Value<int?> otherAmount = const Value.absent(),
                Value<String?> otherCurrency = const Value.absent(),
                Value<String?> otherDay = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingJobsCompanion.insert(
                id: id,
                createdAt: createdAt,
                state: state,
                tries: tries,
                photo: photo,
                title: title,
                description: description,
                amount: amount,
                currency: currency,
                day: day,
                localTime: localTime,
                timeZone: timeZone,
                otherTitle: otherTitle,
                otherAmount: otherAmount,
                otherCurrency: otherCurrency,
                otherDay: otherDay,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReadingJobsTable, ReadingJobRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ReadingJobsTable,
                    ReadingJobRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadingJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingJobsTable,
      ReadingJobRow,
      $$ReadingJobsTableFilterComposer,
      $$ReadingJobsTableOrderingComposer,
      $$ReadingJobsTableAnnotationComposer,
      $$ReadingJobsTableCreateCompanionBuilder,
      $$ReadingJobsTableUpdateCompanionBuilder,
      (
        ReadingJobRow,
        BaseReferences<_$AppDatabase, $ReadingJobsTable, ReadingJobRow>,
      ),
      ReadingJobRow,
      PrefetchHooks Function()
    >;
typedef $$ReceiptLayoutsTableCreateCompanionBuilder =
    ReceiptLayoutsCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      required String shop,
      required String shape,
      required int total,
      Value<int?> quantity,
      required int matches,
      Value<int> rowid,
    });
typedef $$ReceiptLayoutsTableUpdateCompanionBuilder =
    ReceiptLayoutsCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<String> shop,
      Value<String> shape,
      Value<int> total,
      Value<int?> quantity,
      Value<int> matches,
      Value<int> rowid,
    });

class $$ReceiptLayoutsTableFilterComposer
    extends Composer<_$AppDatabase, $ReceiptLayoutsTable> {
  $$ReceiptLayoutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shop => $composableBuilder(
    column: $table.shop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shape => $composableBuilder(
    column: $table.shape,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get matches => $composableBuilder(
    column: $table.matches,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReceiptLayoutsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReceiptLayoutsTable> {
  $$ReceiptLayoutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shop => $composableBuilder(
    column: $table.shop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shape => $composableBuilder(
    column: $table.shape,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get matches => $composableBuilder(
    column: $table.matches,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReceiptLayoutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReceiptLayoutsTable> {
  $$ReceiptLayoutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get shop =>
      $composableBuilder(column: $table.shop, builder: (column) => column);

  GeneratedColumn<String> get shape =>
      $composableBuilder(column: $table.shape, builder: (column) => column);

  GeneratedColumn<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get matches =>
      $composableBuilder(column: $table.matches, builder: (column) => column);
}

class $$ReceiptLayoutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReceiptLayoutsTable,
          ReceiptLayout,
          $$ReceiptLayoutsTableFilterComposer,
          $$ReceiptLayoutsTableOrderingComposer,
          $$ReceiptLayoutsTableAnnotationComposer,
          $$ReceiptLayoutsTableCreateCompanionBuilder,
          $$ReceiptLayoutsTableUpdateCompanionBuilder,
          (
            ReceiptLayout,
            BaseReferences<_$AppDatabase, $ReceiptLayoutsTable, ReceiptLayout>,
          ),
          ReceiptLayout,
          PrefetchHooks Function()
        > {
  $$ReceiptLayoutsTableTableManager(
    _$AppDatabase db,
    $ReceiptLayoutsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReceiptLayoutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReceiptLayoutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReceiptLayoutsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String> shop = const Value.absent(),
                Value<String> shape = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<int?> quantity = const Value.absent(),
                Value<int> matches = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReceiptLayoutsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                shop: shop,
                shape: shape,
                total: total,
                quantity: quantity,
                matches: matches,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                required String shop,
                required String shape,
                required int total,
                Value<int?> quantity = const Value.absent(),
                required int matches,
                Value<int> rowid = const Value.absent(),
              }) => ReceiptLayoutsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                shop: shop,
                shape: shape,
                total: total,
                quantity: quantity,
                matches: matches,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReceiptLayoutsTable, ReceiptLayout>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ReceiptLayoutsTable,
                    ReceiptLayout
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReceiptLayoutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReceiptLayoutsTable,
      ReceiptLayout,
      $$ReceiptLayoutsTableFilterComposer,
      $$ReceiptLayoutsTableOrderingComposer,
      $$ReceiptLayoutsTableAnnotationComposer,
      $$ReceiptLayoutsTableCreateCompanionBuilder,
      $$ReceiptLayoutsTableUpdateCompanionBuilder,
      (
        ReceiptLayout,
        BaseReferences<_$AppDatabase, $ReceiptLayoutsTable, ReceiptLayout>,
      ),
      ReceiptLayout,
      PrefetchHooks Function()
    >;
typedef $$BankWordingsTableCreateCompanionBuilder =
    BankWordingsCompanion Function({
      required String id,
      required String hlc,
      Value<bool> deleted,
      Value<MessageKind?> kind,
      Value<String?> accountId,
      required int matches,
      Value<int> rowid,
    });
typedef $$BankWordingsTableUpdateCompanionBuilder =
    BankWordingsCompanion Function({
      Value<String> id,
      Value<String> hlc,
      Value<bool> deleted,
      Value<MessageKind?> kind,
      Value<String?> accountId,
      Value<int> matches,
      Value<int> rowid,
    });

class $$BankWordingsTableFilterComposer
    extends Composer<_$AppDatabase, $BankWordingsTable> {
  $$BankWordingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MessageKind?, MessageKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get matches => $composableBuilder(
    column: $table.matches,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BankWordingsTableOrderingComposer
    extends Composer<_$AppDatabase, $BankWordingsTable> {
  $$BankWordingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hlc => $composableBuilder(
    column: $table.hlc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get matches => $composableBuilder(
    column: $table.matches,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BankWordingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BankWordingsTable> {
  $$BankWordingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hlc =>
      $composableBuilder(column: $table.hlc, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MessageKind?, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get matches =>
      $composableBuilder(column: $table.matches, builder: (column) => column);
}

class $$BankWordingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BankWordingsTable,
          BankWording,
          $$BankWordingsTableFilterComposer,
          $$BankWordingsTableOrderingComposer,
          $$BankWordingsTableAnnotationComposer,
          $$BankWordingsTableCreateCompanionBuilder,
          $$BankWordingsTableUpdateCompanionBuilder,
          (
            BankWording,
            BaseReferences<_$AppDatabase, $BankWordingsTable, BankWording>,
          ),
          BankWording,
          PrefetchHooks Function()
        > {
  $$BankWordingsTableTableManager(_$AppDatabase db, $BankWordingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BankWordingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BankWordingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BankWordingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hlc = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<MessageKind?> kind = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<int> matches = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BankWordingsCompanion(
                id: id,
                hlc: hlc,
                deleted: deleted,
                kind: kind,
                accountId: accountId,
                matches: matches,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hlc,
                Value<bool> deleted = const Value.absent(),
                Value<MessageKind?> kind = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                required int matches,
                Value<int> rowid = const Value.absent(),
              }) => BankWordingsCompanion.insert(
                id: id,
                hlc: hlc,
                deleted: deleted,
                kind: kind,
                accountId: accountId,
                matches: matches,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BankWordingsTable, BankWording>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BankWordingsTable,
                    BankWording
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BankWordingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BankWordingsTable,
      BankWording,
      $$BankWordingsTableFilterComposer,
      $$BankWordingsTableOrderingComposer,
      $$BankWordingsTableAnnotationComposer,
      $$BankWordingsTableCreateCompanionBuilder,
      $$BankWordingsTableUpdateCompanionBuilder,
      (
        BankWording,
        BaseReferences<_$AppDatabase, $BankWordingsTable, BankWording>,
      ),
      BankWording,
      PrefetchHooks Function()
    >;
typedef $$WordingEntriesTableCreateCompanionBuilder =
    WordingEntriesCompanion Function({
      required String entryId,
      required String wordingId,
      required EntryType type,
      Value<int> rowid,
    });
typedef $$WordingEntriesTableUpdateCompanionBuilder =
    WordingEntriesCompanion Function({
      Value<String> entryId,
      Value<String> wordingId,
      Value<EntryType> type,
      Value<int> rowid,
    });

class $$WordingEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $WordingEntriesTable> {
  $$WordingEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wordingId => $composableBuilder(
    column: $table.wordingId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntryType, EntryType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$WordingEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $WordingEntriesTable> {
  $$WordingEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wordingId => $composableBuilder(
    column: $table.wordingId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WordingEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WordingEntriesTable> {
  $$WordingEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get wordingId =>
      $composableBuilder(column: $table.wordingId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntryType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);
}

class $$WordingEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WordingEntriesTable,
          WordingEntry,
          $$WordingEntriesTableFilterComposer,
          $$WordingEntriesTableOrderingComposer,
          $$WordingEntriesTableAnnotationComposer,
          $$WordingEntriesTableCreateCompanionBuilder,
          $$WordingEntriesTableUpdateCompanionBuilder,
          (
            WordingEntry,
            BaseReferences<_$AppDatabase, $WordingEntriesTable, WordingEntry>,
          ),
          WordingEntry,
          PrefetchHooks Function()
        > {
  $$WordingEntriesTableTableManager(
    _$AppDatabase db,
    $WordingEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WordingEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WordingEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WordingEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<String> wordingId = const Value.absent(),
                Value<EntryType> type = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WordingEntriesCompanion(
                entryId: entryId,
                wordingId: wordingId,
                type: type,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                required String wordingId,
                required EntryType type,
                Value<int> rowid = const Value.absent(),
              }) => WordingEntriesCompanion.insert(
                entryId: entryId,
                wordingId: wordingId,
                type: type,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WordingEntriesTable, WordingEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $WordingEntriesTable,
                    WordingEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WordingEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WordingEntriesTable,
      WordingEntry,
      $$WordingEntriesTableFilterComposer,
      $$WordingEntriesTableOrderingComposer,
      $$WordingEntriesTableAnnotationComposer,
      $$WordingEntriesTableCreateCompanionBuilder,
      $$WordingEntriesTableUpdateCompanionBuilder,
      (
        WordingEntry,
        BaseReferences<_$AppDatabase, $WordingEntriesTable, WordingEntry>,
      ),
      WordingEntry,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$MonthlyBudgetsTableTableManager get monthlyBudgets =>
      $$MonthlyBudgetsTableTableManager(_db, _db.monthlyBudgets);
  $$LimitsTableTableManager get limits =>
      $$LimitsTableTableManager(_db, _db.limits);
  $$TripsTableTableManager get trips =>
      $$TripsTableTableManager(_db, _db.trips);
  $$GoalsTableTableManager get goals =>
      $$GoalsTableTableManager(_db, _db.goals);
  $$DebitCardsTableTableManager get debitCards =>
      $$DebitCardsTableTableManager(_db, _db.debitCards);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$CategoryRulesTableTableManager get categoryRules =>
      $$CategoryRulesTableTableManager(_db, _db.categoryRules);
  $$TagsTableTableManager get tags => $$TagsTableTableManager(_db, _db.tags);
  $$EntriesTableTableManager get entries =>
      $$EntriesTableTableManager(_db, _db.entries);
  $$EntryTagsTableTableManager get entryTags =>
      $$EntryTagsTableTableManager(_db, _db.entryTags);
  $$RecurringRulesTableTableManager get recurringRules =>
      $$RecurringRulesTableTableManager(_db, _db.recurringRules);
  $$InstallmentPlansTableTableManager get installmentPlans =>
      $$InstallmentPlansTableTableManager(_db, _db.installmentPlans);
  $$InstallmentPaymentsTableTableManager get installmentPayments =>
      $$InstallmentPaymentsTableTableManager(_db, _db.installmentPayments);
  $$InstallmentFeesTableTableManager get installmentFees =>
      $$InstallmentFeesTableTableManager(_db, _db.installmentFees);
  $$InstallmentFeePaymentsTableTableManager get installmentFeePayments =>
      $$InstallmentFeePaymentsTableTableManager(
        _db,
        _db.installmentFeePayments,
      );
  $$LegsTableTableManager get legs => $$LegsTableTableManager(_db, _db.legs);
  $$DeleteMarkersTableTableManager get deleteMarkers =>
      $$DeleteMarkersTableTableManager(_db, _db.deleteMarkers);
  $$CachedRatesTableTableManager get cachedRates =>
      $$CachedRatesTableTableManager(_db, _db.cachedRates);
  $$MergeSeenTableTableManager get mergeSeen =>
      $$MergeSeenTableTableManager(_db, _db.mergeSeen);
  $$MergeConflictsTableTableManager get mergeConflicts =>
      $$MergeConflictsTableTableManager(_db, _db.mergeConflicts);
  $$PeopleTableTableManager get people =>
      $$PeopleTableTableManager(_db, _db.people);
  $$BillDraftsTableTableManager get billDrafts =>
      $$BillDraftsTableTableManager(_db, _db.billDrafts);
  $$ReviewItemsTableTableManager get reviewItems =>
      $$ReviewItemsTableTableManager(_db, _db.reviewItems);
  $$ReadingJobsTableTableManager get readingJobs =>
      $$ReadingJobsTableTableManager(_db, _db.readingJobs);
  $$ReceiptLayoutsTableTableManager get receiptLayouts =>
      $$ReceiptLayoutsTableTableManager(_db, _db.receiptLayouts);
  $$BankWordingsTableTableManager get bankWordings =>
      $$BankWordingsTableTableManager(_db, _db.bankWordings);
  $$WordingEntriesTableTableManager get wordingEntries =>
      $$WordingEntriesTableTableManager(_db, _db.wordingEntries);
}
