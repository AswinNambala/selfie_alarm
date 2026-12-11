// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alarm_database.dart';

// ignore_for_file: type=lint
class $AlarmsTableTable extends AlarmsTable
    with TableInfo<$AlarmsTableTable, AlarmsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlarmsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _hourMeta = const VerificationMeta('hour');
  @override
  late final GeneratedColumn<int> hour = GeneratedColumn<int>(
    'hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minuteMeta = const VerificationMeta('minute');
  @override
  late final GeneratedColumn<int> minute = GeneratedColumn<int>(
    'minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _repeatDaysBitmaskMeta = const VerificationMeta(
    'repeatDaysBitmask',
  );
  @override
  late final GeneratedColumn<int> repeatDaysBitmask = GeneratedColumn<int>(
    'repeat_days_bitmask',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _soundUriMeta = const VerificationMeta(
    'soundUri',
  );
  @override
  late final GeneratedColumn<String> soundUri = GeneratedColumn<String>(
    'sound_uri',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vibrateMeta = const VerificationMeta(
    'vibrate',
  );
  @override
  late final GeneratedColumn<bool> vibrate = GeneratedColumn<bool>(
    'vibrate',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("vibrate" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _gradualVolumeMeta = const VerificationMeta(
    'gradualVolume',
  );
  @override
  late final GeneratedColumn<bool> gradualVolume = GeneratedColumn<bool>(
    'gradual_volume',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("gradual_volume" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hour,
    minute,
    label,
    isEnabled,
    repeatDaysBitmask,
    soundUri,
    vibrate,
    gradualVolume,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'alarms_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlarmsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('hour')) {
      context.handle(
        _hourMeta,
        hour.isAcceptableOrUnknown(data['hour']!, _hourMeta),
      );
    } else if (isInserting) {
      context.missing(_hourMeta);
    }
    if (data.containsKey('minute')) {
      context.handle(
        _minuteMeta,
        minute.isAcceptableOrUnknown(data['minute']!, _minuteMeta),
      );
    } else if (isInserting) {
      context.missing(_minuteMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    if (data.containsKey('repeat_days_bitmask')) {
      context.handle(
        _repeatDaysBitmaskMeta,
        repeatDaysBitmask.isAcceptableOrUnknown(
          data['repeat_days_bitmask']!,
          _repeatDaysBitmaskMeta,
        ),
      );
    }
    if (data.containsKey('sound_uri')) {
      context.handle(
        _soundUriMeta,
        soundUri.isAcceptableOrUnknown(data['sound_uri']!, _soundUriMeta),
      );
    }
    if (data.containsKey('vibrate')) {
      context.handle(
        _vibrateMeta,
        vibrate.isAcceptableOrUnknown(data['vibrate']!, _vibrateMeta),
      );
    }
    if (data.containsKey('gradual_volume')) {
      context.handle(
        _gradualVolumeMeta,
        gradualVolume.isAcceptableOrUnknown(
          data['gradual_volume']!,
          _gradualVolumeMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AlarmsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlarmsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      hour: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hour'],
      )!,
      minute: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minute'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
      repeatDaysBitmask: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repeat_days_bitmask'],
      )!,
      soundUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sound_uri'],
      ),
      vibrate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}vibrate'],
      )!,
      gradualVolume: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}gradual_volume'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AlarmsTableTable createAlias(String alias) {
    return $AlarmsTableTable(attachedDatabase, alias);
  }
}

class AlarmsTableData extends DataClass implements Insertable<AlarmsTableData> {
  final int id;
  final int hour;
  final int minute;
  final String label;
  final bool isEnabled;
  final int repeatDaysBitmask;
  final String? soundUri;
  final bool vibrate;
  final bool gradualVolume;
  final DateTime createdAt;
  final DateTime updatedAt;
  const AlarmsTableData({
    required this.id,
    required this.hour,
    required this.minute,
    required this.label,
    required this.isEnabled,
    required this.repeatDaysBitmask,
    this.soundUri,
    required this.vibrate,
    required this.gradualVolume,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['hour'] = Variable<int>(hour);
    map['minute'] = Variable<int>(minute);
    map['label'] = Variable<String>(label);
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['repeat_days_bitmask'] = Variable<int>(repeatDaysBitmask);
    if (!nullToAbsent || soundUri != null) {
      map['sound_uri'] = Variable<String>(soundUri);
    }
    map['vibrate'] = Variable<bool>(vibrate);
    map['gradual_volume'] = Variable<bool>(gradualVolume);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AlarmsTableCompanion toCompanion(bool nullToAbsent) {
    return AlarmsTableCompanion(
      id: Value(id),
      hour: Value(hour),
      minute: Value(minute),
      label: Value(label),
      isEnabled: Value(isEnabled),
      repeatDaysBitmask: Value(repeatDaysBitmask),
      soundUri: soundUri == null && nullToAbsent
          ? const Value.absent()
          : Value(soundUri),
      vibrate: Value(vibrate),
      gradualVolume: Value(gradualVolume),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AlarmsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlarmsTableData(
      id: serializer.fromJson<int>(json['id']),
      hour: serializer.fromJson<int>(json['hour']),
      minute: serializer.fromJson<int>(json['minute']),
      label: serializer.fromJson<String>(json['label']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      repeatDaysBitmask: serializer.fromJson<int>(json['repeatDaysBitmask']),
      soundUri: serializer.fromJson<String?>(json['soundUri']),
      vibrate: serializer.fromJson<bool>(json['vibrate']),
      gradualVolume: serializer.fromJson<bool>(json['gradualVolume']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'hour': serializer.toJson<int>(hour),
      'minute': serializer.toJson<int>(minute),
      'label': serializer.toJson<String>(label),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'repeatDaysBitmask': serializer.toJson<int>(repeatDaysBitmask),
      'soundUri': serializer.toJson<String?>(soundUri),
      'vibrate': serializer.toJson<bool>(vibrate),
      'gradualVolume': serializer.toJson<bool>(gradualVolume),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AlarmsTableData copyWith({
    int? id,
    int? hour,
    int? minute,
    String? label,
    bool? isEnabled,
    int? repeatDaysBitmask,
    Value<String?> soundUri = const Value.absent(),
    bool? vibrate,
    bool? gradualVolume,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => AlarmsTableData(
    id: id ?? this.id,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    label: label ?? this.label,
    isEnabled: isEnabled ?? this.isEnabled,
    repeatDaysBitmask: repeatDaysBitmask ?? this.repeatDaysBitmask,
    soundUri: soundUri.present ? soundUri.value : this.soundUri,
    vibrate: vibrate ?? this.vibrate,
    gradualVolume: gradualVolume ?? this.gradualVolume,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AlarmsTableData copyWithCompanion(AlarmsTableCompanion data) {
    return AlarmsTableData(
      id: data.id.present ? data.id.value : this.id,
      hour: data.hour.present ? data.hour.value : this.hour,
      minute: data.minute.present ? data.minute.value : this.minute,
      label: data.label.present ? data.label.value : this.label,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      repeatDaysBitmask: data.repeatDaysBitmask.present
          ? data.repeatDaysBitmask.value
          : this.repeatDaysBitmask,
      soundUri: data.soundUri.present ? data.soundUri.value : this.soundUri,
      vibrate: data.vibrate.present ? data.vibrate.value : this.vibrate,
      gradualVolume: data.gradualVolume.present
          ? data.gradualVolume.value
          : this.gradualVolume,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlarmsTableData(')
          ..write('id: $id, ')
          ..write('hour: $hour, ')
          ..write('minute: $minute, ')
          ..write('label: $label, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('repeatDaysBitmask: $repeatDaysBitmask, ')
          ..write('soundUri: $soundUri, ')
          ..write('vibrate: $vibrate, ')
          ..write('gradualVolume: $gradualVolume, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hour,
    minute,
    label,
    isEnabled,
    repeatDaysBitmask,
    soundUri,
    vibrate,
    gradualVolume,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlarmsTableData &&
          other.id == this.id &&
          other.hour == this.hour &&
          other.minute == this.minute &&
          other.label == this.label &&
          other.isEnabled == this.isEnabled &&
          other.repeatDaysBitmask == this.repeatDaysBitmask &&
          other.soundUri == this.soundUri &&
          other.vibrate == this.vibrate &&
          other.gradualVolume == this.gradualVolume &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class AlarmsTableCompanion extends UpdateCompanion<AlarmsTableData> {
  final Value<int> id;
  final Value<int> hour;
  final Value<int> minute;
  final Value<String> label;
  final Value<bool> isEnabled;
  final Value<int> repeatDaysBitmask;
  final Value<String?> soundUri;
  final Value<bool> vibrate;
  final Value<bool> gradualVolume;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const AlarmsTableCompanion({
    this.id = const Value.absent(),
    this.hour = const Value.absent(),
    this.minute = const Value.absent(),
    this.label = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.repeatDaysBitmask = const Value.absent(),
    this.soundUri = const Value.absent(),
    this.vibrate = const Value.absent(),
    this.gradualVolume = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  AlarmsTableCompanion.insert({
    this.id = const Value.absent(),
    required int hour,
    required int minute,
    this.label = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.repeatDaysBitmask = const Value.absent(),
    this.soundUri = const Value.absent(),
    this.vibrate = const Value.absent(),
    this.gradualVolume = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : hour = Value(hour),
       minute = Value(minute);
  static Insertable<AlarmsTableData> custom({
    Expression<int>? id,
    Expression<int>? hour,
    Expression<int>? minute,
    Expression<String>? label,
    Expression<bool>? isEnabled,
    Expression<int>? repeatDaysBitmask,
    Expression<String>? soundUri,
    Expression<bool>? vibrate,
    Expression<bool>? gradualVolume,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hour != null) 'hour': hour,
      if (minute != null) 'minute': minute,
      if (label != null) 'label': label,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (repeatDaysBitmask != null) 'repeat_days_bitmask': repeatDaysBitmask,
      if (soundUri != null) 'sound_uri': soundUri,
      if (vibrate != null) 'vibrate': vibrate,
      if (gradualVolume != null) 'gradual_volume': gradualVolume,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  AlarmsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? hour,
    Value<int>? minute,
    Value<String>? label,
    Value<bool>? isEnabled,
    Value<int>? repeatDaysBitmask,
    Value<String?>? soundUri,
    Value<bool>? vibrate,
    Value<bool>? gradualVolume,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return AlarmsTableCompanion(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      isEnabled: isEnabled ?? this.isEnabled,
      repeatDaysBitmask: repeatDaysBitmask ?? this.repeatDaysBitmask,
      soundUri: soundUri ?? this.soundUri,
      vibrate: vibrate ?? this.vibrate,
      gradualVolume: gradualVolume ?? this.gradualVolume,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (hour.present) {
      map['hour'] = Variable<int>(hour.value);
    }
    if (minute.present) {
      map['minute'] = Variable<int>(minute.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (repeatDaysBitmask.present) {
      map['repeat_days_bitmask'] = Variable<int>(repeatDaysBitmask.value);
    }
    if (soundUri.present) {
      map['sound_uri'] = Variable<String>(soundUri.value);
    }
    if (vibrate.present) {
      map['vibrate'] = Variable<bool>(vibrate.value);
    }
    if (gradualVolume.present) {
      map['gradual_volume'] = Variable<bool>(gradualVolume.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlarmsTableCompanion(')
          ..write('id: $id, ')
          ..write('hour: $hour, ')
          ..write('minute: $minute, ')
          ..write('label: $label, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('repeatDaysBitmask: $repeatDaysBitmask, ')
          ..write('soundUri: $soundUri, ')
          ..write('vibrate: $vibrate, ')
          ..write('gradualVolume: $gradualVolume, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $EmergencyDismissLogsTableTable extends EmergencyDismissLogsTable
    with
        TableInfo<
          $EmergencyDismissLogsTableTable,
          EmergencyDismissLogsTableData
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EmergencyDismissLogsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _alarmIdMeta = const VerificationMeta(
    'alarmId',
  );
  @override
  late final GeneratedColumn<int> alarmId = GeneratedColumn<int>(
    'alarm_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dismissedAtMeta = const VerificationMeta(
    'dismissedAt',
  );
  @override
  late final GeneratedColumn<DateTime> dismissedAt = GeneratedColumn<DateTime>(
    'dismissed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _failedAttemptsMeta = const VerificationMeta(
    'failedAttempts',
  );
  @override
  late final GeneratedColumn<int> failedAttempts = GeneratedColumn<int>(
    'failed_attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    alarmId,
    dismissedAt,
    failedAttempts,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'emergency_dismiss_logs_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<EmergencyDismissLogsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('alarm_id')) {
      context.handle(
        _alarmIdMeta,
        alarmId.isAcceptableOrUnknown(data['alarm_id']!, _alarmIdMeta),
      );
    } else if (isInserting) {
      context.missing(_alarmIdMeta);
    }
    if (data.containsKey('dismissed_at')) {
      context.handle(
        _dismissedAtMeta,
        dismissedAt.isAcceptableOrUnknown(
          data['dismissed_at']!,
          _dismissedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dismissedAtMeta);
    }
    if (data.containsKey('failed_attempts')) {
      context.handle(
        _failedAttemptsMeta,
        failedAttempts.isAcceptableOrUnknown(
          data['failed_attempts']!,
          _failedAttemptsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_failedAttemptsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EmergencyDismissLogsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EmergencyDismissLogsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      alarmId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}alarm_id'],
      )!,
      dismissedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}dismissed_at'],
      )!,
      failedAttempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_attempts'],
      )!,
    );
  }

  @override
  $EmergencyDismissLogsTableTable createAlias(String alias) {
    return $EmergencyDismissLogsTableTable(attachedDatabase, alias);
  }
}

class EmergencyDismissLogsTableData extends DataClass
    implements Insertable<EmergencyDismissLogsTableData> {
  final int id;
  final int alarmId;
  final DateTime dismissedAt;
  final int failedAttempts;
  const EmergencyDismissLogsTableData({
    required this.id,
    required this.alarmId,
    required this.dismissedAt,
    required this.failedAttempts,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['alarm_id'] = Variable<int>(alarmId);
    map['dismissed_at'] = Variable<DateTime>(dismissedAt);
    map['failed_attempts'] = Variable<int>(failedAttempts);
    return map;
  }

  EmergencyDismissLogsTableCompanion toCompanion(bool nullToAbsent) {
    return EmergencyDismissLogsTableCompanion(
      id: Value(id),
      alarmId: Value(alarmId),
      dismissedAt: Value(dismissedAt),
      failedAttempts: Value(failedAttempts),
    );
  }

  factory EmergencyDismissLogsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EmergencyDismissLogsTableData(
      id: serializer.fromJson<int>(json['id']),
      alarmId: serializer.fromJson<int>(json['alarmId']),
      dismissedAt: serializer.fromJson<DateTime>(json['dismissedAt']),
      failedAttempts: serializer.fromJson<int>(json['failedAttempts']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'alarmId': serializer.toJson<int>(alarmId),
      'dismissedAt': serializer.toJson<DateTime>(dismissedAt),
      'failedAttempts': serializer.toJson<int>(failedAttempts),
    };
  }

  EmergencyDismissLogsTableData copyWith({
    int? id,
    int? alarmId,
    DateTime? dismissedAt,
    int? failedAttempts,
  }) => EmergencyDismissLogsTableData(
    id: id ?? this.id,
    alarmId: alarmId ?? this.alarmId,
    dismissedAt: dismissedAt ?? this.dismissedAt,
    failedAttempts: failedAttempts ?? this.failedAttempts,
  );
  EmergencyDismissLogsTableData copyWithCompanion(
    EmergencyDismissLogsTableCompanion data,
  ) {
    return EmergencyDismissLogsTableData(
      id: data.id.present ? data.id.value : this.id,
      alarmId: data.alarmId.present ? data.alarmId.value : this.alarmId,
      dismissedAt: data.dismissedAt.present
          ? data.dismissedAt.value
          : this.dismissedAt,
      failedAttempts: data.failedAttempts.present
          ? data.failedAttempts.value
          : this.failedAttempts,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EmergencyDismissLogsTableData(')
          ..write('id: $id, ')
          ..write('alarmId: $alarmId, ')
          ..write('dismissedAt: $dismissedAt, ')
          ..write('failedAttempts: $failedAttempts')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, alarmId, dismissedAt, failedAttempts);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EmergencyDismissLogsTableData &&
          other.id == this.id &&
          other.alarmId == this.alarmId &&
          other.dismissedAt == this.dismissedAt &&
          other.failedAttempts == this.failedAttempts);
}

class EmergencyDismissLogsTableCompanion
    extends UpdateCompanion<EmergencyDismissLogsTableData> {
  final Value<int> id;
  final Value<int> alarmId;
  final Value<DateTime> dismissedAt;
  final Value<int> failedAttempts;
  const EmergencyDismissLogsTableCompanion({
    this.id = const Value.absent(),
    this.alarmId = const Value.absent(),
    this.dismissedAt = const Value.absent(),
    this.failedAttempts = const Value.absent(),
  });
  EmergencyDismissLogsTableCompanion.insert({
    this.id = const Value.absent(),
    required int alarmId,
    required DateTime dismissedAt,
    required int failedAttempts,
  }) : alarmId = Value(alarmId),
       dismissedAt = Value(dismissedAt),
       failedAttempts = Value(failedAttempts);
  static Insertable<EmergencyDismissLogsTableData> custom({
    Expression<int>? id,
    Expression<int>? alarmId,
    Expression<DateTime>? dismissedAt,
    Expression<int>? failedAttempts,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (alarmId != null) 'alarm_id': alarmId,
      if (dismissedAt != null) 'dismissed_at': dismissedAt,
      if (failedAttempts != null) 'failed_attempts': failedAttempts,
    });
  }

  EmergencyDismissLogsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? alarmId,
    Value<DateTime>? dismissedAt,
    Value<int>? failedAttempts,
  }) {
    return EmergencyDismissLogsTableCompanion(
      id: id ?? this.id,
      alarmId: alarmId ?? this.alarmId,
      dismissedAt: dismissedAt ?? this.dismissedAt,
      failedAttempts: failedAttempts ?? this.failedAttempts,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (alarmId.present) {
      map['alarm_id'] = Variable<int>(alarmId.value);
    }
    if (dismissedAt.present) {
      map['dismissed_at'] = Variable<DateTime>(dismissedAt.value);
    }
    if (failedAttempts.present) {
      map['failed_attempts'] = Variable<int>(failedAttempts.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EmergencyDismissLogsTableCompanion(')
          ..write('id: $id, ')
          ..write('alarmId: $alarmId, ')
          ..write('dismissedAt: $dismissedAt, ')
          ..write('failedAttempts: $failedAttempts')
          ..write(')'))
        .toString();
  }
}

abstract class _$AlarmDatabase extends GeneratedDatabase {
  _$AlarmDatabase(QueryExecutor e) : super(e);
  $AlarmDatabaseManager get managers => $AlarmDatabaseManager(this);
  late final $AlarmsTableTable alarmsTable = $AlarmsTableTable(this);
  late final $EmergencyDismissLogsTableTable emergencyDismissLogsTable =
      $EmergencyDismissLogsTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    alarmsTable,
    emergencyDismissLogsTable,
  ];
}

typedef $$AlarmsTableTableCreateCompanionBuilder =
    AlarmsTableCompanion Function({
      Value<int> id,
      required int hour,
      required int minute,
      Value<String> label,
      Value<bool> isEnabled,
      Value<int> repeatDaysBitmask,
      Value<String?> soundUri,
      Value<bool> vibrate,
      Value<bool> gradualVolume,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });
typedef $$AlarmsTableTableUpdateCompanionBuilder =
    AlarmsTableCompanion Function({
      Value<int> id,
      Value<int> hour,
      Value<int> minute,
      Value<String> label,
      Value<bool> isEnabled,
      Value<int> repeatDaysBitmask,
      Value<String?> soundUri,
      Value<bool> vibrate,
      Value<bool> gradualVolume,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

class $$AlarmsTableTableFilterComposer
    extends Composer<_$AlarmDatabase, $AlarmsTableTable> {
  $$AlarmsTableTableFilterComposer({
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

  ColumnFilters<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minute => $composableBuilder(
    column: $table.minute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get repeatDaysBitmask => $composableBuilder(
    column: $table.repeatDaysBitmask,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get soundUri => $composableBuilder(
    column: $table.soundUri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get vibrate => $composableBuilder(
    column: $table.vibrate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get gradualVolume => $composableBuilder(
    column: $table.gradualVolume,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AlarmsTableTableOrderingComposer
    extends Composer<_$AlarmDatabase, $AlarmsTableTable> {
  $$AlarmsTableTableOrderingComposer({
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

  ColumnOrderings<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minute => $composableBuilder(
    column: $table.minute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get repeatDaysBitmask => $composableBuilder(
    column: $table.repeatDaysBitmask,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get soundUri => $composableBuilder(
    column: $table.soundUri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get vibrate => $composableBuilder(
    column: $table.vibrate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get gradualVolume => $composableBuilder(
    column: $table.gradualVolume,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AlarmsTableTableAnnotationComposer
    extends Composer<_$AlarmDatabase, $AlarmsTableTable> {
  $$AlarmsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get hour =>
      $composableBuilder(column: $table.hour, builder: (column) => column);

  GeneratedColumn<int> get minute =>
      $composableBuilder(column: $table.minute, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<int> get repeatDaysBitmask => $composableBuilder(
    column: $table.repeatDaysBitmask,
    builder: (column) => column,
  );

  GeneratedColumn<String> get soundUri =>
      $composableBuilder(column: $table.soundUri, builder: (column) => column);

  GeneratedColumn<bool> get vibrate =>
      $composableBuilder(column: $table.vibrate, builder: (column) => column);

  GeneratedColumn<bool> get gradualVolume => $composableBuilder(
    column: $table.gradualVolume,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AlarmsTableTableTableManager
    extends
        RootTableManager<
          _$AlarmDatabase,
          $AlarmsTableTable,
          AlarmsTableData,
          $$AlarmsTableTableFilterComposer,
          $$AlarmsTableTableOrderingComposer,
          $$AlarmsTableTableAnnotationComposer,
          $$AlarmsTableTableCreateCompanionBuilder,
          $$AlarmsTableTableUpdateCompanionBuilder,
          (
            AlarmsTableData,
            BaseReferences<_$AlarmDatabase, $AlarmsTableTable, AlarmsTableData>,
          ),
          AlarmsTableData,
          PrefetchHooks Function()
        > {
  $$AlarmsTableTableTableManager(_$AlarmDatabase db, $AlarmsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlarmsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlarmsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlarmsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> hour = const Value.absent(),
                Value<int> minute = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<int> repeatDaysBitmask = const Value.absent(),
                Value<String?> soundUri = const Value.absent(),
                Value<bool> vibrate = const Value.absent(),
                Value<bool> gradualVolume = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => AlarmsTableCompanion(
                id: id,
                hour: hour,
                minute: minute,
                label: label,
                isEnabled: isEnabled,
                repeatDaysBitmask: repeatDaysBitmask,
                soundUri: soundUri,
                vibrate: vibrate,
                gradualVolume: gradualVolume,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int hour,
                required int minute,
                Value<String> label = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<int> repeatDaysBitmask = const Value.absent(),
                Value<String?> soundUri = const Value.absent(),
                Value<bool> vibrate = const Value.absent(),
                Value<bool> gradualVolume = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => AlarmsTableCompanion.insert(
                id: id,
                hour: hour,
                minute: minute,
                label: label,
                isEnabled: isEnabled,
                repeatDaysBitmask: repeatDaysBitmask,
                soundUri: soundUri,
                vibrate: vibrate,
                gradualVolume: gradualVolume,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AlarmsTableTable, AlarmsTableData>(table),
                  BaseReferences<
                    _$AlarmDatabase,
                    $AlarmsTableTable,
                    AlarmsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AlarmsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AlarmDatabase,
      $AlarmsTableTable,
      AlarmsTableData,
      $$AlarmsTableTableFilterComposer,
      $$AlarmsTableTableOrderingComposer,
      $$AlarmsTableTableAnnotationComposer,
      $$AlarmsTableTableCreateCompanionBuilder,
      $$AlarmsTableTableUpdateCompanionBuilder,
      (
        AlarmsTableData,
        BaseReferences<_$AlarmDatabase, $AlarmsTableTable, AlarmsTableData>,
      ),
      AlarmsTableData,
      PrefetchHooks Function()
    >;
typedef $$EmergencyDismissLogsTableTableCreateCompanionBuilder =
    EmergencyDismissLogsTableCompanion Function({
      Value<int> id,
      required int alarmId,
      required DateTime dismissedAt,
      required int failedAttempts,
    });
typedef $$EmergencyDismissLogsTableTableUpdateCompanionBuilder =
    EmergencyDismissLogsTableCompanion Function({
      Value<int> id,
      Value<int> alarmId,
      Value<DateTime> dismissedAt,
      Value<int> failedAttempts,
    });

class $$EmergencyDismissLogsTableTableFilterComposer
    extends Composer<_$AlarmDatabase, $EmergencyDismissLogsTableTable> {
  $$EmergencyDismissLogsTableTableFilterComposer({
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

  ColumnFilters<int> get alarmId => $composableBuilder(
    column: $table.alarmId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failedAttempts => $composableBuilder(
    column: $table.failedAttempts,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EmergencyDismissLogsTableTableOrderingComposer
    extends Composer<_$AlarmDatabase, $EmergencyDismissLogsTableTable> {
  $$EmergencyDismissLogsTableTableOrderingComposer({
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

  ColumnOrderings<int> get alarmId => $composableBuilder(
    column: $table.alarmId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failedAttempts => $composableBuilder(
    column: $table.failedAttempts,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EmergencyDismissLogsTableTableAnnotationComposer
    extends Composer<_$AlarmDatabase, $EmergencyDismissLogsTableTable> {
  $$EmergencyDismissLogsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get alarmId =>
      $composableBuilder(column: $table.alarmId, builder: (column) => column);

  GeneratedColumn<DateTime> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get failedAttempts => $composableBuilder(
    column: $table.failedAttempts,
    builder: (column) => column,
  );
}

class $$EmergencyDismissLogsTableTableTableManager
    extends
        RootTableManager<
          _$AlarmDatabase,
          $EmergencyDismissLogsTableTable,
          EmergencyDismissLogsTableData,
          $$EmergencyDismissLogsTableTableFilterComposer,
          $$EmergencyDismissLogsTableTableOrderingComposer,
          $$EmergencyDismissLogsTableTableAnnotationComposer,
          $$EmergencyDismissLogsTableTableCreateCompanionBuilder,
          $$EmergencyDismissLogsTableTableUpdateCompanionBuilder,
          (
            EmergencyDismissLogsTableData,
            BaseReferences<
              _$AlarmDatabase,
              $EmergencyDismissLogsTableTable,
              EmergencyDismissLogsTableData
            >,
          ),
          EmergencyDismissLogsTableData,
          PrefetchHooks Function()
        > {
  $$EmergencyDismissLogsTableTableTableManager(
    _$AlarmDatabase db,
    $EmergencyDismissLogsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EmergencyDismissLogsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$EmergencyDismissLogsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$EmergencyDismissLogsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> alarmId = const Value.absent(),
                Value<DateTime> dismissedAt = const Value.absent(),
                Value<int> failedAttempts = const Value.absent(),
              }) => EmergencyDismissLogsTableCompanion(
                id: id,
                alarmId: alarmId,
                dismissedAt: dismissedAt,
                failedAttempts: failedAttempts,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int alarmId,
                required DateTime dismissedAt,
                required int failedAttempts,
              }) => EmergencyDismissLogsTableCompanion.insert(
                id: id,
                alarmId: alarmId,
                dismissedAt: dismissedAt,
                failedAttempts: failedAttempts,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $EmergencyDismissLogsTableTable,
                    EmergencyDismissLogsTableData
                  >(table),
                  BaseReferences<
                    _$AlarmDatabase,
                    $EmergencyDismissLogsTableTable,
                    EmergencyDismissLogsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EmergencyDismissLogsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AlarmDatabase,
      $EmergencyDismissLogsTableTable,
      EmergencyDismissLogsTableData,
      $$EmergencyDismissLogsTableTableFilterComposer,
      $$EmergencyDismissLogsTableTableOrderingComposer,
      $$EmergencyDismissLogsTableTableAnnotationComposer,
      $$EmergencyDismissLogsTableTableCreateCompanionBuilder,
      $$EmergencyDismissLogsTableTableUpdateCompanionBuilder,
      (
        EmergencyDismissLogsTableData,
        BaseReferences<
          _$AlarmDatabase,
          $EmergencyDismissLogsTableTable,
          EmergencyDismissLogsTableData
        >,
      ),
      EmergencyDismissLogsTableData,
      PrefetchHooks Function()
    >;

class $AlarmDatabaseManager {
  final _$AlarmDatabase _db;
  $AlarmDatabaseManager(this._db);
  $$AlarmsTableTableTableManager get alarmsTable =>
      $$AlarmsTableTableTableManager(_db, _db.alarmsTable);
  $$EmergencyDismissLogsTableTableTableManager get emergencyDismissLogsTable =>
      $$EmergencyDismissLogsTableTableTableManager(
        _db,
        _db.emergencyDismissLogsTable,
      );
}
