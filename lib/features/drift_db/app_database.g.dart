// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $EntriesTableTable extends EntriesTable
    with TableInfo<$EntriesTableTable, EntriesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntriesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentIdMeta = const VerificationMeta(
    'contentId',
  );
  @override
  late final GeneratedColumn<int> contentId = GeneratedColumn<int>(
    'contentId',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mimeType',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rotationDegreesMeta = const VerificationMeta(
    'rotationDegrees',
  );
  @override
  late final GeneratedColumn<int> rotationDegrees = GeneratedColumn<int>(
    'rotationDegrees',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'sizeBytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _dateAddedSecsMeta = const VerificationMeta(
    'dateAddedSecs',
  );
  @override
  late final GeneratedColumn<int> dateAddedSecs = GeneratedColumn<int>(
    'dateAddedSecs',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateModifiedMillisMeta =
      const VerificationMeta('dateModifiedMillis');
  @override
  late final GeneratedColumn<int> dateModifiedMillis = GeneratedColumn<int>(
    'dateModifiedMillis',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceDateTakenMillisMeta =
      const VerificationMeta('sourceDateTakenMillis');
  @override
  late final GeneratedColumn<int> sourceDateTakenMillis = GeneratedColumn<int>(
    'sourceDateTakenMillis',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMillisMeta = const VerificationMeta(
    'durationMillis',
  );
  @override
  late final GeneratedColumn<int> durationMillis = GeneratedColumn<int>(
    'durationMillis',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trashedMeta = const VerificationMeta(
    'trashed',
  );
  @override
  late final GeneratedColumn<int> trashed = GeneratedColumn<int>(
    'trashed',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<int> origin = GeneratedColumn<int>(
    'origin',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _directoryMeta = const VerificationMeta(
    'directory',
  );
  @override
  late final GeneratedColumn<String> directory = GeneratedColumn<String>(
    'directory',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseNameMeta = const VerificationMeta(
    'baseName',
  );
  @override
  late final GeneratedColumn<String> baseName = GeneratedColumn<String>(
    'baseName',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stackKeyMeta = const VerificationMeta(
    'stackKey',
  );
  @override
  late final GeneratedColumn<String> stackKey = GeneratedColumn<String>(
    'stackKey',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stackTileIdMeta = const VerificationMeta(
    'stackTileId',
  );
  @override
  late final GeneratedColumn<int> stackTileId = GeneratedColumn<int>(
    'stackTileId',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    contentId,
    uri,
    path,
    mimeType,
    width,
    height,
    rotationDegrees,
    sizeBytes,
    title,
    dateAddedSecs,
    dateModifiedMillis,
    sourceDateTakenMillis,
    durationMillis,
    trashed,
    origin,
    directory,
    baseName,
    stackKey,
    stackTileId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entry';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntriesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('contentId')) {
      context.handle(
        _contentIdMeta,
        contentId.isAcceptableOrUnknown(data['contentId']!, _contentIdMeta),
      );
    }
    if (data.containsKey('uri')) {
      context.handle(
        _uriMeta,
        uri.isAcceptableOrUnknown(data['uri']!, _uriMeta),
      );
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('mimeType')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mimeType']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('rotationDegrees')) {
      context.handle(
        _rotationDegreesMeta,
        rotationDegrees.isAcceptableOrUnknown(
          data['rotationDegrees']!,
          _rotationDegreesMeta,
        ),
      );
    }
    if (data.containsKey('sizeBytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['sizeBytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('dateAddedSecs')) {
      context.handle(
        _dateAddedSecsMeta,
        dateAddedSecs.isAcceptableOrUnknown(
          data['dateAddedSecs']!,
          _dateAddedSecsMeta,
        ),
      );
    }
    if (data.containsKey('dateModifiedMillis')) {
      context.handle(
        _dateModifiedMillisMeta,
        dateModifiedMillis.isAcceptableOrUnknown(
          data['dateModifiedMillis']!,
          _dateModifiedMillisMeta,
        ),
      );
    }
    if (data.containsKey('sourceDateTakenMillis')) {
      context.handle(
        _sourceDateTakenMillisMeta,
        sourceDateTakenMillis.isAcceptableOrUnknown(
          data['sourceDateTakenMillis']!,
          _sourceDateTakenMillisMeta,
        ),
      );
    }
    if (data.containsKey('durationMillis')) {
      context.handle(
        _durationMillisMeta,
        durationMillis.isAcceptableOrUnknown(
          data['durationMillis']!,
          _durationMillisMeta,
        ),
      );
    }
    if (data.containsKey('trashed')) {
      context.handle(
        _trashedMeta,
        trashed.isAcceptableOrUnknown(data['trashed']!, _trashedMeta),
      );
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    }
    if (data.containsKey('directory')) {
      context.handle(
        _directoryMeta,
        directory.isAcceptableOrUnknown(data['directory']!, _directoryMeta),
      );
    }
    if (data.containsKey('baseName')) {
      context.handle(
        _baseNameMeta,
        baseName.isAcceptableOrUnknown(data['baseName']!, _baseNameMeta),
      );
    }
    if (data.containsKey('stackKey')) {
      context.handle(
        _stackKeyMeta,
        stackKey.isAcceptableOrUnknown(data['stackKey']!, _stackKeyMeta),
      );
    }
    if (data.containsKey('stackTileId')) {
      context.handle(
        _stackTileIdMeta,
        stackTileId.isAcceptableOrUnknown(
          data['stackTileId']!,
          _stackTileIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EntriesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntriesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      contentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}contentId'],
      ),
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      ),
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      ),
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mimeType'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      rotationDegrees: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rotationDegrees'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sizeBytes'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      dateAddedSecs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dateAddedSecs'],
      ),
      dateModifiedMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dateModifiedMillis'],
      ),
      sourceDateTakenMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sourceDateTakenMillis'],
      ),
      durationMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}durationMillis'],
      ),
      trashed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trashed'],
      ),
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}origin'],
      ),
      directory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}directory'],
      ),
      baseName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}baseName'],
      ),
      stackKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stackKey'],
      ),
      stackTileId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stackTileId'],
      ),
    );
  }

  @override
  $EntriesTableTable createAlias(String alias) {
    return $EntriesTableTable(attachedDatabase, alias);
  }
}

class EntriesTableData extends DataClass
    implements Insertable<EntriesTableData> {
  final int id;
  final int? contentId;
  final String? uri;
  final String? path;
  final String? mimeType;
  final int? width;
  final int? height;
  final int? rotationDegrees;
  final int? sizeBytes;
  final String? title;
  final int? dateAddedSecs;
  final int? dateModifiedMillis;
  final int? sourceDateTakenMillis;
  final int? durationMillis;
  final int? trashed;
  final int? origin;

  /// Raw single-level parent directory (`dirname(path)`), maintained by the
  /// entries domain on every write and backfilled by `MigrationV3`.
  ///
  /// Powers indexed album grouping and single-level directory filters without
  /// scanning paths. Display names still resolve through `entryDirRepo`, which
  /// may disambiguate case variants against the filesystem.
  final String? directory;

  /// Raw `basenameWithoutExtension(path)`, maintained by the entries domain on
  /// every write and backfilled by `MigrationV4`.
  ///
  /// Gives the title search and the stack keys a SQL-visible file name: SQLite
  /// has no reverse `instr`, so neither the base name nor the extension can be
  /// derived from `path` inside a query.
  final String? baseName;

  /// Burst group key (`'<directory>/<burst key>'`), or NULL when no configured
  /// pattern matches the entry's name. Maintained on every write.
  final String? stackKey;

  /// The row a stack member hides behind, or NULL when the row shows itself
  /// (the tile of its group, a row in no group, or a group with no single tile).
  ///
  /// Materialized because which member shows is a group-level decision (and, for
  /// bursts, needs a natural name order SQLite cannot express). The paged view
  /// hides a member only while its tile is in the same scope, so it tests
  /// `stackTileId IS NULL OR stackTileId IN (<tile ids the predicate admits>)`.
  final int? stackTileId;
  const EntriesTableData({
    required this.id,
    this.contentId,
    this.uri,
    this.path,
    this.mimeType,
    this.width,
    this.height,
    this.rotationDegrees,
    this.sizeBytes,
    this.title,
    this.dateAddedSecs,
    this.dateModifiedMillis,
    this.sourceDateTakenMillis,
    this.durationMillis,
    this.trashed,
    this.origin,
    this.directory,
    this.baseName,
    this.stackKey,
    this.stackTileId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || contentId != null) {
      map['contentId'] = Variable<int>(contentId);
    }
    if (!nullToAbsent || uri != null) {
      map['uri'] = Variable<String>(uri);
    }
    if (!nullToAbsent || path != null) {
      map['path'] = Variable<String>(path);
    }
    if (!nullToAbsent || mimeType != null) {
      map['mimeType'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || rotationDegrees != null) {
      map['rotationDegrees'] = Variable<int>(rotationDegrees);
    }
    if (!nullToAbsent || sizeBytes != null) {
      map['sizeBytes'] = Variable<int>(sizeBytes);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || dateAddedSecs != null) {
      map['dateAddedSecs'] = Variable<int>(dateAddedSecs);
    }
    if (!nullToAbsent || dateModifiedMillis != null) {
      map['dateModifiedMillis'] = Variable<int>(dateModifiedMillis);
    }
    if (!nullToAbsent || sourceDateTakenMillis != null) {
      map['sourceDateTakenMillis'] = Variable<int>(sourceDateTakenMillis);
    }
    if (!nullToAbsent || durationMillis != null) {
      map['durationMillis'] = Variable<int>(durationMillis);
    }
    if (!nullToAbsent || trashed != null) {
      map['trashed'] = Variable<int>(trashed);
    }
    if (!nullToAbsent || origin != null) {
      map['origin'] = Variable<int>(origin);
    }
    if (!nullToAbsent || directory != null) {
      map['directory'] = Variable<String>(directory);
    }
    if (!nullToAbsent || baseName != null) {
      map['baseName'] = Variable<String>(baseName);
    }
    if (!nullToAbsent || stackKey != null) {
      map['stackKey'] = Variable<String>(stackKey);
    }
    if (!nullToAbsent || stackTileId != null) {
      map['stackTileId'] = Variable<int>(stackTileId);
    }
    return map;
  }

  EntriesTableCompanion toCompanion(bool nullToAbsent) {
    return EntriesTableCompanion(
      id: Value(id),
      contentId: contentId == null && nullToAbsent
          ? const Value.absent()
          : Value(contentId),
      uri: uri == null && nullToAbsent ? const Value.absent() : Value(uri),
      path: path == null && nullToAbsent ? const Value.absent() : Value(path),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      rotationDegrees: rotationDegrees == null && nullToAbsent
          ? const Value.absent()
          : Value(rotationDegrees),
      sizeBytes: sizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeBytes),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      dateAddedSecs: dateAddedSecs == null && nullToAbsent
          ? const Value.absent()
          : Value(dateAddedSecs),
      dateModifiedMillis: dateModifiedMillis == null && nullToAbsent
          ? const Value.absent()
          : Value(dateModifiedMillis),
      sourceDateTakenMillis: sourceDateTakenMillis == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceDateTakenMillis),
      durationMillis: durationMillis == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMillis),
      trashed: trashed == null && nullToAbsent
          ? const Value.absent()
          : Value(trashed),
      origin: origin == null && nullToAbsent
          ? const Value.absent()
          : Value(origin),
      directory: directory == null && nullToAbsent
          ? const Value.absent()
          : Value(directory),
      baseName: baseName == null && nullToAbsent
          ? const Value.absent()
          : Value(baseName),
      stackKey: stackKey == null && nullToAbsent
          ? const Value.absent()
          : Value(stackKey),
      stackTileId: stackTileId == null && nullToAbsent
          ? const Value.absent()
          : Value(stackTileId),
    );
  }

  factory EntriesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntriesTableData(
      id: serializer.fromJson<int>(json['id']),
      contentId: serializer.fromJson<int?>(json['contentId']),
      uri: serializer.fromJson<String?>(json['uri']),
      path: serializer.fromJson<String?>(json['path']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      rotationDegrees: serializer.fromJson<int?>(json['rotationDegrees']),
      sizeBytes: serializer.fromJson<int?>(json['sizeBytes']),
      title: serializer.fromJson<String?>(json['title']),
      dateAddedSecs: serializer.fromJson<int?>(json['dateAddedSecs']),
      dateModifiedMillis: serializer.fromJson<int?>(json['dateModifiedMillis']),
      sourceDateTakenMillis: serializer.fromJson<int?>(
        json['sourceDateTakenMillis'],
      ),
      durationMillis: serializer.fromJson<int?>(json['durationMillis']),
      trashed: serializer.fromJson<int?>(json['trashed']),
      origin: serializer.fromJson<int?>(json['origin']),
      directory: serializer.fromJson<String?>(json['directory']),
      baseName: serializer.fromJson<String?>(json['baseName']),
      stackKey: serializer.fromJson<String?>(json['stackKey']),
      stackTileId: serializer.fromJson<int?>(json['stackTileId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'contentId': serializer.toJson<int?>(contentId),
      'uri': serializer.toJson<String?>(uri),
      'path': serializer.toJson<String?>(path),
      'mimeType': serializer.toJson<String?>(mimeType),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'rotationDegrees': serializer.toJson<int?>(rotationDegrees),
      'sizeBytes': serializer.toJson<int?>(sizeBytes),
      'title': serializer.toJson<String?>(title),
      'dateAddedSecs': serializer.toJson<int?>(dateAddedSecs),
      'dateModifiedMillis': serializer.toJson<int?>(dateModifiedMillis),
      'sourceDateTakenMillis': serializer.toJson<int?>(sourceDateTakenMillis),
      'durationMillis': serializer.toJson<int?>(durationMillis),
      'trashed': serializer.toJson<int?>(trashed),
      'origin': serializer.toJson<int?>(origin),
      'directory': serializer.toJson<String?>(directory),
      'baseName': serializer.toJson<String?>(baseName),
      'stackKey': serializer.toJson<String?>(stackKey),
      'stackTileId': serializer.toJson<int?>(stackTileId),
    };
  }

  EntriesTableData copyWith({
    int? id,
    Value<int?> contentId = const Value.absent(),
    Value<String?> uri = const Value.absent(),
    Value<String?> path = const Value.absent(),
    Value<String?> mimeType = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> rotationDegrees = const Value.absent(),
    Value<int?> sizeBytes = const Value.absent(),
    Value<String?> title = const Value.absent(),
    Value<int?> dateAddedSecs = const Value.absent(),
    Value<int?> dateModifiedMillis = const Value.absent(),
    Value<int?> sourceDateTakenMillis = const Value.absent(),
    Value<int?> durationMillis = const Value.absent(),
    Value<int?> trashed = const Value.absent(),
    Value<int?> origin = const Value.absent(),
    Value<String?> directory = const Value.absent(),
    Value<String?> baseName = const Value.absent(),
    Value<String?> stackKey = const Value.absent(),
    Value<int?> stackTileId = const Value.absent(),
  }) => EntriesTableData(
    id: id ?? this.id,
    contentId: contentId.present ? contentId.value : this.contentId,
    uri: uri.present ? uri.value : this.uri,
    path: path.present ? path.value : this.path,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    rotationDegrees: rotationDegrees.present
        ? rotationDegrees.value
        : this.rotationDegrees,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
    title: title.present ? title.value : this.title,
    dateAddedSecs: dateAddedSecs.present
        ? dateAddedSecs.value
        : this.dateAddedSecs,
    dateModifiedMillis: dateModifiedMillis.present
        ? dateModifiedMillis.value
        : this.dateModifiedMillis,
    sourceDateTakenMillis: sourceDateTakenMillis.present
        ? sourceDateTakenMillis.value
        : this.sourceDateTakenMillis,
    durationMillis: durationMillis.present
        ? durationMillis.value
        : this.durationMillis,
    trashed: trashed.present ? trashed.value : this.trashed,
    origin: origin.present ? origin.value : this.origin,
    directory: directory.present ? directory.value : this.directory,
    baseName: baseName.present ? baseName.value : this.baseName,
    stackKey: stackKey.present ? stackKey.value : this.stackKey,
    stackTileId: stackTileId.present ? stackTileId.value : this.stackTileId,
  );
  EntriesTableData copyWithCompanion(EntriesTableCompanion data) {
    return EntriesTableData(
      id: data.id.present ? data.id.value : this.id,
      contentId: data.contentId.present ? data.contentId.value : this.contentId,
      uri: data.uri.present ? data.uri.value : this.uri,
      path: data.path.present ? data.path.value : this.path,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      rotationDegrees: data.rotationDegrees.present
          ? data.rotationDegrees.value
          : this.rotationDegrees,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      title: data.title.present ? data.title.value : this.title,
      dateAddedSecs: data.dateAddedSecs.present
          ? data.dateAddedSecs.value
          : this.dateAddedSecs,
      dateModifiedMillis: data.dateModifiedMillis.present
          ? data.dateModifiedMillis.value
          : this.dateModifiedMillis,
      sourceDateTakenMillis: data.sourceDateTakenMillis.present
          ? data.sourceDateTakenMillis.value
          : this.sourceDateTakenMillis,
      durationMillis: data.durationMillis.present
          ? data.durationMillis.value
          : this.durationMillis,
      trashed: data.trashed.present ? data.trashed.value : this.trashed,
      origin: data.origin.present ? data.origin.value : this.origin,
      directory: data.directory.present ? data.directory.value : this.directory,
      baseName: data.baseName.present ? data.baseName.value : this.baseName,
      stackKey: data.stackKey.present ? data.stackKey.value : this.stackKey,
      stackTileId: data.stackTileId.present
          ? data.stackTileId.value
          : this.stackTileId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntriesTableData(')
          ..write('id: $id, ')
          ..write('contentId: $contentId, ')
          ..write('uri: $uri, ')
          ..write('path: $path, ')
          ..write('mimeType: $mimeType, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('rotationDegrees: $rotationDegrees, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('title: $title, ')
          ..write('dateAddedSecs: $dateAddedSecs, ')
          ..write('dateModifiedMillis: $dateModifiedMillis, ')
          ..write('sourceDateTakenMillis: $sourceDateTakenMillis, ')
          ..write('durationMillis: $durationMillis, ')
          ..write('trashed: $trashed, ')
          ..write('origin: $origin, ')
          ..write('directory: $directory, ')
          ..write('baseName: $baseName, ')
          ..write('stackKey: $stackKey, ')
          ..write('stackTileId: $stackTileId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    contentId,
    uri,
    path,
    mimeType,
    width,
    height,
    rotationDegrees,
    sizeBytes,
    title,
    dateAddedSecs,
    dateModifiedMillis,
    sourceDateTakenMillis,
    durationMillis,
    trashed,
    origin,
    directory,
    baseName,
    stackKey,
    stackTileId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntriesTableData &&
          other.id == this.id &&
          other.contentId == this.contentId &&
          other.uri == this.uri &&
          other.path == this.path &&
          other.mimeType == this.mimeType &&
          other.width == this.width &&
          other.height == this.height &&
          other.rotationDegrees == this.rotationDegrees &&
          other.sizeBytes == this.sizeBytes &&
          other.title == this.title &&
          other.dateAddedSecs == this.dateAddedSecs &&
          other.dateModifiedMillis == this.dateModifiedMillis &&
          other.sourceDateTakenMillis == this.sourceDateTakenMillis &&
          other.durationMillis == this.durationMillis &&
          other.trashed == this.trashed &&
          other.origin == this.origin &&
          other.directory == this.directory &&
          other.baseName == this.baseName &&
          other.stackKey == this.stackKey &&
          other.stackTileId == this.stackTileId);
}

class EntriesTableCompanion extends UpdateCompanion<EntriesTableData> {
  final Value<int> id;
  final Value<int?> contentId;
  final Value<String?> uri;
  final Value<String?> path;
  final Value<String?> mimeType;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> rotationDegrees;
  final Value<int?> sizeBytes;
  final Value<String?> title;
  final Value<int?> dateAddedSecs;
  final Value<int?> dateModifiedMillis;
  final Value<int?> sourceDateTakenMillis;
  final Value<int?> durationMillis;
  final Value<int?> trashed;
  final Value<int?> origin;
  final Value<String?> directory;
  final Value<String?> baseName;
  final Value<String?> stackKey;
  final Value<int?> stackTileId;
  const EntriesTableCompanion({
    this.id = const Value.absent(),
    this.contentId = const Value.absent(),
    this.uri = const Value.absent(),
    this.path = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.rotationDegrees = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.title = const Value.absent(),
    this.dateAddedSecs = const Value.absent(),
    this.dateModifiedMillis = const Value.absent(),
    this.sourceDateTakenMillis = const Value.absent(),
    this.durationMillis = const Value.absent(),
    this.trashed = const Value.absent(),
    this.origin = const Value.absent(),
    this.directory = const Value.absent(),
    this.baseName = const Value.absent(),
    this.stackKey = const Value.absent(),
    this.stackTileId = const Value.absent(),
  });
  EntriesTableCompanion.insert({
    this.id = const Value.absent(),
    this.contentId = const Value.absent(),
    this.uri = const Value.absent(),
    this.path = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.rotationDegrees = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.title = const Value.absent(),
    this.dateAddedSecs = const Value.absent(),
    this.dateModifiedMillis = const Value.absent(),
    this.sourceDateTakenMillis = const Value.absent(),
    this.durationMillis = const Value.absent(),
    this.trashed = const Value.absent(),
    this.origin = const Value.absent(),
    this.directory = const Value.absent(),
    this.baseName = const Value.absent(),
    this.stackKey = const Value.absent(),
    this.stackTileId = const Value.absent(),
  });
  static Insertable<EntriesTableData> custom({
    Expression<int>? id,
    Expression<int>? contentId,
    Expression<String>? uri,
    Expression<String>? path,
    Expression<String>? mimeType,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? rotationDegrees,
    Expression<int>? sizeBytes,
    Expression<String>? title,
    Expression<int>? dateAddedSecs,
    Expression<int>? dateModifiedMillis,
    Expression<int>? sourceDateTakenMillis,
    Expression<int>? durationMillis,
    Expression<int>? trashed,
    Expression<int>? origin,
    Expression<String>? directory,
    Expression<String>? baseName,
    Expression<String>? stackKey,
    Expression<int>? stackTileId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (contentId != null) 'contentId': contentId,
      if (uri != null) 'uri': uri,
      if (path != null) 'path': path,
      if (mimeType != null) 'mimeType': mimeType,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (rotationDegrees != null) 'rotationDegrees': rotationDegrees,
      if (sizeBytes != null) 'sizeBytes': sizeBytes,
      if (title != null) 'title': title,
      if (dateAddedSecs != null) 'dateAddedSecs': dateAddedSecs,
      if (dateModifiedMillis != null) 'dateModifiedMillis': dateModifiedMillis,
      if (sourceDateTakenMillis != null)
        'sourceDateTakenMillis': sourceDateTakenMillis,
      if (durationMillis != null) 'durationMillis': durationMillis,
      if (trashed != null) 'trashed': trashed,
      if (origin != null) 'origin': origin,
      if (directory != null) 'directory': directory,
      if (baseName != null) 'baseName': baseName,
      if (stackKey != null) 'stackKey': stackKey,
      if (stackTileId != null) 'stackTileId': stackTileId,
    });
  }

  EntriesTableCompanion copyWith({
    Value<int>? id,
    Value<int?>? contentId,
    Value<String?>? uri,
    Value<String?>? path,
    Value<String?>? mimeType,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? rotationDegrees,
    Value<int?>? sizeBytes,
    Value<String?>? title,
    Value<int?>? dateAddedSecs,
    Value<int?>? dateModifiedMillis,
    Value<int?>? sourceDateTakenMillis,
    Value<int?>? durationMillis,
    Value<int?>? trashed,
    Value<int?>? origin,
    Value<String?>? directory,
    Value<String?>? baseName,
    Value<String?>? stackKey,
    Value<int?>? stackTileId,
  }) {
    return EntriesTableCompanion(
      id: id ?? this.id,
      contentId: contentId ?? this.contentId,
      uri: uri ?? this.uri,
      path: path ?? this.path,
      mimeType: mimeType ?? this.mimeType,
      width: width ?? this.width,
      height: height ?? this.height,
      rotationDegrees: rotationDegrees ?? this.rotationDegrees,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      title: title ?? this.title,
      dateAddedSecs: dateAddedSecs ?? this.dateAddedSecs,
      dateModifiedMillis: dateModifiedMillis ?? this.dateModifiedMillis,
      sourceDateTakenMillis:
          sourceDateTakenMillis ?? this.sourceDateTakenMillis,
      durationMillis: durationMillis ?? this.durationMillis,
      trashed: trashed ?? this.trashed,
      origin: origin ?? this.origin,
      directory: directory ?? this.directory,
      baseName: baseName ?? this.baseName,
      stackKey: stackKey ?? this.stackKey,
      stackTileId: stackTileId ?? this.stackTileId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (contentId.present) {
      map['contentId'] = Variable<int>(contentId.value);
    }
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (mimeType.present) {
      map['mimeType'] = Variable<String>(mimeType.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (rotationDegrees.present) {
      map['rotationDegrees'] = Variable<int>(rotationDegrees.value);
    }
    if (sizeBytes.present) {
      map['sizeBytes'] = Variable<int>(sizeBytes.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (dateAddedSecs.present) {
      map['dateAddedSecs'] = Variable<int>(dateAddedSecs.value);
    }
    if (dateModifiedMillis.present) {
      map['dateModifiedMillis'] = Variable<int>(dateModifiedMillis.value);
    }
    if (sourceDateTakenMillis.present) {
      map['sourceDateTakenMillis'] = Variable<int>(sourceDateTakenMillis.value);
    }
    if (durationMillis.present) {
      map['durationMillis'] = Variable<int>(durationMillis.value);
    }
    if (trashed.present) {
      map['trashed'] = Variable<int>(trashed.value);
    }
    if (origin.present) {
      map['origin'] = Variable<int>(origin.value);
    }
    if (directory.present) {
      map['directory'] = Variable<String>(directory.value);
    }
    if (baseName.present) {
      map['baseName'] = Variable<String>(baseName.value);
    }
    if (stackKey.present) {
      map['stackKey'] = Variable<String>(stackKey.value);
    }
    if (stackTileId.present) {
      map['stackTileId'] = Variable<int>(stackTileId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntriesTableCompanion(')
          ..write('id: $id, ')
          ..write('contentId: $contentId, ')
          ..write('uri: $uri, ')
          ..write('path: $path, ')
          ..write('mimeType: $mimeType, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('rotationDegrees: $rotationDegrees, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('title: $title, ')
          ..write('dateAddedSecs: $dateAddedSecs, ')
          ..write('dateModifiedMillis: $dateModifiedMillis, ')
          ..write('sourceDateTakenMillis: $sourceDateTakenMillis, ')
          ..write('durationMillis: $durationMillis, ')
          ..write('trashed: $trashed, ')
          ..write('origin: $origin, ')
          ..write('directory: $directory, ')
          ..write('baseName: $baseName, ')
          ..write('stackKey: $stackKey, ')
          ..write('stackTileId: $stackTileId')
          ..write(')'))
        .toString();
  }
}

class $DateTakenTableTable extends DateTakenTable
    with TableInfo<$DateTakenTableTable, DateTakenTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DateTakenTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMillisMeta = const VerificationMeta(
    'dateMillis',
  );
  @override
  late final GeneratedColumn<int> dateMillis = GeneratedColumn<int>(
    'dateMillis',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeZoneOffsetMinutesMeta =
      const VerificationMeta('timeZoneOffsetMinutes');
  @override
  late final GeneratedColumn<int> timeZoneOffsetMinutes = GeneratedColumn<int>(
    'timeZoneOffsetMinutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, dateMillis, timeZoneOffsetMinutes];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dateTaken';
  @override
  VerificationContext validateIntegrity(
    Insertable<DateTakenTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('dateMillis')) {
      context.handle(
        _dateMillisMeta,
        dateMillis.isAcceptableOrUnknown(data['dateMillis']!, _dateMillisMeta),
      );
    }
    if (data.containsKey('timeZoneOffsetMinutes')) {
      context.handle(
        _timeZoneOffsetMinutesMeta,
        timeZoneOffsetMinutes.isAcceptableOrUnknown(
          data['timeZoneOffsetMinutes']!,
          _timeZoneOffsetMinutesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DateTakenTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DateTakenTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      dateMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dateMillis'],
      ),
      timeZoneOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timeZoneOffsetMinutes'],
      ),
    );
  }

  @override
  $DateTakenTableTable createAlias(String alias) {
    return $DateTakenTableTable(attachedDatabase, alias);
  }
}

class DateTakenTableData extends DataClass
    implements Insertable<DateTakenTableData> {
  final int id;
  final int? dateMillis;
  final int? timeZoneOffsetMinutes;
  const DateTakenTableData({
    required this.id,
    this.dateMillis,
    this.timeZoneOffsetMinutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || dateMillis != null) {
      map['dateMillis'] = Variable<int>(dateMillis);
    }
    if (!nullToAbsent || timeZoneOffsetMinutes != null) {
      map['timeZoneOffsetMinutes'] = Variable<int>(timeZoneOffsetMinutes);
    }
    return map;
  }

  DateTakenTableCompanion toCompanion(bool nullToAbsent) {
    return DateTakenTableCompanion(
      id: Value(id),
      dateMillis: dateMillis == null && nullToAbsent
          ? const Value.absent()
          : Value(dateMillis),
      timeZoneOffsetMinutes: timeZoneOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(timeZoneOffsetMinutes),
    );
  }

  factory DateTakenTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DateTakenTableData(
      id: serializer.fromJson<int>(json['id']),
      dateMillis: serializer.fromJson<int?>(json['dateMillis']),
      timeZoneOffsetMinutes: serializer.fromJson<int?>(
        json['timeZoneOffsetMinutes'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dateMillis': serializer.toJson<int?>(dateMillis),
      'timeZoneOffsetMinutes': serializer.toJson<int?>(timeZoneOffsetMinutes),
    };
  }

  DateTakenTableData copyWith({
    int? id,
    Value<int?> dateMillis = const Value.absent(),
    Value<int?> timeZoneOffsetMinutes = const Value.absent(),
  }) => DateTakenTableData(
    id: id ?? this.id,
    dateMillis: dateMillis.present ? dateMillis.value : this.dateMillis,
    timeZoneOffsetMinutes: timeZoneOffsetMinutes.present
        ? timeZoneOffsetMinutes.value
        : this.timeZoneOffsetMinutes,
  );
  DateTakenTableData copyWithCompanion(DateTakenTableCompanion data) {
    return DateTakenTableData(
      id: data.id.present ? data.id.value : this.id,
      dateMillis: data.dateMillis.present
          ? data.dateMillis.value
          : this.dateMillis,
      timeZoneOffsetMinutes: data.timeZoneOffsetMinutes.present
          ? data.timeZoneOffsetMinutes.value
          : this.timeZoneOffsetMinutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DateTakenTableData(')
          ..write('id: $id, ')
          ..write('dateMillis: $dateMillis, ')
          ..write('timeZoneOffsetMinutes: $timeZoneOffsetMinutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, dateMillis, timeZoneOffsetMinutes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DateTakenTableData &&
          other.id == this.id &&
          other.dateMillis == this.dateMillis &&
          other.timeZoneOffsetMinutes == this.timeZoneOffsetMinutes);
}

class DateTakenTableCompanion extends UpdateCompanion<DateTakenTableData> {
  final Value<int> id;
  final Value<int?> dateMillis;
  final Value<int?> timeZoneOffsetMinutes;
  const DateTakenTableCompanion({
    this.id = const Value.absent(),
    this.dateMillis = const Value.absent(),
    this.timeZoneOffsetMinutes = const Value.absent(),
  });
  DateTakenTableCompanion.insert({
    this.id = const Value.absent(),
    this.dateMillis = const Value.absent(),
    this.timeZoneOffsetMinutes = const Value.absent(),
  });
  static Insertable<DateTakenTableData> custom({
    Expression<int>? id,
    Expression<int>? dateMillis,
    Expression<int>? timeZoneOffsetMinutes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dateMillis != null) 'dateMillis': dateMillis,
      if (timeZoneOffsetMinutes != null)
        'timeZoneOffsetMinutes': timeZoneOffsetMinutes,
    });
  }

  DateTakenTableCompanion copyWith({
    Value<int>? id,
    Value<int?>? dateMillis,
    Value<int?>? timeZoneOffsetMinutes,
  }) {
    return DateTakenTableCompanion(
      id: id ?? this.id,
      dateMillis: dateMillis ?? this.dateMillis,
      timeZoneOffsetMinutes:
          timeZoneOffsetMinutes ?? this.timeZoneOffsetMinutes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dateMillis.present) {
      map['dateMillis'] = Variable<int>(dateMillis.value);
    }
    if (timeZoneOffsetMinutes.present) {
      map['timeZoneOffsetMinutes'] = Variable<int>(timeZoneOffsetMinutes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DateTakenTableCompanion(')
          ..write('id: $id, ')
          ..write('dateMillis: $dateMillis, ')
          ..write('timeZoneOffsetMinutes: $timeZoneOffsetMinutes')
          ..write(')'))
        .toString();
  }
}

class $MetadataTableTable extends MetadataTable
    with TableInfo<$MetadataTableTable, MetadataTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetadataTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mimeType',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMillisMeta = const VerificationMeta(
    'dateMillis',
  );
  @override
  late final GeneratedColumn<int> dateMillis = GeneratedColumn<int>(
    'dateMillis',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeZoneOffsetMinutesMeta =
      const VerificationMeta('timeZoneOffsetMinutes');
  @override
  late final GeneratedColumn<int> timeZoneOffsetMinutes = GeneratedColumn<int>(
    'timeZoneOffsetMinutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _flagsMeta = const VerificationMeta('flags');
  @override
  late final GeneratedColumn<int> flags = GeneratedColumn<int>(
    'flags',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rotationDegreesMeta = const VerificationMeta(
    'rotationDegrees',
  );
  @override
  late final GeneratedColumn<int> rotationDegrees = GeneratedColumn<int>(
    'rotationDegrees',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _xmpSubjectsMeta = const VerificationMeta(
    'xmpSubjects',
  );
  @override
  late final GeneratedColumn<String> xmpSubjects = GeneratedColumn<String>(
    'xmpSubjects',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _xmpTitleMeta = const VerificationMeta(
    'xmpTitle',
  );
  @override
  late final GeneratedColumn<String> xmpTitle = GeneratedColumn<String>(
    'xmpTitle',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mimeType,
    dateMillis,
    timeZoneOffsetMinutes,
    flags,
    rotationDegrees,
    xmpSubjects,
    xmpTitle,
    latitude,
    longitude,
    rating,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<MetadataTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('mimeType')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mimeType']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('dateMillis')) {
      context.handle(
        _dateMillisMeta,
        dateMillis.isAcceptableOrUnknown(data['dateMillis']!, _dateMillisMeta),
      );
    }
    if (data.containsKey('timeZoneOffsetMinutes')) {
      context.handle(
        _timeZoneOffsetMinutesMeta,
        timeZoneOffsetMinutes.isAcceptableOrUnknown(
          data['timeZoneOffsetMinutes']!,
          _timeZoneOffsetMinutesMeta,
        ),
      );
    }
    if (data.containsKey('flags')) {
      context.handle(
        _flagsMeta,
        flags.isAcceptableOrUnknown(data['flags']!, _flagsMeta),
      );
    }
    if (data.containsKey('rotationDegrees')) {
      context.handle(
        _rotationDegreesMeta,
        rotationDegrees.isAcceptableOrUnknown(
          data['rotationDegrees']!,
          _rotationDegreesMeta,
        ),
      );
    }
    if (data.containsKey('xmpSubjects')) {
      context.handle(
        _xmpSubjectsMeta,
        xmpSubjects.isAcceptableOrUnknown(
          data['xmpSubjects']!,
          _xmpSubjectsMeta,
        ),
      );
    }
    if (data.containsKey('xmpTitle')) {
      context.handle(
        _xmpTitleMeta,
        xmpTitle.isAcceptableOrUnknown(data['xmpTitle']!, _xmpTitleMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MetadataTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetadataTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mimeType'],
      ),
      dateMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dateMillis'],
      ),
      timeZoneOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timeZoneOffsetMinutes'],
      ),
      flags: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}flags'],
      ),
      rotationDegrees: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rotationDegrees'],
      ),
      xmpSubjects: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}xmpSubjects'],
      ),
      xmpTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}xmpTitle'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
    );
  }

  @override
  $MetadataTableTable createAlias(String alias) {
    return $MetadataTableTable(attachedDatabase, alias);
  }
}

class MetadataTableData extends DataClass
    implements Insertable<MetadataTableData> {
  final int id;
  final String? mimeType;
  final int? dateMillis;
  final int? timeZoneOffsetMinutes;
  final int? flags;
  final int? rotationDegrees;
  final String? xmpSubjects;
  final String? xmpTitle;
  final double? latitude;
  final double? longitude;
  final int? rating;
  const MetadataTableData({
    required this.id,
    this.mimeType,
    this.dateMillis,
    this.timeZoneOffsetMinutes,
    this.flags,
    this.rotationDegrees,
    this.xmpSubjects,
    this.xmpTitle,
    this.latitude,
    this.longitude,
    this.rating,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || mimeType != null) {
      map['mimeType'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || dateMillis != null) {
      map['dateMillis'] = Variable<int>(dateMillis);
    }
    if (!nullToAbsent || timeZoneOffsetMinutes != null) {
      map['timeZoneOffsetMinutes'] = Variable<int>(timeZoneOffsetMinutes);
    }
    if (!nullToAbsent || flags != null) {
      map['flags'] = Variable<int>(flags);
    }
    if (!nullToAbsent || rotationDegrees != null) {
      map['rotationDegrees'] = Variable<int>(rotationDegrees);
    }
    if (!nullToAbsent || xmpSubjects != null) {
      map['xmpSubjects'] = Variable<String>(xmpSubjects);
    }
    if (!nullToAbsent || xmpTitle != null) {
      map['xmpTitle'] = Variable<String>(xmpTitle);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    return map;
  }

  MetadataTableCompanion toCompanion(bool nullToAbsent) {
    return MetadataTableCompanion(
      id: Value(id),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      dateMillis: dateMillis == null && nullToAbsent
          ? const Value.absent()
          : Value(dateMillis),
      timeZoneOffsetMinutes: timeZoneOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(timeZoneOffsetMinutes),
      flags: flags == null && nullToAbsent
          ? const Value.absent()
          : Value(flags),
      rotationDegrees: rotationDegrees == null && nullToAbsent
          ? const Value.absent()
          : Value(rotationDegrees),
      xmpSubjects: xmpSubjects == null && nullToAbsent
          ? const Value.absent()
          : Value(xmpSubjects),
      xmpTitle: xmpTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(xmpTitle),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
    );
  }

  factory MetadataTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetadataTableData(
      id: serializer.fromJson<int>(json['id']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      dateMillis: serializer.fromJson<int?>(json['dateMillis']),
      timeZoneOffsetMinutes: serializer.fromJson<int?>(
        json['timeZoneOffsetMinutes'],
      ),
      flags: serializer.fromJson<int?>(json['flags']),
      rotationDegrees: serializer.fromJson<int?>(json['rotationDegrees']),
      xmpSubjects: serializer.fromJson<String?>(json['xmpSubjects']),
      xmpTitle: serializer.fromJson<String?>(json['xmpTitle']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      rating: serializer.fromJson<int?>(json['rating']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mimeType': serializer.toJson<String?>(mimeType),
      'dateMillis': serializer.toJson<int?>(dateMillis),
      'timeZoneOffsetMinutes': serializer.toJson<int?>(timeZoneOffsetMinutes),
      'flags': serializer.toJson<int?>(flags),
      'rotationDegrees': serializer.toJson<int?>(rotationDegrees),
      'xmpSubjects': serializer.toJson<String?>(xmpSubjects),
      'xmpTitle': serializer.toJson<String?>(xmpTitle),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'rating': serializer.toJson<int?>(rating),
    };
  }

  MetadataTableData copyWith({
    int? id,
    Value<String?> mimeType = const Value.absent(),
    Value<int?> dateMillis = const Value.absent(),
    Value<int?> timeZoneOffsetMinutes = const Value.absent(),
    Value<int?> flags = const Value.absent(),
    Value<int?> rotationDegrees = const Value.absent(),
    Value<String?> xmpSubjects = const Value.absent(),
    Value<String?> xmpTitle = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<int?> rating = const Value.absent(),
  }) => MetadataTableData(
    id: id ?? this.id,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    dateMillis: dateMillis.present ? dateMillis.value : this.dateMillis,
    timeZoneOffsetMinutes: timeZoneOffsetMinutes.present
        ? timeZoneOffsetMinutes.value
        : this.timeZoneOffsetMinutes,
    flags: flags.present ? flags.value : this.flags,
    rotationDegrees: rotationDegrees.present
        ? rotationDegrees.value
        : this.rotationDegrees,
    xmpSubjects: xmpSubjects.present ? xmpSubjects.value : this.xmpSubjects,
    xmpTitle: xmpTitle.present ? xmpTitle.value : this.xmpTitle,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    rating: rating.present ? rating.value : this.rating,
  );
  MetadataTableData copyWithCompanion(MetadataTableCompanion data) {
    return MetadataTableData(
      id: data.id.present ? data.id.value : this.id,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      dateMillis: data.dateMillis.present
          ? data.dateMillis.value
          : this.dateMillis,
      timeZoneOffsetMinutes: data.timeZoneOffsetMinutes.present
          ? data.timeZoneOffsetMinutes.value
          : this.timeZoneOffsetMinutes,
      flags: data.flags.present ? data.flags.value : this.flags,
      rotationDegrees: data.rotationDegrees.present
          ? data.rotationDegrees.value
          : this.rotationDegrees,
      xmpSubjects: data.xmpSubjects.present
          ? data.xmpSubjects.value
          : this.xmpSubjects,
      xmpTitle: data.xmpTitle.present ? data.xmpTitle.value : this.xmpTitle,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      rating: data.rating.present ? data.rating.value : this.rating,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetadataTableData(')
          ..write('id: $id, ')
          ..write('mimeType: $mimeType, ')
          ..write('dateMillis: $dateMillis, ')
          ..write('timeZoneOffsetMinutes: $timeZoneOffsetMinutes, ')
          ..write('flags: $flags, ')
          ..write('rotationDegrees: $rotationDegrees, ')
          ..write('xmpSubjects: $xmpSubjects, ')
          ..write('xmpTitle: $xmpTitle, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('rating: $rating')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mimeType,
    dateMillis,
    timeZoneOffsetMinutes,
    flags,
    rotationDegrees,
    xmpSubjects,
    xmpTitle,
    latitude,
    longitude,
    rating,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MetadataTableData &&
          other.id == this.id &&
          other.mimeType == this.mimeType &&
          other.dateMillis == this.dateMillis &&
          other.timeZoneOffsetMinutes == this.timeZoneOffsetMinutes &&
          other.flags == this.flags &&
          other.rotationDegrees == this.rotationDegrees &&
          other.xmpSubjects == this.xmpSubjects &&
          other.xmpTitle == this.xmpTitle &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.rating == this.rating);
}

class MetadataTableCompanion extends UpdateCompanion<MetadataTableData> {
  final Value<int> id;
  final Value<String?> mimeType;
  final Value<int?> dateMillis;
  final Value<int?> timeZoneOffsetMinutes;
  final Value<int?> flags;
  final Value<int?> rotationDegrees;
  final Value<String?> xmpSubjects;
  final Value<String?> xmpTitle;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<int?> rating;
  const MetadataTableCompanion({
    this.id = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.dateMillis = const Value.absent(),
    this.timeZoneOffsetMinutes = const Value.absent(),
    this.flags = const Value.absent(),
    this.rotationDegrees = const Value.absent(),
    this.xmpSubjects = const Value.absent(),
    this.xmpTitle = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.rating = const Value.absent(),
  });
  MetadataTableCompanion.insert({
    this.id = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.dateMillis = const Value.absent(),
    this.timeZoneOffsetMinutes = const Value.absent(),
    this.flags = const Value.absent(),
    this.rotationDegrees = const Value.absent(),
    this.xmpSubjects = const Value.absent(),
    this.xmpTitle = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.rating = const Value.absent(),
  });
  static Insertable<MetadataTableData> custom({
    Expression<int>? id,
    Expression<String>? mimeType,
    Expression<int>? dateMillis,
    Expression<int>? timeZoneOffsetMinutes,
    Expression<int>? flags,
    Expression<int>? rotationDegrees,
    Expression<String>? xmpSubjects,
    Expression<String>? xmpTitle,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<int>? rating,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mimeType != null) 'mimeType': mimeType,
      if (dateMillis != null) 'dateMillis': dateMillis,
      if (timeZoneOffsetMinutes != null)
        'timeZoneOffsetMinutes': timeZoneOffsetMinutes,
      if (flags != null) 'flags': flags,
      if (rotationDegrees != null) 'rotationDegrees': rotationDegrees,
      if (xmpSubjects != null) 'xmpSubjects': xmpSubjects,
      if (xmpTitle != null) 'xmpTitle': xmpTitle,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (rating != null) 'rating': rating,
    });
  }

  MetadataTableCompanion copyWith({
    Value<int>? id,
    Value<String?>? mimeType,
    Value<int?>? dateMillis,
    Value<int?>? timeZoneOffsetMinutes,
    Value<int?>? flags,
    Value<int?>? rotationDegrees,
    Value<String?>? xmpSubjects,
    Value<String?>? xmpTitle,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<int?>? rating,
  }) {
    return MetadataTableCompanion(
      id: id ?? this.id,
      mimeType: mimeType ?? this.mimeType,
      dateMillis: dateMillis ?? this.dateMillis,
      timeZoneOffsetMinutes:
          timeZoneOffsetMinutes ?? this.timeZoneOffsetMinutes,
      flags: flags ?? this.flags,
      rotationDegrees: rotationDegrees ?? this.rotationDegrees,
      xmpSubjects: xmpSubjects ?? this.xmpSubjects,
      xmpTitle: xmpTitle ?? this.xmpTitle,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rating: rating ?? this.rating,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mimeType.present) {
      map['mimeType'] = Variable<String>(mimeType.value);
    }
    if (dateMillis.present) {
      map['dateMillis'] = Variable<int>(dateMillis.value);
    }
    if (timeZoneOffsetMinutes.present) {
      map['timeZoneOffsetMinutes'] = Variable<int>(timeZoneOffsetMinutes.value);
    }
    if (flags.present) {
      map['flags'] = Variable<int>(flags.value);
    }
    if (rotationDegrees.present) {
      map['rotationDegrees'] = Variable<int>(rotationDegrees.value);
    }
    if (xmpSubjects.present) {
      map['xmpSubjects'] = Variable<String>(xmpSubjects.value);
    }
    if (xmpTitle.present) {
      map['xmpTitle'] = Variable<String>(xmpTitle.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetadataTableCompanion(')
          ..write('id: $id, ')
          ..write('mimeType: $mimeType, ')
          ..write('dateMillis: $dateMillis, ')
          ..write('timeZoneOffsetMinutes: $timeZoneOffsetMinutes, ')
          ..write('flags: $flags, ')
          ..write('rotationDegrees: $rotationDegrees, ')
          ..write('xmpSubjects: $xmpSubjects, ')
          ..write('xmpTitle: $xmpTitle, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('rating: $rating')
          ..write(')'))
        .toString();
  }
}

class $AddressesTableTable extends AddressesTable
    with TableInfo<$AddressesTableTable, AddressesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AddressesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressLineMeta = const VerificationMeta(
    'addressLine',
  );
  @override
  late final GeneratedColumn<String> addressLine = GeneratedColumn<String>(
    'addressLine',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countryCodeMeta = const VerificationMeta(
    'countryCode',
  );
  @override
  late final GeneratedColumn<String> countryCode = GeneratedColumn<String>(
    'countryCode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countryNameMeta = const VerificationMeta(
    'countryName',
  );
  @override
  late final GeneratedColumn<String> countryName = GeneratedColumn<String>(
    'countryName',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adminAreaMeta = const VerificationMeta(
    'adminArea',
  );
  @override
  late final GeneratedColumn<String> adminArea = GeneratedColumn<String>(
    'adminArea',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localityMeta = const VerificationMeta(
    'locality',
  );
  @override
  late final GeneratedColumn<String> locality = GeneratedColumn<String>(
    'locality',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    addressLine,
    countryCode,
    countryName,
    adminArea,
    locality,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'address';
  @override
  VerificationContext validateIntegrity(
    Insertable<AddressesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('addressLine')) {
      context.handle(
        _addressLineMeta,
        addressLine.isAcceptableOrUnknown(
          data['addressLine']!,
          _addressLineMeta,
        ),
      );
    }
    if (data.containsKey('countryCode')) {
      context.handle(
        _countryCodeMeta,
        countryCode.isAcceptableOrUnknown(
          data['countryCode']!,
          _countryCodeMeta,
        ),
      );
    }
    if (data.containsKey('countryName')) {
      context.handle(
        _countryNameMeta,
        countryName.isAcceptableOrUnknown(
          data['countryName']!,
          _countryNameMeta,
        ),
      );
    }
    if (data.containsKey('adminArea')) {
      context.handle(
        _adminAreaMeta,
        adminArea.isAcceptableOrUnknown(data['adminArea']!, _adminAreaMeta),
      );
    }
    if (data.containsKey('locality')) {
      context.handle(
        _localityMeta,
        locality.isAcceptableOrUnknown(data['locality']!, _localityMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AddressesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AddressesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      addressLine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}addressLine'],
      ),
      countryCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}countryCode'],
      ),
      countryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}countryName'],
      ),
      adminArea: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adminArea'],
      ),
      locality: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locality'],
      ),
    );
  }

  @override
  $AddressesTableTable createAlias(String alias) {
    return $AddressesTableTable(attachedDatabase, alias);
  }
}

class AddressesTableData extends DataClass
    implements Insertable<AddressesTableData> {
  final int id;
  final String? addressLine;
  final String? countryCode;
  final String? countryName;
  final String? adminArea;
  final String? locality;
  const AddressesTableData({
    required this.id,
    this.addressLine,
    this.countryCode,
    this.countryName,
    this.adminArea,
    this.locality,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || addressLine != null) {
      map['addressLine'] = Variable<String>(addressLine);
    }
    if (!nullToAbsent || countryCode != null) {
      map['countryCode'] = Variable<String>(countryCode);
    }
    if (!nullToAbsent || countryName != null) {
      map['countryName'] = Variable<String>(countryName);
    }
    if (!nullToAbsent || adminArea != null) {
      map['adminArea'] = Variable<String>(adminArea);
    }
    if (!nullToAbsent || locality != null) {
      map['locality'] = Variable<String>(locality);
    }
    return map;
  }

  AddressesTableCompanion toCompanion(bool nullToAbsent) {
    return AddressesTableCompanion(
      id: Value(id),
      addressLine: addressLine == null && nullToAbsent
          ? const Value.absent()
          : Value(addressLine),
      countryCode: countryCode == null && nullToAbsent
          ? const Value.absent()
          : Value(countryCode),
      countryName: countryName == null && nullToAbsent
          ? const Value.absent()
          : Value(countryName),
      adminArea: adminArea == null && nullToAbsent
          ? const Value.absent()
          : Value(adminArea),
      locality: locality == null && nullToAbsent
          ? const Value.absent()
          : Value(locality),
    );
  }

  factory AddressesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AddressesTableData(
      id: serializer.fromJson<int>(json['id']),
      addressLine: serializer.fromJson<String?>(json['addressLine']),
      countryCode: serializer.fromJson<String?>(json['countryCode']),
      countryName: serializer.fromJson<String?>(json['countryName']),
      adminArea: serializer.fromJson<String?>(json['adminArea']),
      locality: serializer.fromJson<String?>(json['locality']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'addressLine': serializer.toJson<String?>(addressLine),
      'countryCode': serializer.toJson<String?>(countryCode),
      'countryName': serializer.toJson<String?>(countryName),
      'adminArea': serializer.toJson<String?>(adminArea),
      'locality': serializer.toJson<String?>(locality),
    };
  }

  AddressesTableData copyWith({
    int? id,
    Value<String?> addressLine = const Value.absent(),
    Value<String?> countryCode = const Value.absent(),
    Value<String?> countryName = const Value.absent(),
    Value<String?> adminArea = const Value.absent(),
    Value<String?> locality = const Value.absent(),
  }) => AddressesTableData(
    id: id ?? this.id,
    addressLine: addressLine.present ? addressLine.value : this.addressLine,
    countryCode: countryCode.present ? countryCode.value : this.countryCode,
    countryName: countryName.present ? countryName.value : this.countryName,
    adminArea: adminArea.present ? adminArea.value : this.adminArea,
    locality: locality.present ? locality.value : this.locality,
  );
  AddressesTableData copyWithCompanion(AddressesTableCompanion data) {
    return AddressesTableData(
      id: data.id.present ? data.id.value : this.id,
      addressLine: data.addressLine.present
          ? data.addressLine.value
          : this.addressLine,
      countryCode: data.countryCode.present
          ? data.countryCode.value
          : this.countryCode,
      countryName: data.countryName.present
          ? data.countryName.value
          : this.countryName,
      adminArea: data.adminArea.present ? data.adminArea.value : this.adminArea,
      locality: data.locality.present ? data.locality.value : this.locality,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AddressesTableData(')
          ..write('id: $id, ')
          ..write('addressLine: $addressLine, ')
          ..write('countryCode: $countryCode, ')
          ..write('countryName: $countryName, ')
          ..write('adminArea: $adminArea, ')
          ..write('locality: $locality')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    addressLine,
    countryCode,
    countryName,
    adminArea,
    locality,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AddressesTableData &&
          other.id == this.id &&
          other.addressLine == this.addressLine &&
          other.countryCode == this.countryCode &&
          other.countryName == this.countryName &&
          other.adminArea == this.adminArea &&
          other.locality == this.locality);
}

class AddressesTableCompanion extends UpdateCompanion<AddressesTableData> {
  final Value<int> id;
  final Value<String?> addressLine;
  final Value<String?> countryCode;
  final Value<String?> countryName;
  final Value<String?> adminArea;
  final Value<String?> locality;
  const AddressesTableCompanion({
    this.id = const Value.absent(),
    this.addressLine = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.countryName = const Value.absent(),
    this.adminArea = const Value.absent(),
    this.locality = const Value.absent(),
  });
  AddressesTableCompanion.insert({
    this.id = const Value.absent(),
    this.addressLine = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.countryName = const Value.absent(),
    this.adminArea = const Value.absent(),
    this.locality = const Value.absent(),
  });
  static Insertable<AddressesTableData> custom({
    Expression<int>? id,
    Expression<String>? addressLine,
    Expression<String>? countryCode,
    Expression<String>? countryName,
    Expression<String>? adminArea,
    Expression<String>? locality,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (addressLine != null) 'addressLine': addressLine,
      if (countryCode != null) 'countryCode': countryCode,
      if (countryName != null) 'countryName': countryName,
      if (adminArea != null) 'adminArea': adminArea,
      if (locality != null) 'locality': locality,
    });
  }

  AddressesTableCompanion copyWith({
    Value<int>? id,
    Value<String?>? addressLine,
    Value<String?>? countryCode,
    Value<String?>? countryName,
    Value<String?>? adminArea,
    Value<String?>? locality,
  }) {
    return AddressesTableCompanion(
      id: id ?? this.id,
      addressLine: addressLine ?? this.addressLine,
      countryCode: countryCode ?? this.countryCode,
      countryName: countryName ?? this.countryName,
      adminArea: adminArea ?? this.adminArea,
      locality: locality ?? this.locality,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (addressLine.present) {
      map['addressLine'] = Variable<String>(addressLine.value);
    }
    if (countryCode.present) {
      map['countryCode'] = Variable<String>(countryCode.value);
    }
    if (countryName.present) {
      map['countryName'] = Variable<String>(countryName.value);
    }
    if (adminArea.present) {
      map['adminArea'] = Variable<String>(adminArea.value);
    }
    if (locality.present) {
      map['locality'] = Variable<String>(locality.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AddressesTableCompanion(')
          ..write('id: $id, ')
          ..write('addressLine: $addressLine, ')
          ..write('countryCode: $countryCode, ')
          ..write('countryName: $countryName, ')
          ..write('adminArea: $adminArea, ')
          ..write('locality: $locality')
          ..write(')'))
        .toString();
  }
}

class $FavouritesTableTable extends FavouritesTable
    with TableInfo<$FavouritesTableTable, FavouritesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavouritesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favourites';
  @override
  VerificationContext validateIntegrity(
    Insertable<FavouritesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FavouritesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavouritesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
    );
  }

  @override
  $FavouritesTableTable createAlias(String alias) {
    return $FavouritesTableTable(attachedDatabase, alias);
  }
}

class FavouritesTableData extends DataClass
    implements Insertable<FavouritesTableData> {
  final int id;
  const FavouritesTableData({required this.id});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    return map;
  }

  FavouritesTableCompanion toCompanion(bool nullToAbsent) {
    return FavouritesTableCompanion(id: Value(id));
  }

  factory FavouritesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavouritesTableData(id: serializer.fromJson<int>(json['id']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'id': serializer.toJson<int>(id)};
  }

  FavouritesTableData copyWith({int? id}) =>
      FavouritesTableData(id: id ?? this.id);
  FavouritesTableData copyWithCompanion(FavouritesTableCompanion data) {
    return FavouritesTableData(id: data.id.present ? data.id.value : this.id);
  }

  @override
  String toString() {
    return (StringBuffer('FavouritesTableData(')
          ..write('id: $id')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => id.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavouritesTableData && other.id == this.id);
}

class FavouritesTableCompanion extends UpdateCompanion<FavouritesTableData> {
  final Value<int> id;
  const FavouritesTableCompanion({this.id = const Value.absent()});
  FavouritesTableCompanion.insert({this.id = const Value.absent()});
  static Insertable<FavouritesTableData> custom({Expression<int>? id}) {
    return RawValuesInsertable({if (id != null) 'id': id});
  }

  FavouritesTableCompanion copyWith({Value<int>? id}) {
    return FavouritesTableCompanion(id: id ?? this.id);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavouritesTableCompanion(')
          ..write('id: $id')
          ..write(')'))
        .toString();
  }
}

class $CoversTableTable extends CoversTable
    with TableInfo<$CoversTableTable, CoversTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CoversTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _filterMeta = const VerificationMeta('filter');
  @override
  late final GeneratedColumn<String> filter = GeneratedColumn<String>(
    'filter',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entryId',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta(
    'packageName',
  );
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'packageName',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [filter, entryId, packageName, color];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'covers';
  @override
  VerificationContext validateIntegrity(
    Insertable<CoversTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('filter')) {
      context.handle(
        _filterMeta,
        filter.isAcceptableOrUnknown(data['filter']!, _filterMeta),
      );
    } else if (isInserting) {
      context.missing(_filterMeta);
    }
    if (data.containsKey('entryId')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entryId']!, _entryIdMeta),
      );
    }
    if (data.containsKey('packageName')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(
          data['packageName']!,
          _packageNameMeta,
        ),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {filter};
  @override
  CoversTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CoversTableData(
      filter: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filter'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entryId'],
      ),
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}packageName'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
    );
  }

  @override
  $CoversTableTable createAlias(String alias) {
    return $CoversTableTable(attachedDatabase, alias);
  }
}

class CoversTableData extends DataClass implements Insertable<CoversTableData> {
  final String filter;
  final int? entryId;
  final String? packageName;
  final String? color;
  const CoversTableData({
    required this.filter,
    this.entryId,
    this.packageName,
    this.color,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['filter'] = Variable<String>(filter);
    if (!nullToAbsent || entryId != null) {
      map['entryId'] = Variable<int>(entryId);
    }
    if (!nullToAbsent || packageName != null) {
      map['packageName'] = Variable<String>(packageName);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    return map;
  }

  CoversTableCompanion toCompanion(bool nullToAbsent) {
    return CoversTableCompanion(
      filter: Value(filter),
      entryId: entryId == null && nullToAbsent
          ? const Value.absent()
          : Value(entryId),
      packageName: packageName == null && nullToAbsent
          ? const Value.absent()
          : Value(packageName),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
    );
  }

  factory CoversTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CoversTableData(
      filter: serializer.fromJson<String>(json['filter']),
      entryId: serializer.fromJson<int?>(json['entryId']),
      packageName: serializer.fromJson<String?>(json['packageName']),
      color: serializer.fromJson<String?>(json['color']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'filter': serializer.toJson<String>(filter),
      'entryId': serializer.toJson<int?>(entryId),
      'packageName': serializer.toJson<String?>(packageName),
      'color': serializer.toJson<String?>(color),
    };
  }

  CoversTableData copyWith({
    String? filter,
    Value<int?> entryId = const Value.absent(),
    Value<String?> packageName = const Value.absent(),
    Value<String?> color = const Value.absent(),
  }) => CoversTableData(
    filter: filter ?? this.filter,
    entryId: entryId.present ? entryId.value : this.entryId,
    packageName: packageName.present ? packageName.value : this.packageName,
    color: color.present ? color.value : this.color,
  );
  CoversTableData copyWithCompanion(CoversTableCompanion data) {
    return CoversTableData(
      filter: data.filter.present ? data.filter.value : this.filter,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      packageName: data.packageName.present
          ? data.packageName.value
          : this.packageName,
      color: data.color.present ? data.color.value : this.color,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CoversTableData(')
          ..write('filter: $filter, ')
          ..write('entryId: $entryId, ')
          ..write('packageName: $packageName, ')
          ..write('color: $color')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(filter, entryId, packageName, color);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CoversTableData &&
          other.filter == this.filter &&
          other.entryId == this.entryId &&
          other.packageName == this.packageName &&
          other.color == this.color);
}

class CoversTableCompanion extends UpdateCompanion<CoversTableData> {
  final Value<String> filter;
  final Value<int?> entryId;
  final Value<String?> packageName;
  final Value<String?> color;
  final Value<int> rowid;
  const CoversTableCompanion({
    this.filter = const Value.absent(),
    this.entryId = const Value.absent(),
    this.packageName = const Value.absent(),
    this.color = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CoversTableCompanion.insert({
    required String filter,
    this.entryId = const Value.absent(),
    this.packageName = const Value.absent(),
    this.color = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : filter = Value(filter);
  static Insertable<CoversTableData> custom({
    Expression<String>? filter,
    Expression<int>? entryId,
    Expression<String>? packageName,
    Expression<String>? color,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (filter != null) 'filter': filter,
      if (entryId != null) 'entryId': entryId,
      if (packageName != null) 'packageName': packageName,
      if (color != null) 'color': color,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CoversTableCompanion copyWith({
    Value<String>? filter,
    Value<int?>? entryId,
    Value<String?>? packageName,
    Value<String?>? color,
    Value<int>? rowid,
  }) {
    return CoversTableCompanion(
      filter: filter ?? this.filter,
      entryId: entryId ?? this.entryId,
      packageName: packageName ?? this.packageName,
      color: color ?? this.color,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (filter.present) {
      map['filter'] = Variable<String>(filter.value);
    }
    if (entryId.present) {
      map['entryId'] = Variable<int>(entryId.value);
    }
    if (packageName.present) {
      map['packageName'] = Variable<String>(packageName.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CoversTableCompanion(')
          ..write('filter: $filter, ')
          ..write('entryId: $entryId, ')
          ..write('packageName: $packageName, ')
          ..write('color: $color, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DynamicAlbumsTableTable extends DynamicAlbumsTable
    with TableInfo<$DynamicAlbumsTableTable, DynamicAlbumsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DynamicAlbumsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filterMeta = const VerificationMeta('filter');
  @override
  late final GeneratedColumn<String> filter = GeneratedColumn<String>(
    'filter',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [name, filter];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dynamicAlbums';
  @override
  VerificationContext validateIntegrity(
    Insertable<DynamicAlbumsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('filter')) {
      context.handle(
        _filterMeta,
        filter.isAcceptableOrUnknown(data['filter']!, _filterMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  DynamicAlbumsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DynamicAlbumsTableData(
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      filter: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filter'],
      ),
    );
  }

  @override
  $DynamicAlbumsTableTable createAlias(String alias) {
    return $DynamicAlbumsTableTable(attachedDatabase, alias);
  }
}

class DynamicAlbumsTableData extends DataClass
    implements Insertable<DynamicAlbumsTableData> {
  final String name;
  final String? filter;
  const DynamicAlbumsTableData({required this.name, this.filter});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || filter != null) {
      map['filter'] = Variable<String>(filter);
    }
    return map;
  }

  DynamicAlbumsTableCompanion toCompanion(bool nullToAbsent) {
    return DynamicAlbumsTableCompanion(
      name: Value(name),
      filter: filter == null && nullToAbsent
          ? const Value.absent()
          : Value(filter),
    );
  }

  factory DynamicAlbumsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DynamicAlbumsTableData(
      name: serializer.fromJson<String>(json['name']),
      filter: serializer.fromJson<String?>(json['filter']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'filter': serializer.toJson<String?>(filter),
    };
  }

  DynamicAlbumsTableData copyWith({
    String? name,
    Value<String?> filter = const Value.absent(),
  }) => DynamicAlbumsTableData(
    name: name ?? this.name,
    filter: filter.present ? filter.value : this.filter,
  );
  DynamicAlbumsTableData copyWithCompanion(DynamicAlbumsTableCompanion data) {
    return DynamicAlbumsTableData(
      name: data.name.present ? data.name.value : this.name,
      filter: data.filter.present ? data.filter.value : this.filter,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DynamicAlbumsTableData(')
          ..write('name: $name, ')
          ..write('filter: $filter')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, filter);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DynamicAlbumsTableData &&
          other.name == this.name &&
          other.filter == this.filter);
}

class DynamicAlbumsTableCompanion
    extends UpdateCompanion<DynamicAlbumsTableData> {
  final Value<String> name;
  final Value<String?> filter;
  final Value<int> rowid;
  const DynamicAlbumsTableCompanion({
    this.name = const Value.absent(),
    this.filter = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DynamicAlbumsTableCompanion.insert({
    required String name,
    this.filter = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<DynamicAlbumsTableData> custom({
    Expression<String>? name,
    Expression<String>? filter,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (filter != null) 'filter': filter,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DynamicAlbumsTableCompanion copyWith({
    Value<String>? name,
    Value<String?>? filter,
    Value<int>? rowid,
  }) {
    return DynamicAlbumsTableCompanion(
      name: name ?? this.name,
      filter: filter ?? this.filter,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (filter.present) {
      map['filter'] = Variable<String>(filter.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DynamicAlbumsTableCompanion(')
          ..write('name: $name, ')
          ..write('filter: $filter, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VaultsTableTable extends VaultsTable
    with TableInfo<$VaultsTableTable, VaultsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _autoLockMeta = const VerificationMeta(
    'autoLock',
  );
  @override
  late final GeneratedColumn<int> autoLock = GeneratedColumn<int>(
    'autoLock',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _useBinMeta = const VerificationMeta('useBin');
  @override
  late final GeneratedColumn<int> useBin = GeneratedColumn<int>(
    'useBin',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lockTypeMeta = const VerificationMeta(
    'lockType',
  );
  @override
  late final GeneratedColumn<String> lockType = GeneratedColumn<String>(
    'lockType',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [name, autoLock, useBin, lockType];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vaults';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('autoLock')) {
      context.handle(
        _autoLockMeta,
        autoLock.isAcceptableOrUnknown(data['autoLock']!, _autoLockMeta),
      );
    }
    if (data.containsKey('useBin')) {
      context.handle(
        _useBinMeta,
        useBin.isAcceptableOrUnknown(data['useBin']!, _useBinMeta),
      );
    }
    if (data.containsKey('lockType')) {
      context.handle(
        _lockTypeMeta,
        lockType.isAcceptableOrUnknown(data['lockType']!, _lockTypeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  VaultsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultsTableData(
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      autoLock: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}autoLock'],
      ),
      useBin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}useBin'],
      ),
      lockType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lockType'],
      ),
    );
  }

  @override
  $VaultsTableTable createAlias(String alias) {
    return $VaultsTableTable(attachedDatabase, alias);
  }
}

class VaultsTableData extends DataClass implements Insertable<VaultsTableData> {
  final String name;
  final int? autoLock;
  final int? useBin;
  final String? lockType;
  const VaultsTableData({
    required this.name,
    this.autoLock,
    this.useBin,
    this.lockType,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || autoLock != null) {
      map['autoLock'] = Variable<int>(autoLock);
    }
    if (!nullToAbsent || useBin != null) {
      map['useBin'] = Variable<int>(useBin);
    }
    if (!nullToAbsent || lockType != null) {
      map['lockType'] = Variable<String>(lockType);
    }
    return map;
  }

  VaultsTableCompanion toCompanion(bool nullToAbsent) {
    return VaultsTableCompanion(
      name: Value(name),
      autoLock: autoLock == null && nullToAbsent
          ? const Value.absent()
          : Value(autoLock),
      useBin: useBin == null && nullToAbsent
          ? const Value.absent()
          : Value(useBin),
      lockType: lockType == null && nullToAbsent
          ? const Value.absent()
          : Value(lockType),
    );
  }

  factory VaultsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultsTableData(
      name: serializer.fromJson<String>(json['name']),
      autoLock: serializer.fromJson<int?>(json['autoLock']),
      useBin: serializer.fromJson<int?>(json['useBin']),
      lockType: serializer.fromJson<String?>(json['lockType']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'autoLock': serializer.toJson<int?>(autoLock),
      'useBin': serializer.toJson<int?>(useBin),
      'lockType': serializer.toJson<String?>(lockType),
    };
  }

  VaultsTableData copyWith({
    String? name,
    Value<int?> autoLock = const Value.absent(),
    Value<int?> useBin = const Value.absent(),
    Value<String?> lockType = const Value.absent(),
  }) => VaultsTableData(
    name: name ?? this.name,
    autoLock: autoLock.present ? autoLock.value : this.autoLock,
    useBin: useBin.present ? useBin.value : this.useBin,
    lockType: lockType.present ? lockType.value : this.lockType,
  );
  VaultsTableData copyWithCompanion(VaultsTableCompanion data) {
    return VaultsTableData(
      name: data.name.present ? data.name.value : this.name,
      autoLock: data.autoLock.present ? data.autoLock.value : this.autoLock,
      useBin: data.useBin.present ? data.useBin.value : this.useBin,
      lockType: data.lockType.present ? data.lockType.value : this.lockType,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultsTableData(')
          ..write('name: $name, ')
          ..write('autoLock: $autoLock, ')
          ..write('useBin: $useBin, ')
          ..write('lockType: $lockType')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, autoLock, useBin, lockType);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultsTableData &&
          other.name == this.name &&
          other.autoLock == this.autoLock &&
          other.useBin == this.useBin &&
          other.lockType == this.lockType);
}

class VaultsTableCompanion extends UpdateCompanion<VaultsTableData> {
  final Value<String> name;
  final Value<int?> autoLock;
  final Value<int?> useBin;
  final Value<String?> lockType;
  final Value<int> rowid;
  const VaultsTableCompanion({
    this.name = const Value.absent(),
    this.autoLock = const Value.absent(),
    this.useBin = const Value.absent(),
    this.lockType = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultsTableCompanion.insert({
    required String name,
    this.autoLock = const Value.absent(),
    this.useBin = const Value.absent(),
    this.lockType = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : name = Value(name);
  static Insertable<VaultsTableData> custom({
    Expression<String>? name,
    Expression<int>? autoLock,
    Expression<int>? useBin,
    Expression<String>? lockType,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (autoLock != null) 'autoLock': autoLock,
      if (useBin != null) 'useBin': useBin,
      if (lockType != null) 'lockType': lockType,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultsTableCompanion copyWith({
    Value<String>? name,
    Value<int?>? autoLock,
    Value<int?>? useBin,
    Value<String?>? lockType,
    Value<int>? rowid,
  }) {
    return VaultsTableCompanion(
      name: name ?? this.name,
      autoLock: autoLock ?? this.autoLock,
      useBin: useBin ?? this.useBin,
      lockType: lockType ?? this.lockType,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (autoLock.present) {
      map['autoLock'] = Variable<int>(autoLock.value);
    }
    if (useBin.present) {
      map['useBin'] = Variable<int>(useBin.value);
    }
    if (lockType.present) {
      map['lockType'] = Variable<String>(lockType.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultsTableCompanion(')
          ..write('name: $name, ')
          ..write('autoLock: $autoLock, ')
          ..write('useBin: $useBin, ')
          ..write('lockType: $lockType, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrashTableTable extends TrashTable
    with TableInfo<$TrashTableTable, TrashTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrashTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMillisMeta = const VerificationMeta(
    'dateMillis',
  );
  @override
  late final GeneratedColumn<int> dateMillis = GeneratedColumn<int>(
    'dateMillis',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, path, dateMillis];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trash';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrashTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('dateMillis')) {
      context.handle(
        _dateMillisMeta,
        dateMillis.isAcceptableOrUnknown(data['dateMillis']!, _dateMillisMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrashTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrashTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      ),
      dateMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dateMillis'],
      ),
    );
  }

  @override
  $TrashTableTable createAlias(String alias) {
    return $TrashTableTable(attachedDatabase, alias);
  }
}

class TrashTableData extends DataClass implements Insertable<TrashTableData> {
  final int id;
  final String? path;
  final int? dateMillis;
  const TrashTableData({required this.id, this.path, this.dateMillis});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || path != null) {
      map['path'] = Variable<String>(path);
    }
    if (!nullToAbsent || dateMillis != null) {
      map['dateMillis'] = Variable<int>(dateMillis);
    }
    return map;
  }

  TrashTableCompanion toCompanion(bool nullToAbsent) {
    return TrashTableCompanion(
      id: Value(id),
      path: path == null && nullToAbsent ? const Value.absent() : Value(path),
      dateMillis: dateMillis == null && nullToAbsent
          ? const Value.absent()
          : Value(dateMillis),
    );
  }

  factory TrashTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrashTableData(
      id: serializer.fromJson<int>(json['id']),
      path: serializer.fromJson<String?>(json['path']),
      dateMillis: serializer.fromJson<int?>(json['dateMillis']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'path': serializer.toJson<String?>(path),
      'dateMillis': serializer.toJson<int?>(dateMillis),
    };
  }

  TrashTableData copyWith({
    int? id,
    Value<String?> path = const Value.absent(),
    Value<int?> dateMillis = const Value.absent(),
  }) => TrashTableData(
    id: id ?? this.id,
    path: path.present ? path.value : this.path,
    dateMillis: dateMillis.present ? dateMillis.value : this.dateMillis,
  );
  TrashTableData copyWithCompanion(TrashTableCompanion data) {
    return TrashTableData(
      id: data.id.present ? data.id.value : this.id,
      path: data.path.present ? data.path.value : this.path,
      dateMillis: data.dateMillis.present
          ? data.dateMillis.value
          : this.dateMillis,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrashTableData(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('dateMillis: $dateMillis')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, path, dateMillis);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrashTableData &&
          other.id == this.id &&
          other.path == this.path &&
          other.dateMillis == this.dateMillis);
}

class TrashTableCompanion extends UpdateCompanion<TrashTableData> {
  final Value<int> id;
  final Value<String?> path;
  final Value<int?> dateMillis;
  const TrashTableCompanion({
    this.id = const Value.absent(),
    this.path = const Value.absent(),
    this.dateMillis = const Value.absent(),
  });
  TrashTableCompanion.insert({
    this.id = const Value.absent(),
    this.path = const Value.absent(),
    this.dateMillis = const Value.absent(),
  });
  static Insertable<TrashTableData> custom({
    Expression<int>? id,
    Expression<String>? path,
    Expression<int>? dateMillis,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (path != null) 'path': path,
      if (dateMillis != null) 'dateMillis': dateMillis,
    });
  }

  TrashTableCompanion copyWith({
    Value<int>? id,
    Value<String?>? path,
    Value<int?>? dateMillis,
  }) {
    return TrashTableCompanion(
      id: id ?? this.id,
      path: path ?? this.path,
      dateMillis: dateMillis ?? this.dateMillis,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (dateMillis.present) {
      map['dateMillis'] = Variable<int>(dateMillis.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrashTableCompanion(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('dateMillis: $dateMillis')
          ..write(')'))
        .toString();
  }
}

class $VideoPlaybackTableTable extends VideoPlaybackTable
    with TableInfo<$VideoPlaybackTableTable, VideoPlaybackTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VideoPlaybackTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resumeTimeMillisMeta = const VerificationMeta(
    'resumeTimeMillis',
  );
  @override
  late final GeneratedColumn<int> resumeTimeMillis = GeneratedColumn<int>(
    'resumeTimeMillis',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, resumeTimeMillis];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'videoPlayback';
  @override
  VerificationContext validateIntegrity(
    Insertable<VideoPlaybackTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('resumeTimeMillis')) {
      context.handle(
        _resumeTimeMillisMeta,
        resumeTimeMillis.isAcceptableOrUnknown(
          data['resumeTimeMillis']!,
          _resumeTimeMillisMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VideoPlaybackTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VideoPlaybackTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      resumeTimeMillis: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resumeTimeMillis'],
      ),
    );
  }

  @override
  $VideoPlaybackTableTable createAlias(String alias) {
    return $VideoPlaybackTableTable(attachedDatabase, alias);
  }
}

class VideoPlaybackTableData extends DataClass
    implements Insertable<VideoPlaybackTableData> {
  final int id;
  final int? resumeTimeMillis;
  const VideoPlaybackTableData({required this.id, this.resumeTimeMillis});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || resumeTimeMillis != null) {
      map['resumeTimeMillis'] = Variable<int>(resumeTimeMillis);
    }
    return map;
  }

  VideoPlaybackTableCompanion toCompanion(bool nullToAbsent) {
    return VideoPlaybackTableCompanion(
      id: Value(id),
      resumeTimeMillis: resumeTimeMillis == null && nullToAbsent
          ? const Value.absent()
          : Value(resumeTimeMillis),
    );
  }

  factory VideoPlaybackTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VideoPlaybackTableData(
      id: serializer.fromJson<int>(json['id']),
      resumeTimeMillis: serializer.fromJson<int?>(json['resumeTimeMillis']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'resumeTimeMillis': serializer.toJson<int?>(resumeTimeMillis),
    };
  }

  VideoPlaybackTableData copyWith({
    int? id,
    Value<int?> resumeTimeMillis = const Value.absent(),
  }) => VideoPlaybackTableData(
    id: id ?? this.id,
    resumeTimeMillis: resumeTimeMillis.present
        ? resumeTimeMillis.value
        : this.resumeTimeMillis,
  );
  VideoPlaybackTableData copyWithCompanion(VideoPlaybackTableCompanion data) {
    return VideoPlaybackTableData(
      id: data.id.present ? data.id.value : this.id,
      resumeTimeMillis: data.resumeTimeMillis.present
          ? data.resumeTimeMillis.value
          : this.resumeTimeMillis,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VideoPlaybackTableData(')
          ..write('id: $id, ')
          ..write('resumeTimeMillis: $resumeTimeMillis')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, resumeTimeMillis);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VideoPlaybackTableData &&
          other.id == this.id &&
          other.resumeTimeMillis == this.resumeTimeMillis);
}

class VideoPlaybackTableCompanion
    extends UpdateCompanion<VideoPlaybackTableData> {
  final Value<int> id;
  final Value<int?> resumeTimeMillis;
  const VideoPlaybackTableCompanion({
    this.id = const Value.absent(),
    this.resumeTimeMillis = const Value.absent(),
  });
  VideoPlaybackTableCompanion.insert({
    this.id = const Value.absent(),
    this.resumeTimeMillis = const Value.absent(),
  });
  static Insertable<VideoPlaybackTableData> custom({
    Expression<int>? id,
    Expression<int>? resumeTimeMillis,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (resumeTimeMillis != null) 'resumeTimeMillis': resumeTimeMillis,
    });
  }

  VideoPlaybackTableCompanion copyWith({
    Value<int>? id,
    Value<int?>? resumeTimeMillis,
  }) {
    return VideoPlaybackTableCompanion(
      id: id ?? this.id,
      resumeTimeMillis: resumeTimeMillis ?? this.resumeTimeMillis,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (resumeTimeMillis.present) {
      map['resumeTimeMillis'] = Variable<int>(resumeTimeMillis.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VideoPlaybackTableCompanion(')
          ..write('id: $id, ')
          ..write('resumeTimeMillis: $resumeTimeMillis')
          ..write(')'))
        .toString();
  }
}

class $DebugTableTable extends DebugTable
    with TableInfo<$DebugTableTable, DebugTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DebugTableTable(this.attachedDatabase, [this._alias]);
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
  @override
  List<GeneratedColumn> get $columns => [id, message];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'debug';
  @override
  VerificationContext validateIntegrity(
    Insertable<DebugTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DebugTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DebugTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      ),
    );
  }

  @override
  $DebugTableTable createAlias(String alias) {
    return $DebugTableTable(attachedDatabase, alias);
  }
}

class DebugTableData extends DataClass implements Insertable<DebugTableData> {
  final int id;
  final String? message;
  const DebugTableData({required this.id, this.message});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || message != null) {
      map['message'] = Variable<String>(message);
    }
    return map;
  }

  DebugTableCompanion toCompanion(bool nullToAbsent) {
    return DebugTableCompanion(
      id: Value(id),
      message: message == null && nullToAbsent
          ? const Value.absent()
          : Value(message),
    );
  }

  factory DebugTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DebugTableData(
      id: serializer.fromJson<int>(json['id']),
      message: serializer.fromJson<String?>(json['message']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'message': serializer.toJson<String?>(message),
    };
  }

  DebugTableData copyWith({
    int? id,
    Value<String?> message = const Value.absent(),
  }) => DebugTableData(
    id: id ?? this.id,
    message: message.present ? message.value : this.message,
  );
  DebugTableData copyWithCompanion(DebugTableCompanion data) {
    return DebugTableData(
      id: data.id.present ? data.id.value : this.id,
      message: data.message.present ? data.message.value : this.message,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DebugTableData(')
          ..write('id: $id, ')
          ..write('message: $message')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, message);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DebugTableData &&
          other.id == this.id &&
          other.message == this.message);
}

class DebugTableCompanion extends UpdateCompanion<DebugTableData> {
  final Value<int> id;
  final Value<String?> message;
  const DebugTableCompanion({
    this.id = const Value.absent(),
    this.message = const Value.absent(),
  });
  DebugTableCompanion.insert({
    this.id = const Value.absent(),
    this.message = const Value.absent(),
  });
  static Insertable<DebugTableData> custom({
    Expression<int>? id,
    Expression<String>? message,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (message != null) 'message': message,
    });
  }

  DebugTableCompanion copyWith({Value<int>? id, Value<String?>? message}) {
    return DebugTableCompanion(
      id: id ?? this.id,
      message: message ?? this.message,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DebugTableCompanion(')
          ..write('id: $id, ')
          ..write('message: $message')
          ..write(')'))
        .toString();
  }
}

class $AppMetaTableTable extends AppMetaTable
    with TableInfo<$AppMetaTableTable, AppMetaTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppMetaTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'appMeta';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppMetaTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppMetaTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppMetaTableData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
    );
  }

  @override
  $AppMetaTableTable createAlias(String alias) {
    return $AppMetaTableTable(attachedDatabase, alias);
  }
}

class AppMetaTableData extends DataClass
    implements Insertable<AppMetaTableData> {
  final String key;
  final String? value;
  const AppMetaTableData({required this.key, this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    return map;
  }

  AppMetaTableCompanion toCompanion(bool nullToAbsent) {
    return AppMetaTableCompanion(
      key: Value(key),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
    );
  }

  factory AppMetaTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppMetaTableData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String?>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String?>(value),
    };
  }

  AppMetaTableData copyWith({
    String? key,
    Value<String?> value = const Value.absent(),
  }) => AppMetaTableData(
    key: key ?? this.key,
    value: value.present ? value.value : this.value,
  );
  AppMetaTableData copyWithCompanion(AppMetaTableCompanion data) {
    return AppMetaTableData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppMetaTableData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppMetaTableData &&
          other.key == this.key &&
          other.value == this.value);
}

class AppMetaTableCompanion extends UpdateCompanion<AppMetaTableData> {
  final Value<String> key;
  final Value<String?> value;
  final Value<int> rowid;
  const AppMetaTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppMetaTableCompanion.insert({
    required String key,
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key);
  static Insertable<AppMetaTableData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppMetaTableCompanion copyWith({
    Value<String>? key,
    Value<String?>? value,
    Value<int>? rowid,
  }) {
    return AppMetaTableCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppMetaTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsValuesTableTable extends SettingsValuesTable
    with TableInfo<$SettingsValuesTableTable, SettingsValuesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsValuesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  List<GeneratedColumn> get $columns => [key, type, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settingsValues';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsValuesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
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
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingsValuesTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsValuesTableData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SettingsValuesTableTable createAlias(String alias) {
    return $SettingsValuesTableTable(attachedDatabase, alias);
  }
}

class SettingsValuesTableData extends DataClass
    implements Insertable<SettingsValuesTableData> {
  final String key;

  /// `SettingValueType` name (`bool` / `int` / `double` / `string` /
  /// `stringList`).
  final String type;

  /// Codec-encoded value (see `MetaSettingsValueCodec`).
  final String value;
  final DateTime updatedAt;
  const SettingsValuesTableData({
    required this.key,
    required this.type,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['type'] = Variable<String>(type);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SettingsValuesTableCompanion toCompanion(bool nullToAbsent) {
    return SettingsValuesTableCompanion(
      key: Value(key),
      type: Value(type),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory SettingsValuesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsValuesTableData(
      key: serializer.fromJson<String>(json['key']),
      type: serializer.fromJson<String>(json['type']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'type': serializer.toJson<String>(type),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SettingsValuesTableData copyWith({
    String? key,
    String? type,
    String? value,
    DateTime? updatedAt,
  }) => SettingsValuesTableData(
    key: key ?? this.key,
    type: type ?? this.type,
    value: value ?? this.value,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SettingsValuesTableData copyWithCompanion(SettingsValuesTableCompanion data) {
    return SettingsValuesTableData(
      key: data.key.present ? data.key.value : this.key,
      type: data.type.present ? data.type.value : this.type,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsValuesTableData(')
          ..write('key: $key, ')
          ..write('type: $type, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, type, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsValuesTableData &&
          other.key == this.key &&
          other.type == this.type &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class SettingsValuesTableCompanion
    extends UpdateCompanion<SettingsValuesTableData> {
  final Value<String> key;
  final Value<String> type;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SettingsValuesTableCompanion({
    this.key = const Value.absent(),
    this.type = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsValuesTableCompanion.insert({
    required String key,
    required String type,
    required String value,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       type = Value(type),
       value = Value(value);
  static Insertable<SettingsValuesTableData> custom({
    Expression<String>? key,
    Expression<String>? type,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (type != null) 'type': type,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsValuesTableCompanion copyWith({
    Value<String>? key,
    Value<String>? type,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SettingsValuesTableCompanion(
      key: key ?? this.key,
      type: type ?? this.type,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsValuesTableCompanion(')
          ..write('key: $key, ')
          ..write('type: $type, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VisibleRangePresetRowsTable extends VisibleRangePresetRows
    with TableInfo<$VisibleRangePresetRowsTable, VisibleRangePresetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VisibleRangePresetRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _filtersMeta = const VerificationMeta(
    'filters',
  );
  @override
  late final GeneratedColumn<String> filters = GeneratedColumn<String>(
    'filters',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _builtinMeta = const VerificationMeta(
    'builtin',
  );
  @override
  late final GeneratedColumn<bool> builtin = GeneratedColumn<bool>(
    'builtin',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("builtin" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    filters,
    builtin,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'visible_range_presets';
  @override
  VerificationContext validateIntegrity(
    Insertable<VisibleRangePresetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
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
    if (data.containsKey('filters')) {
      context.handle(
        _filtersMeta,
        filters.isAcceptableOrUnknown(data['filters']!, _filtersMeta),
      );
    }
    if (data.containsKey('builtin')) {
      context.handle(
        _builtinMeta,
        builtin.isAcceptableOrUnknown(data['builtin']!, _builtinMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VisibleRangePresetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VisibleRangePresetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      filters: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filters'],
      )!,
      builtin: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}builtin'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $VisibleRangePresetRowsTable createAlias(String alias) {
    return $VisibleRangePresetRowsTable(attachedDatabase, alias);
  }
}

class VisibleRangePresetRow extends DataClass
    implements Insertable<VisibleRangePresetRow> {
  final String id;
  final String name;

  /// Free-form user note, e.g. when and from what the base was pinned.
  final String description;

  /// JSON array of `CollectionFilter.toJsonMap()` bodies, AND-ed together.
  final String filters;

  /// Built-in presets are read-only and re-addable through the "re-add default
  /// restrictions" action.
  final bool builtin;
  final int position;
  const VisibleRangePresetRow({
    required this.id,
    required this.name,
    required this.description,
    required this.filters,
    required this.builtin,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['filters'] = Variable<String>(filters);
    map['builtin'] = Variable<bool>(builtin);
    map['position'] = Variable<int>(position);
    return map;
  }

  VisibleRangePresetRowsCompanion toCompanion(bool nullToAbsent) {
    return VisibleRangePresetRowsCompanion(
      id: Value(id),
      name: Value(name),
      description: Value(description),
      filters: Value(filters),
      builtin: Value(builtin),
      position: Value(position),
    );
  }

  factory VisibleRangePresetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VisibleRangePresetRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      filters: serializer.fromJson<String>(json['filters']),
      builtin: serializer.fromJson<bool>(json['builtin']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'filters': serializer.toJson<String>(filters),
      'builtin': serializer.toJson<bool>(builtin),
      'position': serializer.toJson<int>(position),
    };
  }

  VisibleRangePresetRow copyWith({
    String? id,
    String? name,
    String? description,
    String? filters,
    bool? builtin,
    int? position,
  }) => VisibleRangePresetRow(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    filters: filters ?? this.filters,
    builtin: builtin ?? this.builtin,
    position: position ?? this.position,
  );
  VisibleRangePresetRow copyWithCompanion(
    VisibleRangePresetRowsCompanion data,
  ) {
    return VisibleRangePresetRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      filters: data.filters.present ? data.filters.value : this.filters,
      builtin: data.builtin.present ? data.builtin.value : this.builtin,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangePresetRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('filters: $filters, ')
          ..write('builtin: $builtin, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, description, filters, builtin, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VisibleRangePresetRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.filters == this.filters &&
          other.builtin == this.builtin &&
          other.position == this.position);
}

class VisibleRangePresetRowsCompanion
    extends UpdateCompanion<VisibleRangePresetRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> description;
  final Value<String> filters;
  final Value<bool> builtin;
  final Value<int> position;
  final Value<int> rowid;
  const VisibleRangePresetRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.filters = const Value.absent(),
    this.builtin = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VisibleRangePresetRowsCompanion.insert({
    required String id,
    required String name,
    this.description = const Value.absent(),
    this.filters = const Value.absent(),
    this.builtin = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<VisibleRangePresetRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? filters,
    Expression<bool>? builtin,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (filters != null) 'filters': filters,
      if (builtin != null) 'builtin': builtin,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VisibleRangePresetRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? description,
    Value<String>? filters,
    Value<bool>? builtin,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return VisibleRangePresetRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      filters: filters ?? this.filters,
      builtin: builtin ?? this.builtin,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (filters.present) {
      map['filters'] = Variable<String>(filters.value);
    }
    if (builtin.present) {
      map['builtin'] = Variable<bool>(builtin.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangePresetRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('filters: $filters, ')
          ..write('builtin: $builtin, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VisibleRangeRowsTable extends VisibleRangeRows
    with TableInfo<$VisibleRangeRowsTable, VisibleRangeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VisibleRangeRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('group'),
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'ownerId',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _baseNameMeta = const VerificationMeta(
    'baseName',
  );
  @override
  late final GeneratedColumn<String> baseName = GeneratedColumn<String>(
    'baseName',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _basePresetIdMeta = const VerificationMeta(
    'basePresetId',
  );
  @override
  late final GeneratedColumn<String> basePresetId = GeneratedColumn<String>(
    'basePresetId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _baseFiltersMeta = const VerificationMeta(
    'baseFilters',
  );
  @override
  late final GeneratedColumn<String> baseFilters = GeneratedColumn<String>(
    'baseFilters',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _baseActiveMeta = const VerificationMeta(
    'baseActive',
  );
  @override
  late final GeneratedColumn<bool> baseActive = GeneratedColumn<bool>(
    'baseActive',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("baseActive" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _baseSurfacesMeta = const VerificationMeta(
    'baseSurfaces',
  );
  @override
  late final GeneratedColumn<int> baseSurfaces = GeneratedColumn<int>(
    'baseSurfaces',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _orderModeMeta = const VerificationMeta(
    'orderMode',
  );
  @override
  late final GeneratedColumn<String> orderMode = GeneratedColumn<String>(
    'orderMode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('intersectFirst'),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _lockedMeta = const VerificationMeta('locked');
  @override
  late final GeneratedColumn<bool> locked = GeneratedColumn<bool>(
    'locked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("locked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _permissionsMeta = const VerificationMeta(
    'permissions',
  );
  @override
  late final GeneratedColumn<String> permissions = GeneratedColumn<String>(
    'permissions',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  @override
  late final GeneratedColumn<int> expiresAt = GeneratedColumn<int>(
    'expiresAt',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _transientMeta = const VerificationMeta(
    'transient',
  );
  @override
  late final GeneratedColumn<bool> transient = GeneratedColumn<bool>(
    'transient',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("transient" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _returnToGroupIdMeta = const VerificationMeta(
    'returnToGroupId',
  );
  @override
  late final GeneratedColumn<String> returnToGroupId = GeneratedColumn<String>(
    'returnToGroupId',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scope,
    kind,
    ownerId,
    name,
    position,
    baseName,
    basePresetId,
    baseFilters,
    baseActive,
    baseSurfaces,
    orderMode,
    enabled,
    locked,
    permissions,
    expiresAt,
    transient,
    returnToGroupId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'visible_ranges';
  @override
  VerificationContext validateIntegrity(
    Insertable<VisibleRangeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('ownerId')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['ownerId']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('baseName')) {
      context.handle(
        _baseNameMeta,
        baseName.isAcceptableOrUnknown(data['baseName']!, _baseNameMeta),
      );
    }
    if (data.containsKey('basePresetId')) {
      context.handle(
        _basePresetIdMeta,
        basePresetId.isAcceptableOrUnknown(
          data['basePresetId']!,
          _basePresetIdMeta,
        ),
      );
    }
    if (data.containsKey('baseFilters')) {
      context.handle(
        _baseFiltersMeta,
        baseFilters.isAcceptableOrUnknown(
          data['baseFilters']!,
          _baseFiltersMeta,
        ),
      );
    }
    if (data.containsKey('baseActive')) {
      context.handle(
        _baseActiveMeta,
        baseActive.isAcceptableOrUnknown(data['baseActive']!, _baseActiveMeta),
      );
    }
    if (data.containsKey('baseSurfaces')) {
      context.handle(
        _baseSurfacesMeta,
        baseSurfaces.isAcceptableOrUnknown(
          data['baseSurfaces']!,
          _baseSurfacesMeta,
        ),
      );
    }
    if (data.containsKey('orderMode')) {
      context.handle(
        _orderModeMeta,
        orderMode.isAcceptableOrUnknown(data['orderMode']!, _orderModeMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('locked')) {
      context.handle(
        _lockedMeta,
        locked.isAcceptableOrUnknown(data['locked']!, _lockedMeta),
      );
    }
    if (data.containsKey('permissions')) {
      context.handle(
        _permissionsMeta,
        permissions.isAcceptableOrUnknown(
          data['permissions']!,
          _permissionsMeta,
        ),
      );
    }
    if (data.containsKey('expiresAt')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expiresAt']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('transient')) {
      context.handle(
        _transientMeta,
        transient.isAcceptableOrUnknown(data['transient']!, _transientMeta),
      );
    }
    if (data.containsKey('returnToGroupId')) {
      context.handle(
        _returnToGroupIdMeta,
        returnToGroupId.isAcceptableOrUnknown(
          data['returnToGroupId']!,
          _returnToGroupIdMeta,
        ),
      );
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VisibleRangeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VisibleRangeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ownerId'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      baseName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}baseName'],
      )!,
      basePresetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}basePresetId'],
      )!,
      baseFilters: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}baseFilters'],
      )!,
      baseActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}baseActive'],
      )!,
      baseSurfaces: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}baseSurfaces'],
      )!,
      orderMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}orderMode'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      locked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}locked'],
      )!,
      permissions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}permissions'],
      ),
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expiresAt'],
      ),
      transient: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}transient'],
      )!,
      returnToGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}returnToGroupId'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
    );
  }

  @override
  $VisibleRangeRowsTable createAlias(String alias) {
    return $VisibleRangeRowsTable(attachedDatabase, alias);
  }
}

class VisibleRangeRow extends DataClass implements Insertable<VisibleRangeRow> {
  final String id;
  final String scope;

  /// `group` (a selectable group) or `outside` (the scope-wide pool). The
  /// outside pool has no source role and is not offered as a browsable group.
  final String kind;

  /// Owner of the range: the group id, or `gallery.outside` for the outside
  /// pool. Wallpaper groups keep owning exactly one pool.
  final String ownerId;

  /// Group name. Empty means the scope's default label; a value starting with
  /// `@` is an ARB key, anything else is user text.
  final String name;

  /// Display order inside the scope; the group number is derived from it.
  final int position;

  /// Legacy v18 base snapshot, read only by the v19 migration.
  ///
  /// The base became a `source` rule in v19; the columns stay one release so a
  /// rollback can still read the old shape. New writes leave them at their
  /// defaults.
  final String baseName;

  /// Legacy v18 preset reference. See [baseName].
  final String basePresetId;

  /// Legacy v18 base filters. See [baseName].
  final String baseFilters;

  /// Legacy v18 base switch. See [baseName].
  final bool baseActive;

  /// Legacy v18 base surface marks. See [baseName].
  final int baseSurfaces;

  /// `intersectFirst` (restrictions before supplements) or `unionFirst`
  /// (supplements before restrictions).
  final String orderMode;

  /// Whether the group is listed and applied. A disabled group is kept as data.
  final bool enabled;
  final bool locked;

  /// JSON of `VisibleRangePermissions`; null means the default (read-only with
  /// sharing allowed).
  final String? permissions;

  /// Absolute end of a temporary visibility session, or null when the group is
  /// not on a clock.
  final int? expiresAt;

  /// Whether the group was created for one temporary session and is deleted
  /// when that session ends.
  final bool transient;

  /// Group browsing returns to when the temporary session ends.
  final String? returnToGroupId;
  final int createdAt;
  final int updatedAt;
  const VisibleRangeRow({
    required this.id,
    required this.scope,
    required this.kind,
    required this.ownerId,
    required this.name,
    required this.position,
    required this.baseName,
    required this.basePresetId,
    required this.baseFilters,
    required this.baseActive,
    required this.baseSurfaces,
    required this.orderMode,
    required this.enabled,
    required this.locked,
    this.permissions,
    this.expiresAt,
    required this.transient,
    this.returnToGroupId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['scope'] = Variable<String>(scope);
    map['kind'] = Variable<String>(kind);
    map['ownerId'] = Variable<String>(ownerId);
    map['name'] = Variable<String>(name);
    map['position'] = Variable<int>(position);
    map['baseName'] = Variable<String>(baseName);
    map['basePresetId'] = Variable<String>(basePresetId);
    map['baseFilters'] = Variable<String>(baseFilters);
    map['baseActive'] = Variable<bool>(baseActive);
    map['baseSurfaces'] = Variable<int>(baseSurfaces);
    map['orderMode'] = Variable<String>(orderMode);
    map['enabled'] = Variable<bool>(enabled);
    map['locked'] = Variable<bool>(locked);
    if (!nullToAbsent || permissions != null) {
      map['permissions'] = Variable<String>(permissions);
    }
    if (!nullToAbsent || expiresAt != null) {
      map['expiresAt'] = Variable<int>(expiresAt);
    }
    map['transient'] = Variable<bool>(transient);
    if (!nullToAbsent || returnToGroupId != null) {
      map['returnToGroupId'] = Variable<String>(returnToGroupId);
    }
    map['createdAt'] = Variable<int>(createdAt);
    map['updatedAt'] = Variable<int>(updatedAt);
    return map;
  }

  VisibleRangeRowsCompanion toCompanion(bool nullToAbsent) {
    return VisibleRangeRowsCompanion(
      id: Value(id),
      scope: Value(scope),
      kind: Value(kind),
      ownerId: Value(ownerId),
      name: Value(name),
      position: Value(position),
      baseName: Value(baseName),
      basePresetId: Value(basePresetId),
      baseFilters: Value(baseFilters),
      baseActive: Value(baseActive),
      baseSurfaces: Value(baseSurfaces),
      orderMode: Value(orderMode),
      enabled: Value(enabled),
      locked: Value(locked),
      permissions: permissions == null && nullToAbsent
          ? const Value.absent()
          : Value(permissions),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      transient: Value(transient),
      returnToGroupId: returnToGroupId == null && nullToAbsent
          ? const Value.absent()
          : Value(returnToGroupId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory VisibleRangeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VisibleRangeRow(
      id: serializer.fromJson<String>(json['id']),
      scope: serializer.fromJson<String>(json['scope']),
      kind: serializer.fromJson<String>(json['kind']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      name: serializer.fromJson<String>(json['name']),
      position: serializer.fromJson<int>(json['position']),
      baseName: serializer.fromJson<String>(json['baseName']),
      basePresetId: serializer.fromJson<String>(json['basePresetId']),
      baseFilters: serializer.fromJson<String>(json['baseFilters']),
      baseActive: serializer.fromJson<bool>(json['baseActive']),
      baseSurfaces: serializer.fromJson<int>(json['baseSurfaces']),
      orderMode: serializer.fromJson<String>(json['orderMode']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      locked: serializer.fromJson<bool>(json['locked']),
      permissions: serializer.fromJson<String?>(json['permissions']),
      expiresAt: serializer.fromJson<int?>(json['expiresAt']),
      transient: serializer.fromJson<bool>(json['transient']),
      returnToGroupId: serializer.fromJson<String?>(json['returnToGroupId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scope': serializer.toJson<String>(scope),
      'kind': serializer.toJson<String>(kind),
      'ownerId': serializer.toJson<String>(ownerId),
      'name': serializer.toJson<String>(name),
      'position': serializer.toJson<int>(position),
      'baseName': serializer.toJson<String>(baseName),
      'basePresetId': serializer.toJson<String>(basePresetId),
      'baseFilters': serializer.toJson<String>(baseFilters),
      'baseActive': serializer.toJson<bool>(baseActive),
      'baseSurfaces': serializer.toJson<int>(baseSurfaces),
      'orderMode': serializer.toJson<String>(orderMode),
      'enabled': serializer.toJson<bool>(enabled),
      'locked': serializer.toJson<bool>(locked),
      'permissions': serializer.toJson<String?>(permissions),
      'expiresAt': serializer.toJson<int?>(expiresAt),
      'transient': serializer.toJson<bool>(transient),
      'returnToGroupId': serializer.toJson<String?>(returnToGroupId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  VisibleRangeRow copyWith({
    String? id,
    String? scope,
    String? kind,
    String? ownerId,
    String? name,
    int? position,
    String? baseName,
    String? basePresetId,
    String? baseFilters,
    bool? baseActive,
    int? baseSurfaces,
    String? orderMode,
    bool? enabled,
    bool? locked,
    Value<String?> permissions = const Value.absent(),
    Value<int?> expiresAt = const Value.absent(),
    bool? transient,
    Value<String?> returnToGroupId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => VisibleRangeRow(
    id: id ?? this.id,
    scope: scope ?? this.scope,
    kind: kind ?? this.kind,
    ownerId: ownerId ?? this.ownerId,
    name: name ?? this.name,
    position: position ?? this.position,
    baseName: baseName ?? this.baseName,
    basePresetId: basePresetId ?? this.basePresetId,
    baseFilters: baseFilters ?? this.baseFilters,
    baseActive: baseActive ?? this.baseActive,
    baseSurfaces: baseSurfaces ?? this.baseSurfaces,
    orderMode: orderMode ?? this.orderMode,
    enabled: enabled ?? this.enabled,
    locked: locked ?? this.locked,
    permissions: permissions.present ? permissions.value : this.permissions,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    transient: transient ?? this.transient,
    returnToGroupId: returnToGroupId.present
        ? returnToGroupId.value
        : this.returnToGroupId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  VisibleRangeRow copyWithCompanion(VisibleRangeRowsCompanion data) {
    return VisibleRangeRow(
      id: data.id.present ? data.id.value : this.id,
      scope: data.scope.present ? data.scope.value : this.scope,
      kind: data.kind.present ? data.kind.value : this.kind,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      name: data.name.present ? data.name.value : this.name,
      position: data.position.present ? data.position.value : this.position,
      baseName: data.baseName.present ? data.baseName.value : this.baseName,
      basePresetId: data.basePresetId.present
          ? data.basePresetId.value
          : this.basePresetId,
      baseFilters: data.baseFilters.present
          ? data.baseFilters.value
          : this.baseFilters,
      baseActive: data.baseActive.present
          ? data.baseActive.value
          : this.baseActive,
      baseSurfaces: data.baseSurfaces.present
          ? data.baseSurfaces.value
          : this.baseSurfaces,
      orderMode: data.orderMode.present ? data.orderMode.value : this.orderMode,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      locked: data.locked.present ? data.locked.value : this.locked,
      permissions: data.permissions.present
          ? data.permissions.value
          : this.permissions,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      transient: data.transient.present ? data.transient.value : this.transient,
      returnToGroupId: data.returnToGroupId.present
          ? data.returnToGroupId.value
          : this.returnToGroupId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangeRow(')
          ..write('id: $id, ')
          ..write('scope: $scope, ')
          ..write('kind: $kind, ')
          ..write('ownerId: $ownerId, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('baseName: $baseName, ')
          ..write('basePresetId: $basePresetId, ')
          ..write('baseFilters: $baseFilters, ')
          ..write('baseActive: $baseActive, ')
          ..write('baseSurfaces: $baseSurfaces, ')
          ..write('orderMode: $orderMode, ')
          ..write('enabled: $enabled, ')
          ..write('locked: $locked, ')
          ..write('permissions: $permissions, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('transient: $transient, ')
          ..write('returnToGroupId: $returnToGroupId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    scope,
    kind,
    ownerId,
    name,
    position,
    baseName,
    basePresetId,
    baseFilters,
    baseActive,
    baseSurfaces,
    orderMode,
    enabled,
    locked,
    permissions,
    expiresAt,
    transient,
    returnToGroupId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VisibleRangeRow &&
          other.id == this.id &&
          other.scope == this.scope &&
          other.kind == this.kind &&
          other.ownerId == this.ownerId &&
          other.name == this.name &&
          other.position == this.position &&
          other.baseName == this.baseName &&
          other.basePresetId == this.basePresetId &&
          other.baseFilters == this.baseFilters &&
          other.baseActive == this.baseActive &&
          other.baseSurfaces == this.baseSurfaces &&
          other.orderMode == this.orderMode &&
          other.enabled == this.enabled &&
          other.locked == this.locked &&
          other.permissions == this.permissions &&
          other.expiresAt == this.expiresAt &&
          other.transient == this.transient &&
          other.returnToGroupId == this.returnToGroupId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class VisibleRangeRowsCompanion extends UpdateCompanion<VisibleRangeRow> {
  final Value<String> id;
  final Value<String> scope;
  final Value<String> kind;
  final Value<String> ownerId;
  final Value<String> name;
  final Value<int> position;
  final Value<String> baseName;
  final Value<String> basePresetId;
  final Value<String> baseFilters;
  final Value<bool> baseActive;
  final Value<int> baseSurfaces;
  final Value<String> orderMode;
  final Value<bool> enabled;
  final Value<bool> locked;
  final Value<String?> permissions;
  final Value<int?> expiresAt;
  final Value<bool> transient;
  final Value<String?> returnToGroupId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const VisibleRangeRowsCompanion({
    this.id = const Value.absent(),
    this.scope = const Value.absent(),
    this.kind = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.baseName = const Value.absent(),
    this.basePresetId = const Value.absent(),
    this.baseFilters = const Value.absent(),
    this.baseActive = const Value.absent(),
    this.baseSurfaces = const Value.absent(),
    this.orderMode = const Value.absent(),
    this.enabled = const Value.absent(),
    this.locked = const Value.absent(),
    this.permissions = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.transient = const Value.absent(),
    this.returnToGroupId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VisibleRangeRowsCompanion.insert({
    required String id,
    required String scope,
    this.kind = const Value.absent(),
    required String ownerId,
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.baseName = const Value.absent(),
    this.basePresetId = const Value.absent(),
    this.baseFilters = const Value.absent(),
    this.baseActive = const Value.absent(),
    this.baseSurfaces = const Value.absent(),
    this.orderMode = const Value.absent(),
    this.enabled = const Value.absent(),
    this.locked = const Value.absent(),
    this.permissions = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.transient = const Value.absent(),
    this.returnToGroupId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scope = Value(scope),
       ownerId = Value(ownerId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<VisibleRangeRow> custom({
    Expression<String>? id,
    Expression<String>? scope,
    Expression<String>? kind,
    Expression<String>? ownerId,
    Expression<String>? name,
    Expression<int>? position,
    Expression<String>? baseName,
    Expression<String>? basePresetId,
    Expression<String>? baseFilters,
    Expression<bool>? baseActive,
    Expression<int>? baseSurfaces,
    Expression<String>? orderMode,
    Expression<bool>? enabled,
    Expression<bool>? locked,
    Expression<String>? permissions,
    Expression<int>? expiresAt,
    Expression<bool>? transient,
    Expression<String>? returnToGroupId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scope != null) 'scope': scope,
      if (kind != null) 'kind': kind,
      if (ownerId != null) 'ownerId': ownerId,
      if (name != null) 'name': name,
      if (position != null) 'position': position,
      if (baseName != null) 'baseName': baseName,
      if (basePresetId != null) 'basePresetId': basePresetId,
      if (baseFilters != null) 'baseFilters': baseFilters,
      if (baseActive != null) 'baseActive': baseActive,
      if (baseSurfaces != null) 'baseSurfaces': baseSurfaces,
      if (orderMode != null) 'orderMode': orderMode,
      if (enabled != null) 'enabled': enabled,
      if (locked != null) 'locked': locked,
      if (permissions != null) 'permissions': permissions,
      if (expiresAt != null) 'expiresAt': expiresAt,
      if (transient != null) 'transient': transient,
      if (returnToGroupId != null) 'returnToGroupId': returnToGroupId,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VisibleRangeRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? scope,
    Value<String>? kind,
    Value<String>? ownerId,
    Value<String>? name,
    Value<int>? position,
    Value<String>? baseName,
    Value<String>? basePresetId,
    Value<String>? baseFilters,
    Value<bool>? baseActive,
    Value<int>? baseSurfaces,
    Value<String>? orderMode,
    Value<bool>? enabled,
    Value<bool>? locked,
    Value<String?>? permissions,
    Value<int?>? expiresAt,
    Value<bool>? transient,
    Value<String?>? returnToGroupId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return VisibleRangeRowsCompanion(
      id: id ?? this.id,
      scope: scope ?? this.scope,
      kind: kind ?? this.kind,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      position: position ?? this.position,
      baseName: baseName ?? this.baseName,
      basePresetId: basePresetId ?? this.basePresetId,
      baseFilters: baseFilters ?? this.baseFilters,
      baseActive: baseActive ?? this.baseActive,
      baseSurfaces: baseSurfaces ?? this.baseSurfaces,
      orderMode: orderMode ?? this.orderMode,
      enabled: enabled ?? this.enabled,
      locked: locked ?? this.locked,
      permissions: permissions ?? this.permissions,
      expiresAt: expiresAt ?? this.expiresAt,
      transient: transient ?? this.transient,
      returnToGroupId: returnToGroupId ?? this.returnToGroupId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (ownerId.present) {
      map['ownerId'] = Variable<String>(ownerId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (baseName.present) {
      map['baseName'] = Variable<String>(baseName.value);
    }
    if (basePresetId.present) {
      map['basePresetId'] = Variable<String>(basePresetId.value);
    }
    if (baseFilters.present) {
      map['baseFilters'] = Variable<String>(baseFilters.value);
    }
    if (baseActive.present) {
      map['baseActive'] = Variable<bool>(baseActive.value);
    }
    if (baseSurfaces.present) {
      map['baseSurfaces'] = Variable<int>(baseSurfaces.value);
    }
    if (orderMode.present) {
      map['orderMode'] = Variable<String>(orderMode.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (locked.present) {
      map['locked'] = Variable<bool>(locked.value);
    }
    if (permissions.present) {
      map['permissions'] = Variable<String>(permissions.value);
    }
    if (expiresAt.present) {
      map['expiresAt'] = Variable<int>(expiresAt.value);
    }
    if (transient.present) {
      map['transient'] = Variable<bool>(transient.value);
    }
    if (returnToGroupId.present) {
      map['returnToGroupId'] = Variable<String>(returnToGroupId.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangeRowsCompanion(')
          ..write('id: $id, ')
          ..write('scope: $scope, ')
          ..write('kind: $kind, ')
          ..write('ownerId: $ownerId, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('baseName: $baseName, ')
          ..write('basePresetId: $basePresetId, ')
          ..write('baseFilters: $baseFilters, ')
          ..write('baseActive: $baseActive, ')
          ..write('baseSurfaces: $baseSurfaces, ')
          ..write('orderMode: $orderMode, ')
          ..write('enabled: $enabled, ')
          ..write('locked: $locked, ')
          ..write('permissions: $permissions, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('transient: $transient, ')
          ..write('returnToGroupId: $returnToGroupId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VisibleRangeRuleRowsTable extends VisibleRangeRuleRows
    with TableInfo<$VisibleRangeRuleRowsTable, VisibleRangeRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VisibleRangeRuleRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rangeIdMeta = const VerificationMeta(
    'rangeId',
  );
  @override
  late final GeneratedColumn<String> rangeId = GeneratedColumn<String>(
    'rangeId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _filtersMeta = const VerificationMeta(
    'filters',
  );
  @override
  late final GeneratedColumn<String> filters = GeneratedColumn<String>(
    'filters',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _surfacesMeta = const VerificationMeta(
    'surfaces',
  );
  @override
  late final GeneratedColumn<int> surfaces = GeneratedColumn<int>(
    'surfaces',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    rangeId,
    kind,
    position,
    label,
    description,
    filters,
    active,
    surfaces,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'visible_range_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<VisibleRangeRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('rangeId')) {
      context.handle(
        _rangeIdMeta,
        rangeId.isAcceptableOrUnknown(data['rangeId']!, _rangeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rangeIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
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
    if (data.containsKey('filters')) {
      context.handle(
        _filtersMeta,
        filters.isAcceptableOrUnknown(data['filters']!, _filtersMeta),
      );
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    }
    if (data.containsKey('surfaces')) {
      context.handle(
        _surfacesMeta,
        surfaces.isAcceptableOrUnknown(data['surfaces']!, _surfacesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VisibleRangeRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VisibleRangeRuleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      rangeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rangeId'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      filters: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filters'],
      )!,
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      surfaces: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}surfaces'],
      )!,
    );
  }

  @override
  $VisibleRangeRuleRowsTable createAlias(String alias) {
    return $VisibleRangeRuleRowsTable(attachedDatabase, alias);
  }
}

class VisibleRangeRuleRow extends DataClass
    implements Insertable<VisibleRangeRuleRow> {
  final String id;
  final String rangeId;
  final String kind;
  final int position;
  final String label;

  /// Free-form user note, e.g. when and from what the rule was pinned.
  final String description;

  /// JSON array of filter bodies.
  final String filters;

  /// Whether the rule takes part in the gallery range.
  ///
  /// Wallpaper groups store their switch in [surfaces] instead: a condition is
  /// enabled on a surface by marking it, so this column is always true there.
  final bool active;

  /// Which wallpaper surfaces use this rule, as a bit mask (`1` home, `2` lock).
  ///
  /// `0` is a condition kept in the pool but used by neither surface: the page
  /// still lists it so it can be switched back on.
  final int surfaces;
  const VisibleRangeRuleRow({
    required this.id,
    required this.rangeId,
    required this.kind,
    required this.position,
    required this.label,
    required this.description,
    required this.filters,
    required this.active,
    required this.surfaces,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['rangeId'] = Variable<String>(rangeId);
    map['kind'] = Variable<String>(kind);
    map['position'] = Variable<int>(position);
    map['label'] = Variable<String>(label);
    map['description'] = Variable<String>(description);
    map['filters'] = Variable<String>(filters);
    map['active'] = Variable<bool>(active);
    map['surfaces'] = Variable<int>(surfaces);
    return map;
  }

  VisibleRangeRuleRowsCompanion toCompanion(bool nullToAbsent) {
    return VisibleRangeRuleRowsCompanion(
      id: Value(id),
      rangeId: Value(rangeId),
      kind: Value(kind),
      position: Value(position),
      label: Value(label),
      description: Value(description),
      filters: Value(filters),
      active: Value(active),
      surfaces: Value(surfaces),
    );
  }

  factory VisibleRangeRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VisibleRangeRuleRow(
      id: serializer.fromJson<String>(json['id']),
      rangeId: serializer.fromJson<String>(json['rangeId']),
      kind: serializer.fromJson<String>(json['kind']),
      position: serializer.fromJson<int>(json['position']),
      label: serializer.fromJson<String>(json['label']),
      description: serializer.fromJson<String>(json['description']),
      filters: serializer.fromJson<String>(json['filters']),
      active: serializer.fromJson<bool>(json['active']),
      surfaces: serializer.fromJson<int>(json['surfaces']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'rangeId': serializer.toJson<String>(rangeId),
      'kind': serializer.toJson<String>(kind),
      'position': serializer.toJson<int>(position),
      'label': serializer.toJson<String>(label),
      'description': serializer.toJson<String>(description),
      'filters': serializer.toJson<String>(filters),
      'active': serializer.toJson<bool>(active),
      'surfaces': serializer.toJson<int>(surfaces),
    };
  }

  VisibleRangeRuleRow copyWith({
    String? id,
    String? rangeId,
    String? kind,
    int? position,
    String? label,
    String? description,
    String? filters,
    bool? active,
    int? surfaces,
  }) => VisibleRangeRuleRow(
    id: id ?? this.id,
    rangeId: rangeId ?? this.rangeId,
    kind: kind ?? this.kind,
    position: position ?? this.position,
    label: label ?? this.label,
    description: description ?? this.description,
    filters: filters ?? this.filters,
    active: active ?? this.active,
    surfaces: surfaces ?? this.surfaces,
  );
  VisibleRangeRuleRow copyWithCompanion(VisibleRangeRuleRowsCompanion data) {
    return VisibleRangeRuleRow(
      id: data.id.present ? data.id.value : this.id,
      rangeId: data.rangeId.present ? data.rangeId.value : this.rangeId,
      kind: data.kind.present ? data.kind.value : this.kind,
      position: data.position.present ? data.position.value : this.position,
      label: data.label.present ? data.label.value : this.label,
      description: data.description.present
          ? data.description.value
          : this.description,
      filters: data.filters.present ? data.filters.value : this.filters,
      active: data.active.present ? data.active.value : this.active,
      surfaces: data.surfaces.present ? data.surfaces.value : this.surfaces,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangeRuleRow(')
          ..write('id: $id, ')
          ..write('rangeId: $rangeId, ')
          ..write('kind: $kind, ')
          ..write('position: $position, ')
          ..write('label: $label, ')
          ..write('description: $description, ')
          ..write('filters: $filters, ')
          ..write('active: $active, ')
          ..write('surfaces: $surfaces')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    rangeId,
    kind,
    position,
    label,
    description,
    filters,
    active,
    surfaces,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VisibleRangeRuleRow &&
          other.id == this.id &&
          other.rangeId == this.rangeId &&
          other.kind == this.kind &&
          other.position == this.position &&
          other.label == this.label &&
          other.description == this.description &&
          other.filters == this.filters &&
          other.active == this.active &&
          other.surfaces == this.surfaces);
}

class VisibleRangeRuleRowsCompanion
    extends UpdateCompanion<VisibleRangeRuleRow> {
  final Value<String> id;
  final Value<String> rangeId;
  final Value<String> kind;
  final Value<int> position;
  final Value<String> label;
  final Value<String> description;
  final Value<String> filters;
  final Value<bool> active;
  final Value<int> surfaces;
  final Value<int> rowid;
  const VisibleRangeRuleRowsCompanion({
    this.id = const Value.absent(),
    this.rangeId = const Value.absent(),
    this.kind = const Value.absent(),
    this.position = const Value.absent(),
    this.label = const Value.absent(),
    this.description = const Value.absent(),
    this.filters = const Value.absent(),
    this.active = const Value.absent(),
    this.surfaces = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VisibleRangeRuleRowsCompanion.insert({
    required String id,
    required String rangeId,
    required String kind,
    this.position = const Value.absent(),
    this.label = const Value.absent(),
    this.description = const Value.absent(),
    this.filters = const Value.absent(),
    this.active = const Value.absent(),
    this.surfaces = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       rangeId = Value(rangeId),
       kind = Value(kind);
  static Insertable<VisibleRangeRuleRow> custom({
    Expression<String>? id,
    Expression<String>? rangeId,
    Expression<String>? kind,
    Expression<int>? position,
    Expression<String>? label,
    Expression<String>? description,
    Expression<String>? filters,
    Expression<bool>? active,
    Expression<int>? surfaces,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rangeId != null) 'rangeId': rangeId,
      if (kind != null) 'kind': kind,
      if (position != null) 'position': position,
      if (label != null) 'label': label,
      if (description != null) 'description': description,
      if (filters != null) 'filters': filters,
      if (active != null) 'active': active,
      if (surfaces != null) 'surfaces': surfaces,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VisibleRangeRuleRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? rangeId,
    Value<String>? kind,
    Value<int>? position,
    Value<String>? label,
    Value<String>? description,
    Value<String>? filters,
    Value<bool>? active,
    Value<int>? surfaces,
    Value<int>? rowid,
  }) {
    return VisibleRangeRuleRowsCompanion(
      id: id ?? this.id,
      rangeId: rangeId ?? this.rangeId,
      kind: kind ?? this.kind,
      position: position ?? this.position,
      label: label ?? this.label,
      description: description ?? this.description,
      filters: filters ?? this.filters,
      active: active ?? this.active,
      surfaces: surfaces ?? this.surfaces,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (rangeId.present) {
      map['rangeId'] = Variable<String>(rangeId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (filters.present) {
      map['filters'] = Variable<String>(filters.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (surfaces.present) {
      map['surfaces'] = Variable<int>(surfaces.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangeRuleRowsCompanion(')
          ..write('id: $id, ')
          ..write('rangeId: $rangeId, ')
          ..write('kind: $kind, ')
          ..write('position: $position, ')
          ..write('label: $label, ')
          ..write('description: $description, ')
          ..write('filters: $filters, ')
          ..write('active: $active, ')
          ..write('surfaces: $surfaces, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VisibleRangeRuleUsageRowsTable extends VisibleRangeRuleUsageRows
    with TableInfo<$VisibleRangeRuleUsageRowsTable, VisibleRangeRuleUsageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VisibleRangeRuleUsageRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rangeIdMeta = const VerificationMeta(
    'rangeId',
  );
  @override
  late final GeneratedColumn<String> rangeId = GeneratedColumn<String>(
    'rangeId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'targetId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usedAtMeta = const VerificationMeta('usedAt');
  @override
  late final GeneratedColumn<int> usedAt = GeneratedColumn<int>(
    'usedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, rangeId, targetId, kind, usedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'visible_range_rule_usage';
  @override
  VerificationContext validateIntegrity(
    Insertable<VisibleRangeRuleUsageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('rangeId')) {
      context.handle(
        _rangeIdMeta,
        rangeId.isAcceptableOrUnknown(data['rangeId']!, _rangeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_rangeIdMeta);
    }
    if (data.containsKey('targetId')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['targetId']!, _targetIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('usedAt')) {
      context.handle(
        _usedAtMeta,
        usedAt.isAcceptableOrUnknown(data['usedAt']!, _usedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_usedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VisibleRangeRuleUsageRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VisibleRangeRuleUsageRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      rangeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rangeId'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}targetId'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      usedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}usedAt'],
      )!,
    );
  }

  @override
  $VisibleRangeRuleUsageRowsTable createAlias(String alias) {
    return $VisibleRangeRuleUsageRowsTable(attachedDatabase, alias);
  }
}

class VisibleRangeRuleUsageRow extends DataClass
    implements Insertable<VisibleRangeRuleUsageRow> {
  /// `rule.<ruleId>` or `base.<rangeId>`.
  final String id;
  final String rangeId;

  /// Rule id, or empty for a legacy base target.
  final String targetId;

  /// `base` (the source section), `restriction` or `supplement`.
  final String kind;
  final int usedAt;
  const VisibleRangeRuleUsageRow({
    required this.id,
    required this.rangeId,
    required this.targetId,
    required this.kind,
    required this.usedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['rangeId'] = Variable<String>(rangeId);
    map['targetId'] = Variable<String>(targetId);
    map['kind'] = Variable<String>(kind);
    map['usedAt'] = Variable<int>(usedAt);
    return map;
  }

  VisibleRangeRuleUsageRowsCompanion toCompanion(bool nullToAbsent) {
    return VisibleRangeRuleUsageRowsCompanion(
      id: Value(id),
      rangeId: Value(rangeId),
      targetId: Value(targetId),
      kind: Value(kind),
      usedAt: Value(usedAt),
    );
  }

  factory VisibleRangeRuleUsageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VisibleRangeRuleUsageRow(
      id: serializer.fromJson<String>(json['id']),
      rangeId: serializer.fromJson<String>(json['rangeId']),
      targetId: serializer.fromJson<String>(json['targetId']),
      kind: serializer.fromJson<String>(json['kind']),
      usedAt: serializer.fromJson<int>(json['usedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'rangeId': serializer.toJson<String>(rangeId),
      'targetId': serializer.toJson<String>(targetId),
      'kind': serializer.toJson<String>(kind),
      'usedAt': serializer.toJson<int>(usedAt),
    };
  }

  VisibleRangeRuleUsageRow copyWith({
    String? id,
    String? rangeId,
    String? targetId,
    String? kind,
    int? usedAt,
  }) => VisibleRangeRuleUsageRow(
    id: id ?? this.id,
    rangeId: rangeId ?? this.rangeId,
    targetId: targetId ?? this.targetId,
    kind: kind ?? this.kind,
    usedAt: usedAt ?? this.usedAt,
  );
  VisibleRangeRuleUsageRow copyWithCompanion(
    VisibleRangeRuleUsageRowsCompanion data,
  ) {
    return VisibleRangeRuleUsageRow(
      id: data.id.present ? data.id.value : this.id,
      rangeId: data.rangeId.present ? data.rangeId.value : this.rangeId,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      kind: data.kind.present ? data.kind.value : this.kind,
      usedAt: data.usedAt.present ? data.usedAt.value : this.usedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangeRuleUsageRow(')
          ..write('id: $id, ')
          ..write('rangeId: $rangeId, ')
          ..write('targetId: $targetId, ')
          ..write('kind: $kind, ')
          ..write('usedAt: $usedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, rangeId, targetId, kind, usedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VisibleRangeRuleUsageRow &&
          other.id == this.id &&
          other.rangeId == this.rangeId &&
          other.targetId == this.targetId &&
          other.kind == this.kind &&
          other.usedAt == this.usedAt);
}

class VisibleRangeRuleUsageRowsCompanion
    extends UpdateCompanion<VisibleRangeRuleUsageRow> {
  final Value<String> id;
  final Value<String> rangeId;
  final Value<String> targetId;
  final Value<String> kind;
  final Value<int> usedAt;
  final Value<int> rowid;
  const VisibleRangeRuleUsageRowsCompanion({
    this.id = const Value.absent(),
    this.rangeId = const Value.absent(),
    this.targetId = const Value.absent(),
    this.kind = const Value.absent(),
    this.usedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VisibleRangeRuleUsageRowsCompanion.insert({
    required String id,
    required String rangeId,
    this.targetId = const Value.absent(),
    required String kind,
    required int usedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       rangeId = Value(rangeId),
       kind = Value(kind),
       usedAt = Value(usedAt);
  static Insertable<VisibleRangeRuleUsageRow> custom({
    Expression<String>? id,
    Expression<String>? rangeId,
    Expression<String>? targetId,
    Expression<String>? kind,
    Expression<int>? usedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rangeId != null) 'rangeId': rangeId,
      if (targetId != null) 'targetId': targetId,
      if (kind != null) 'kind': kind,
      if (usedAt != null) 'usedAt': usedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VisibleRangeRuleUsageRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? rangeId,
    Value<String>? targetId,
    Value<String>? kind,
    Value<int>? usedAt,
    Value<int>? rowid,
  }) {
    return VisibleRangeRuleUsageRowsCompanion(
      id: id ?? this.id,
      rangeId: rangeId ?? this.rangeId,
      targetId: targetId ?? this.targetId,
      kind: kind ?? this.kind,
      usedAt: usedAt ?? this.usedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (rangeId.present) {
      map['rangeId'] = Variable<String>(rangeId.value);
    }
    if (targetId.present) {
      map['targetId'] = Variable<String>(targetId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (usedAt.present) {
      map['usedAt'] = Variable<int>(usedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangeRuleUsageRowsCompanion(')
          ..write('id: $id, ')
          ..write('rangeId: $rangeId, ')
          ..write('targetId: $targetId, ')
          ..write('kind: $kind, ')
          ..write('usedAt: $usedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VisibleRangeKeyValuesTable extends VisibleRangeKeyValues
    with TableInfo<$VisibleRangeKeyValuesTable, VisibleRangeKeyValue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VisibleRangeKeyValuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'visible_range_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<VisibleRangeKeyValue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  VisibleRangeKeyValue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VisibleRangeKeyValue(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
    );
  }

  @override
  $VisibleRangeKeyValuesTable createAlias(String alias) {
    return $VisibleRangeKeyValuesTable(attachedDatabase, alias);
  }
}

class VisibleRangeKeyValue extends DataClass
    implements Insertable<VisibleRangeKeyValue> {
  final String key;
  final String? value;
  const VisibleRangeKeyValue({required this.key, this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    return map;
  }

  VisibleRangeKeyValuesCompanion toCompanion(bool nullToAbsent) {
    return VisibleRangeKeyValuesCompanion(
      key: Value(key),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
    );
  }

  factory VisibleRangeKeyValue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VisibleRangeKeyValue(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String?>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String?>(value),
    };
  }

  VisibleRangeKeyValue copyWith({
    String? key,
    Value<String?> value = const Value.absent(),
  }) => VisibleRangeKeyValue(
    key: key ?? this.key,
    value: value.present ? value.value : this.value,
  );
  VisibleRangeKeyValue copyWithCompanion(VisibleRangeKeyValuesCompanion data) {
    return VisibleRangeKeyValue(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangeKeyValue(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VisibleRangeKeyValue &&
          other.key == this.key &&
          other.value == this.value);
}

class VisibleRangeKeyValuesCompanion
    extends UpdateCompanion<VisibleRangeKeyValue> {
  final Value<String> key;
  final Value<String?> value;
  final Value<int> rowid;
  const VisibleRangeKeyValuesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VisibleRangeKeyValuesCompanion.insert({
    required String key,
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key);
  static Insertable<VisibleRangeKeyValue> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VisibleRangeKeyValuesCompanion copyWith({
    Value<String>? key,
    Value<String?>? value,
    Value<int>? rowid,
  }) {
    return VisibleRangeKeyValuesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VisibleRangeKeyValuesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WallpaperGroupRowsTable extends WallpaperGroupRows
    with TableInfo<$WallpaperGroupRowsTable, WallpaperGroupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WallpaperGroupRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _currentMeta = const VerificationMeta(
    'current',
  );
  @override
  late final GeneratedColumn<bool> current = GeneratedColumn<bool>(
    'current',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("current" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectsMeta = const VerificationMeta(
    'effects',
  );
  @override
  late final GeneratedColumn<String> effects = GeneratedColumn<String>(
    'effects',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _intervalMeta = const VerificationMeta(
    'interval',
  );
  @override
  late final GeneratedColumn<int> interval = GeneratedColumn<int>(
    'interval',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _orderingMeta = const VerificationMeta(
    'ordering',
  );
  @override
  late final GeneratedColumn<String> ordering = GeneratedColumn<String>(
    'ordering',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('newThenRandom'),
  );
  static const VerificationMeta _separateLockRangeMeta = const VerificationMeta(
    'separateLockRange',
  );
  @override
  late final GeneratedColumn<bool> separateLockRange = GeneratedColumn<bool>(
    'separateLockRange',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("separateLockRange" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lockRangeSeededMeta = const VerificationMeta(
    'lockRangeSeeded',
  );
  @override
  late final GeneratedColumn<bool> lockRangeSeeded = GeneratedColumn<bool>(
    'lockRangeSeeded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("lockRangeSeeded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    enabled,
    current,
    position,
    createdAt,
    updatedAt,
    effects,
    interval,
    ordering,
    separateLockRange,
    lockRangeSeeded,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wallpaper_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<WallpaperGroupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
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
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('current')) {
      context.handle(
        _currentMeta,
        current.isAcceptableOrUnknown(data['current']!, _currentMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('effects')) {
      context.handle(
        _effectsMeta,
        effects.isAcceptableOrUnknown(data['effects']!, _effectsMeta),
      );
    }
    if (data.containsKey('interval')) {
      context.handle(
        _intervalMeta,
        interval.isAcceptableOrUnknown(data['interval']!, _intervalMeta),
      );
    }
    if (data.containsKey('ordering')) {
      context.handle(
        _orderingMeta,
        ordering.isAcceptableOrUnknown(data['ordering']!, _orderingMeta),
      );
    }
    if (data.containsKey('separateLockRange')) {
      context.handle(
        _separateLockRangeMeta,
        separateLockRange.isAcceptableOrUnknown(
          data['separateLockRange']!,
          _separateLockRangeMeta,
        ),
      );
    }
    if (data.containsKey('lockRangeSeeded')) {
      context.handle(
        _lockRangeSeededMeta,
        lockRangeSeeded.isAcceptableOrUnknown(
          data['lockRangeSeeded']!,
          _lockRangeSeededMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WallpaperGroupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WallpaperGroupRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      current: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}current'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
      effects: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effects'],
      )!,
      interval: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval'],
      )!,
      ordering: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ordering'],
      )!,
      separateLockRange: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}separateLockRange'],
      )!,
      lockRangeSeeded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}lockRangeSeeded'],
      )!,
    );
  }

  @override
  $WallpaperGroupRowsTable createAlias(String alias) {
    return $WallpaperGroupRowsTable(attachedDatabase, alias);
  }
}

class WallpaperGroupRow extends DataClass
    implements Insertable<WallpaperGroupRow> {
  final String id;

  /// `@arbKey` while the group keeps its built-in name, plain user text once
  /// renamed. Never localized in the database.
  final String name;

  /// Free-form user note shown under the name, e.g. the date the group was
  /// created. Never localized here: it is user text.
  final String description;
  final bool enabled;

  /// The group the actual wallpaper uses; at most one row is true.
  final bool current;
  final int position;
  final int createdAt;
  final int updatedAt;

  /// Home and lock effects as a [WallpaperEffectsConfig] JSON map.
  ///
  /// One column keeps the two surfaces and the link toggle atomic, exactly as the
  /// effects page edits them. The default `{}` reads back as the identity
  /// configuration, so an upgraded group keeps its sharp photos.
  final String effects;

  /// How often this group moves to its next photo, in seconds.
  ///
  /// `0` is Muzei's "off" and the default: a group stays on its photo until the
  /// user, the notification or a tap asks for another one. Storing seconds keeps
  /// the interval choices growable without a migration.
  final int interval;

  /// How the next photo is chosen within this group, persisted by enum name.
  ///
  /// The default matches Muzei and the previous global setting: photos added
  /// after the wallpaper moved are shown first, in order, then random.
  final String ordering;

  /// Whether the group's lock screen draws its own range instead of the home
  /// one.
  ///
  /// The lock surface is a decoy: it exists so that whoever sees the lock screen
  /// does not learn which group the home screen is playing. The home range is
  /// always on and keeps its historical id; turning this on materializes a
  /// second range owned by the group, and turning it off only hides that range
  /// instead of deleting it, so the user's narrowing survives a toggle.
  final bool separateLockRange;

  /// Whether the first enable of [separateLockRange] already seeded the lock
  /// surface from the home one.
  ///
  /// The seed runs once: after it, re-enabling the split reuses the marks the
  /// user left on the lock surface instead of copying the home ones again.
  final bool lockRangeSeeded;
  const WallpaperGroupRow({
    required this.id,
    required this.name,
    required this.description,
    required this.enabled,
    required this.current,
    required this.position,
    required this.createdAt,
    required this.updatedAt,
    required this.effects,
    required this.interval,
    required this.ordering,
    required this.separateLockRange,
    required this.lockRangeSeeded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['enabled'] = Variable<bool>(enabled);
    map['current'] = Variable<bool>(current);
    map['position'] = Variable<int>(position);
    map['createdAt'] = Variable<int>(createdAt);
    map['updatedAt'] = Variable<int>(updatedAt);
    map['effects'] = Variable<String>(effects);
    map['interval'] = Variable<int>(interval);
    map['ordering'] = Variable<String>(ordering);
    map['separateLockRange'] = Variable<bool>(separateLockRange);
    map['lockRangeSeeded'] = Variable<bool>(lockRangeSeeded);
    return map;
  }

  WallpaperGroupRowsCompanion toCompanion(bool nullToAbsent) {
    return WallpaperGroupRowsCompanion(
      id: Value(id),
      name: Value(name),
      description: Value(description),
      enabled: Value(enabled),
      current: Value(current),
      position: Value(position),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      effects: Value(effects),
      interval: Value(interval),
      ordering: Value(ordering),
      separateLockRange: Value(separateLockRange),
      lockRangeSeeded: Value(lockRangeSeeded),
    );
  }

  factory WallpaperGroupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WallpaperGroupRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      current: serializer.fromJson<bool>(json['current']),
      position: serializer.fromJson<int>(json['position']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      effects: serializer.fromJson<String>(json['effects']),
      interval: serializer.fromJson<int>(json['interval']),
      ordering: serializer.fromJson<String>(json['ordering']),
      separateLockRange: serializer.fromJson<bool>(json['separateLockRange']),
      lockRangeSeeded: serializer.fromJson<bool>(json['lockRangeSeeded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'enabled': serializer.toJson<bool>(enabled),
      'current': serializer.toJson<bool>(current),
      'position': serializer.toJson<int>(position),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'effects': serializer.toJson<String>(effects),
      'interval': serializer.toJson<int>(interval),
      'ordering': serializer.toJson<String>(ordering),
      'separateLockRange': serializer.toJson<bool>(separateLockRange),
      'lockRangeSeeded': serializer.toJson<bool>(lockRangeSeeded),
    };
  }

  WallpaperGroupRow copyWith({
    String? id,
    String? name,
    String? description,
    bool? enabled,
    bool? current,
    int? position,
    int? createdAt,
    int? updatedAt,
    String? effects,
    int? interval,
    String? ordering,
    bool? separateLockRange,
    bool? lockRangeSeeded,
  }) => WallpaperGroupRow(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    enabled: enabled ?? this.enabled,
    current: current ?? this.current,
    position: position ?? this.position,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    effects: effects ?? this.effects,
    interval: interval ?? this.interval,
    ordering: ordering ?? this.ordering,
    separateLockRange: separateLockRange ?? this.separateLockRange,
    lockRangeSeeded: lockRangeSeeded ?? this.lockRangeSeeded,
  );
  WallpaperGroupRow copyWithCompanion(WallpaperGroupRowsCompanion data) {
    return WallpaperGroupRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      current: data.current.present ? data.current.value : this.current,
      position: data.position.present ? data.position.value : this.position,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      effects: data.effects.present ? data.effects.value : this.effects,
      interval: data.interval.present ? data.interval.value : this.interval,
      ordering: data.ordering.present ? data.ordering.value : this.ordering,
      separateLockRange: data.separateLockRange.present
          ? data.separateLockRange.value
          : this.separateLockRange,
      lockRangeSeeded: data.lockRangeSeeded.present
          ? data.lockRangeSeeded.value
          : this.lockRangeSeeded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WallpaperGroupRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('enabled: $enabled, ')
          ..write('current: $current, ')
          ..write('position: $position, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('effects: $effects, ')
          ..write('interval: $interval, ')
          ..write('ordering: $ordering, ')
          ..write('separateLockRange: $separateLockRange, ')
          ..write('lockRangeSeeded: $lockRangeSeeded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    enabled,
    current,
    position,
    createdAt,
    updatedAt,
    effects,
    interval,
    ordering,
    separateLockRange,
    lockRangeSeeded,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WallpaperGroupRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.enabled == this.enabled &&
          other.current == this.current &&
          other.position == this.position &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.effects == this.effects &&
          other.interval == this.interval &&
          other.ordering == this.ordering &&
          other.separateLockRange == this.separateLockRange &&
          other.lockRangeSeeded == this.lockRangeSeeded);
}

class WallpaperGroupRowsCompanion extends UpdateCompanion<WallpaperGroupRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> description;
  final Value<bool> enabled;
  final Value<bool> current;
  final Value<int> position;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<String> effects;
  final Value<int> interval;
  final Value<String> ordering;
  final Value<bool> separateLockRange;
  final Value<bool> lockRangeSeeded;
  final Value<int> rowid;
  const WallpaperGroupRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.enabled = const Value.absent(),
    this.current = const Value.absent(),
    this.position = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.effects = const Value.absent(),
    this.interval = const Value.absent(),
    this.ordering = const Value.absent(),
    this.separateLockRange = const Value.absent(),
    this.lockRangeSeeded = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WallpaperGroupRowsCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.enabled = const Value.absent(),
    this.current = const Value.absent(),
    this.position = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.effects = const Value.absent(),
    this.interval = const Value.absent(),
    this.ordering = const Value.absent(),
    this.separateLockRange = const Value.absent(),
    this.lockRangeSeeded = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WallpaperGroupRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<bool>? enabled,
    Expression<bool>? current,
    Expression<int>? position,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<String>? effects,
    Expression<int>? interval,
    Expression<String>? ordering,
    Expression<bool>? separateLockRange,
    Expression<bool>? lockRangeSeeded,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (enabled != null) 'enabled': enabled,
      if (current != null) 'current': current,
      if (position != null) 'position': position,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (effects != null) 'effects': effects,
      if (interval != null) 'interval': interval,
      if (ordering != null) 'ordering': ordering,
      if (separateLockRange != null) 'separateLockRange': separateLockRange,
      if (lockRangeSeeded != null) 'lockRangeSeeded': lockRangeSeeded,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WallpaperGroupRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? description,
    Value<bool>? enabled,
    Value<bool>? current,
    Value<int>? position,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<String>? effects,
    Value<int>? interval,
    Value<String>? ordering,
    Value<bool>? separateLockRange,
    Value<bool>? lockRangeSeeded,
    Value<int>? rowid,
  }) {
    return WallpaperGroupRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      enabled: enabled ?? this.enabled,
      current: current ?? this.current,
      position: position ?? this.position,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      effects: effects ?? this.effects,
      interval: interval ?? this.interval,
      ordering: ordering ?? this.ordering,
      separateLockRange: separateLockRange ?? this.separateLockRange,
      lockRangeSeeded: lockRangeSeeded ?? this.lockRangeSeeded,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (current.present) {
      map['current'] = Variable<bool>(current.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (effects.present) {
      map['effects'] = Variable<String>(effects.value);
    }
    if (interval.present) {
      map['interval'] = Variable<int>(interval.value);
    }
    if (ordering.present) {
      map['ordering'] = Variable<String>(ordering.value);
    }
    if (separateLockRange.present) {
      map['separateLockRange'] = Variable<bool>(separateLockRange.value);
    }
    if (lockRangeSeeded.present) {
      map['lockRangeSeeded'] = Variable<bool>(lockRangeSeeded.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WallpaperGroupRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('enabled: $enabled, ')
          ..write('current: $current, ')
          ..write('position: $position, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('effects: $effects, ')
          ..write('interval: $interval, ')
          ..write('ordering: $ordering, ')
          ..write('separateLockRange: $separateLockRange, ')
          ..write('lockRangeSeeded: $lockRangeSeeded, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroupedWallpaperHistoryRowsTable extends GroupedWallpaperHistoryRows
    with
        TableInfo<
          $GroupedWallpaperHistoryRowsTable,
          GroupedWallpaperHistoryRow
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupedWallpaperHistoryRowsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entryId',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'groupId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupNameMeta = const VerificationMeta(
    'groupName',
  );
  @override
  late final GeneratedColumn<String> groupName = GeneratedColumn<String>(
    'groupName',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _groupNumberMeta = const VerificationMeta(
    'groupNumber',
  );
  @override
  late final GeneratedColumn<int> groupNumber = GeneratedColumn<int>(
    'groupNumber',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _surfaceMeta = const VerificationMeta(
    'surface',
  );
  @override
  late final GeneratedColumn<String> surface = GeneratedColumn<String>(
    'surface',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('home'),
  );
  static const VerificationMeta _usedAtMeta = const VerificationMeta('usedAt');
  @override
  late final GeneratedColumn<int> usedAt = GeneratedColumn<int>(
    'usedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entryId,
    groupId,
    groupName,
    groupNumber,
    surface,
    usedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grouped_wallpaper_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroupedWallpaperHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entryId')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entryId']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('groupId')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['groupId']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('groupName')) {
      context.handle(
        _groupNameMeta,
        groupName.isAcceptableOrUnknown(data['groupName']!, _groupNameMeta),
      );
    }
    if (data.containsKey('groupNumber')) {
      context.handle(
        _groupNumberMeta,
        groupNumber.isAcceptableOrUnknown(
          data['groupNumber']!,
          _groupNumberMeta,
        ),
      );
    }
    if (data.containsKey('surface')) {
      context.handle(
        _surfaceMeta,
        surface.isAcceptableOrUnknown(data['surface']!, _surfaceMeta),
      );
    }
    if (data.containsKey('usedAt')) {
      context.handle(
        _usedAtMeta,
        usedAt.isAcceptableOrUnknown(data['usedAt']!, _usedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_usedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GroupedWallpaperHistoryRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupedWallpaperHistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entryId'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}groupId'],
      )!,
      groupName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}groupName'],
      )!,
      groupNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}groupNumber'],
      )!,
      surface: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}surface'],
      )!,
      usedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}usedAt'],
      )!,
    );
  }

  @override
  $GroupedWallpaperHistoryRowsTable createAlias(String alias) {
    return $GroupedWallpaperHistoryRowsTable(attachedDatabase, alias);
  }
}

class GroupedWallpaperHistoryRow extends DataClass
    implements Insertable<GroupedWallpaperHistoryRow> {
  final int id;
  final int entryId;
  final String groupId;

  /// The group's stored name (`@arbKey` or user text), localized on display.
  final String groupName;

  /// The group number at the time, for a group that has no name of its own.
  final int groupNumber;

  /// `home` or `lock`, persisted by enum name.
  ///
  /// The two surfaces show different photos and keep separate walks, so their
  /// records must not de-duplicate against each other.
  final String surface;

  /// When the photo was put on screen, in milliseconds since the epoch.
  final int usedAt;
  const GroupedWallpaperHistoryRow({
    required this.id,
    required this.entryId,
    required this.groupId,
    required this.groupName,
    required this.groupNumber,
    required this.surface,
    required this.usedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entryId'] = Variable<int>(entryId);
    map['groupId'] = Variable<String>(groupId);
    map['groupName'] = Variable<String>(groupName);
    map['groupNumber'] = Variable<int>(groupNumber);
    map['surface'] = Variable<String>(surface);
    map['usedAt'] = Variable<int>(usedAt);
    return map;
  }

  GroupedWallpaperHistoryRowsCompanion toCompanion(bool nullToAbsent) {
    return GroupedWallpaperHistoryRowsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      groupId: Value(groupId),
      groupName: Value(groupName),
      groupNumber: Value(groupNumber),
      surface: Value(surface),
      usedAt: Value(usedAt),
    );
  }

  factory GroupedWallpaperHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupedWallpaperHistoryRow(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      groupId: serializer.fromJson<String>(json['groupId']),
      groupName: serializer.fromJson<String>(json['groupName']),
      groupNumber: serializer.fromJson<int>(json['groupNumber']),
      surface: serializer.fromJson<String>(json['surface']),
      usedAt: serializer.fromJson<int>(json['usedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'groupId': serializer.toJson<String>(groupId),
      'groupName': serializer.toJson<String>(groupName),
      'groupNumber': serializer.toJson<int>(groupNumber),
      'surface': serializer.toJson<String>(surface),
      'usedAt': serializer.toJson<int>(usedAt),
    };
  }

  GroupedWallpaperHistoryRow copyWith({
    int? id,
    int? entryId,
    String? groupId,
    String? groupName,
    int? groupNumber,
    String? surface,
    int? usedAt,
  }) => GroupedWallpaperHistoryRow(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    groupId: groupId ?? this.groupId,
    groupName: groupName ?? this.groupName,
    groupNumber: groupNumber ?? this.groupNumber,
    surface: surface ?? this.surface,
    usedAt: usedAt ?? this.usedAt,
  );
  GroupedWallpaperHistoryRow copyWithCompanion(
    GroupedWallpaperHistoryRowsCompanion data,
  ) {
    return GroupedWallpaperHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      groupName: data.groupName.present ? data.groupName.value : this.groupName,
      groupNumber: data.groupNumber.present
          ? data.groupNumber.value
          : this.groupNumber,
      surface: data.surface.present ? data.surface.value : this.surface,
      usedAt: data.usedAt.present ? data.usedAt.value : this.usedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupedWallpaperHistoryRow(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('groupId: $groupId, ')
          ..write('groupName: $groupName, ')
          ..write('groupNumber: $groupNumber, ')
          ..write('surface: $surface, ')
          ..write('usedAt: $usedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entryId,
    groupId,
    groupName,
    groupNumber,
    surface,
    usedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroupedWallpaperHistoryRow &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.groupId == this.groupId &&
          other.groupName == this.groupName &&
          other.groupNumber == this.groupNumber &&
          other.surface == this.surface &&
          other.usedAt == this.usedAt);
}

class GroupedWallpaperHistoryRowsCompanion
    extends UpdateCompanion<GroupedWallpaperHistoryRow> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<String> groupId;
  final Value<String> groupName;
  final Value<int> groupNumber;
  final Value<String> surface;
  final Value<int> usedAt;
  const GroupedWallpaperHistoryRowsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.groupId = const Value.absent(),
    this.groupName = const Value.absent(),
    this.groupNumber = const Value.absent(),
    this.surface = const Value.absent(),
    this.usedAt = const Value.absent(),
  });
  GroupedWallpaperHistoryRowsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required String groupId,
    this.groupName = const Value.absent(),
    this.groupNumber = const Value.absent(),
    this.surface = const Value.absent(),
    required int usedAt,
  }) : entryId = Value(entryId),
       groupId = Value(groupId),
       usedAt = Value(usedAt);
  static Insertable<GroupedWallpaperHistoryRow> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<String>? groupId,
    Expression<String>? groupName,
    Expression<int>? groupNumber,
    Expression<String>? surface,
    Expression<int>? usedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entryId': entryId,
      if (groupId != null) 'groupId': groupId,
      if (groupName != null) 'groupName': groupName,
      if (groupNumber != null) 'groupNumber': groupNumber,
      if (surface != null) 'surface': surface,
      if (usedAt != null) 'usedAt': usedAt,
    });
  }

  GroupedWallpaperHistoryRowsCompanion copyWith({
    Value<int>? id,
    Value<int>? entryId,
    Value<String>? groupId,
    Value<String>? groupName,
    Value<int>? groupNumber,
    Value<String>? surface,
    Value<int>? usedAt,
  }) {
    return GroupedWallpaperHistoryRowsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      groupNumber: groupNumber ?? this.groupNumber,
      surface: surface ?? this.surface,
      usedAt: usedAt ?? this.usedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entryId'] = Variable<int>(entryId.value);
    }
    if (groupId.present) {
      map['groupId'] = Variable<String>(groupId.value);
    }
    if (groupName.present) {
      map['groupName'] = Variable<String>(groupName.value);
    }
    if (groupNumber.present) {
      map['groupNumber'] = Variable<int>(groupNumber.value);
    }
    if (surface.present) {
      map['surface'] = Variable<String>(surface.value);
    }
    if (usedAt.present) {
      map['usedAt'] = Variable<int>(usedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroupedWallpaperHistoryRowsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('groupId: $groupId, ')
          ..write('groupName: $groupName, ')
          ..write('groupNumber: $groupNumber, ')
          ..write('surface: $surface, ')
          ..write('usedAt: $usedAt')
          ..write(')'))
        .toString();
  }
}

class $RefraEditSessionRowsTable extends RefraEditSessionRows
    with TableInfo<$RefraEditSessionRowsTable, RefraEditSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RefraEditSessionRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceEntryIdMeta = const VerificationMeta(
    'sourceEntryId',
  );
  @override
  late final GeneratedColumn<int> sourceEntryId = GeneratedColumn<int>(
    'sourceEntryId',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceUriMeta = const VerificationMeta(
    'sourceUri',
  );
  @override
  late final GeneratedColumn<String> sourceUri = GeneratedColumn<String>(
    'sourceUri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourcePathMeta = const VerificationMeta(
    'sourcePath',
  );
  @override
  late final GeneratedColumn<String> sourcePath = GeneratedColumn<String>(
    'sourcePath',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sourceDirectoryMeta = const VerificationMeta(
    'sourceDirectory',
  );
  @override
  late final GeneratedColumn<String> sourceDirectory = GeneratedColumn<String>(
    'sourceDirectory',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sourceNameMeta = const VerificationMeta(
    'sourceName',
  );
  @override
  late final GeneratedColumn<String> sourceName = GeneratedColumn<String>(
    'sourceName',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMimeTypeMeta = const VerificationMeta(
    'sourceMimeType',
  );
  @override
  late final GeneratedColumn<String> sourceMimeType = GeneratedColumn<String>(
    'sourceMimeType',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stagingDirectoryMeta = const VerificationMeta(
    'stagingDirectory',
  );
  @override
  late final GeneratedColumn<String> stagingDirectory = GeneratedColumn<String>(
    'stagingDirectory',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stagedUriMeta = const VerificationMeta(
    'stagedUri',
  );
  @override
  late final GeneratedColumn<String> stagedUri = GeneratedColumn<String>(
    'stagedUri',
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
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceEntryId,
    sourceUri,
    sourcePath,
    sourceDirectory,
    sourceName,
    sourceMimeType,
    stagingDirectory,
    stagedUri,
    createdAt,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'refra_edit_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<RefraEditSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sourceEntryId')) {
      context.handle(
        _sourceEntryIdMeta,
        sourceEntryId.isAcceptableOrUnknown(
          data['sourceEntryId']!,
          _sourceEntryIdMeta,
        ),
      );
    }
    if (data.containsKey('sourceUri')) {
      context.handle(
        _sourceUriMeta,
        sourceUri.isAcceptableOrUnknown(data['sourceUri']!, _sourceUriMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceUriMeta);
    }
    if (data.containsKey('sourcePath')) {
      context.handle(
        _sourcePathMeta,
        sourcePath.isAcceptableOrUnknown(data['sourcePath']!, _sourcePathMeta),
      );
    }
    if (data.containsKey('sourceDirectory')) {
      context.handle(
        _sourceDirectoryMeta,
        sourceDirectory.isAcceptableOrUnknown(
          data['sourceDirectory']!,
          _sourceDirectoryMeta,
        ),
      );
    }
    if (data.containsKey('sourceName')) {
      context.handle(
        _sourceNameMeta,
        sourceName.isAcceptableOrUnknown(data['sourceName']!, _sourceNameMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceNameMeta);
    }
    if (data.containsKey('sourceMimeType')) {
      context.handle(
        _sourceMimeTypeMeta,
        sourceMimeType.isAcceptableOrUnknown(
          data['sourceMimeType']!,
          _sourceMimeTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceMimeTypeMeta);
    }
    if (data.containsKey('stagingDirectory')) {
      context.handle(
        _stagingDirectoryMeta,
        stagingDirectory.isAcceptableOrUnknown(
          data['stagingDirectory']!,
          _stagingDirectoryMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_stagingDirectoryMeta);
    }
    if (data.containsKey('stagedUri')) {
      context.handle(
        _stagedUriMeta,
        stagedUri.isAcceptableOrUnknown(data['stagedUri']!, _stagedUriMeta),
      );
    } else if (isInserting) {
      context.missing(_stagedUriMeta);
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RefraEditSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RefraEditSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sourceEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sourceEntryId'],
      ),
      sourceUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourceUri'],
      )!,
      sourcePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourcePath'],
      )!,
      sourceDirectory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourceDirectory'],
      )!,
      sourceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourceName'],
      )!,
      sourceMimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourceMimeType'],
      )!,
      stagingDirectory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stagingDirectory'],
      )!,
      stagedUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stagedUri'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $RefraEditSessionRowsTable createAlias(String alias) {
    return $RefraEditSessionRowsTable(attachedDatabase, alias);
  }
}

class RefraEditSessionRow extends DataClass
    implements Insertable<RefraEditSessionRow> {
  /// Session id, also the staging sub-directory name.
  final String id;

  /// Aves entry id of the source at the time the session started (informational, ids churn).
  final int? sourceEntryId;
  final String sourceUri;

  /// Absolute path of the source file, empty when the entry has no storage path.
  final String sourcePath;

  /// Absolute directory the edited copy is offered to be moved back to.
  final String sourceDirectory;
  final String sourceName;
  final String sourceMimeType;

  /// Absolute staging directory (`Pictures/aves_refra_edit/<id>`).
  final String stagingDirectory;

  /// Uri of the initial staged copy.
  final String stagedUri;
  final int createdAt;

  /// `active` while the copies still live in the staging directory, `moved` once every kept
  /// output has been moved back, `discarded` when the user deleted the copies.
  final String status;
  const RefraEditSessionRow({
    required this.id,
    this.sourceEntryId,
    required this.sourceUri,
    required this.sourcePath,
    required this.sourceDirectory,
    required this.sourceName,
    required this.sourceMimeType,
    required this.stagingDirectory,
    required this.stagedUri,
    required this.createdAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || sourceEntryId != null) {
      map['sourceEntryId'] = Variable<int>(sourceEntryId);
    }
    map['sourceUri'] = Variable<String>(sourceUri);
    map['sourcePath'] = Variable<String>(sourcePath);
    map['sourceDirectory'] = Variable<String>(sourceDirectory);
    map['sourceName'] = Variable<String>(sourceName);
    map['sourceMimeType'] = Variable<String>(sourceMimeType);
    map['stagingDirectory'] = Variable<String>(stagingDirectory);
    map['stagedUri'] = Variable<String>(stagedUri);
    map['createdAt'] = Variable<int>(createdAt);
    map['status'] = Variable<String>(status);
    return map;
  }

  RefraEditSessionRowsCompanion toCompanion(bool nullToAbsent) {
    return RefraEditSessionRowsCompanion(
      id: Value(id),
      sourceEntryId: sourceEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceEntryId),
      sourceUri: Value(sourceUri),
      sourcePath: Value(sourcePath),
      sourceDirectory: Value(sourceDirectory),
      sourceName: Value(sourceName),
      sourceMimeType: Value(sourceMimeType),
      stagingDirectory: Value(stagingDirectory),
      stagedUri: Value(stagedUri),
      createdAt: Value(createdAt),
      status: Value(status),
    );
  }

  factory RefraEditSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RefraEditSessionRow(
      id: serializer.fromJson<String>(json['id']),
      sourceEntryId: serializer.fromJson<int?>(json['sourceEntryId']),
      sourceUri: serializer.fromJson<String>(json['sourceUri']),
      sourcePath: serializer.fromJson<String>(json['sourcePath']),
      sourceDirectory: serializer.fromJson<String>(json['sourceDirectory']),
      sourceName: serializer.fromJson<String>(json['sourceName']),
      sourceMimeType: serializer.fromJson<String>(json['sourceMimeType']),
      stagingDirectory: serializer.fromJson<String>(json['stagingDirectory']),
      stagedUri: serializer.fromJson<String>(json['stagedUri']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceEntryId': serializer.toJson<int?>(sourceEntryId),
      'sourceUri': serializer.toJson<String>(sourceUri),
      'sourcePath': serializer.toJson<String>(sourcePath),
      'sourceDirectory': serializer.toJson<String>(sourceDirectory),
      'sourceName': serializer.toJson<String>(sourceName),
      'sourceMimeType': serializer.toJson<String>(sourceMimeType),
      'stagingDirectory': serializer.toJson<String>(stagingDirectory),
      'stagedUri': serializer.toJson<String>(stagedUri),
      'createdAt': serializer.toJson<int>(createdAt),
      'status': serializer.toJson<String>(status),
    };
  }

  RefraEditSessionRow copyWith({
    String? id,
    Value<int?> sourceEntryId = const Value.absent(),
    String? sourceUri,
    String? sourcePath,
    String? sourceDirectory,
    String? sourceName,
    String? sourceMimeType,
    String? stagingDirectory,
    String? stagedUri,
    int? createdAt,
    String? status,
  }) => RefraEditSessionRow(
    id: id ?? this.id,
    sourceEntryId: sourceEntryId.present
        ? sourceEntryId.value
        : this.sourceEntryId,
    sourceUri: sourceUri ?? this.sourceUri,
    sourcePath: sourcePath ?? this.sourcePath,
    sourceDirectory: sourceDirectory ?? this.sourceDirectory,
    sourceName: sourceName ?? this.sourceName,
    sourceMimeType: sourceMimeType ?? this.sourceMimeType,
    stagingDirectory: stagingDirectory ?? this.stagingDirectory,
    stagedUri: stagedUri ?? this.stagedUri,
    createdAt: createdAt ?? this.createdAt,
    status: status ?? this.status,
  );
  RefraEditSessionRow copyWithCompanion(RefraEditSessionRowsCompanion data) {
    return RefraEditSessionRow(
      id: data.id.present ? data.id.value : this.id,
      sourceEntryId: data.sourceEntryId.present
          ? data.sourceEntryId.value
          : this.sourceEntryId,
      sourceUri: data.sourceUri.present ? data.sourceUri.value : this.sourceUri,
      sourcePath: data.sourcePath.present
          ? data.sourcePath.value
          : this.sourcePath,
      sourceDirectory: data.sourceDirectory.present
          ? data.sourceDirectory.value
          : this.sourceDirectory,
      sourceName: data.sourceName.present
          ? data.sourceName.value
          : this.sourceName,
      sourceMimeType: data.sourceMimeType.present
          ? data.sourceMimeType.value
          : this.sourceMimeType,
      stagingDirectory: data.stagingDirectory.present
          ? data.stagingDirectory.value
          : this.stagingDirectory,
      stagedUri: data.stagedUri.present ? data.stagedUri.value : this.stagedUri,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RefraEditSessionRow(')
          ..write('id: $id, ')
          ..write('sourceEntryId: $sourceEntryId, ')
          ..write('sourceUri: $sourceUri, ')
          ..write('sourcePath: $sourcePath, ')
          ..write('sourceDirectory: $sourceDirectory, ')
          ..write('sourceName: $sourceName, ')
          ..write('sourceMimeType: $sourceMimeType, ')
          ..write('stagingDirectory: $stagingDirectory, ')
          ..write('stagedUri: $stagedUri, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceEntryId,
    sourceUri,
    sourcePath,
    sourceDirectory,
    sourceName,
    sourceMimeType,
    stagingDirectory,
    stagedUri,
    createdAt,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RefraEditSessionRow &&
          other.id == this.id &&
          other.sourceEntryId == this.sourceEntryId &&
          other.sourceUri == this.sourceUri &&
          other.sourcePath == this.sourcePath &&
          other.sourceDirectory == this.sourceDirectory &&
          other.sourceName == this.sourceName &&
          other.sourceMimeType == this.sourceMimeType &&
          other.stagingDirectory == this.stagingDirectory &&
          other.stagedUri == this.stagedUri &&
          other.createdAt == this.createdAt &&
          other.status == this.status);
}

class RefraEditSessionRowsCompanion
    extends UpdateCompanion<RefraEditSessionRow> {
  final Value<String> id;
  final Value<int?> sourceEntryId;
  final Value<String> sourceUri;
  final Value<String> sourcePath;
  final Value<String> sourceDirectory;
  final Value<String> sourceName;
  final Value<String> sourceMimeType;
  final Value<String> stagingDirectory;
  final Value<String> stagedUri;
  final Value<int> createdAt;
  final Value<String> status;
  final Value<int> rowid;
  const RefraEditSessionRowsCompanion({
    this.id = const Value.absent(),
    this.sourceEntryId = const Value.absent(),
    this.sourceUri = const Value.absent(),
    this.sourcePath = const Value.absent(),
    this.sourceDirectory = const Value.absent(),
    this.sourceName = const Value.absent(),
    this.sourceMimeType = const Value.absent(),
    this.stagingDirectory = const Value.absent(),
    this.stagedUri = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RefraEditSessionRowsCompanion.insert({
    required String id,
    this.sourceEntryId = const Value.absent(),
    required String sourceUri,
    this.sourcePath = const Value.absent(),
    this.sourceDirectory = const Value.absent(),
    required String sourceName,
    required String sourceMimeType,
    required String stagingDirectory,
    required String stagedUri,
    required int createdAt,
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sourceUri = Value(sourceUri),
       sourceName = Value(sourceName),
       sourceMimeType = Value(sourceMimeType),
       stagingDirectory = Value(stagingDirectory),
       stagedUri = Value(stagedUri),
       createdAt = Value(createdAt);
  static Insertable<RefraEditSessionRow> custom({
    Expression<String>? id,
    Expression<int>? sourceEntryId,
    Expression<String>? sourceUri,
    Expression<String>? sourcePath,
    Expression<String>? sourceDirectory,
    Expression<String>? sourceName,
    Expression<String>? sourceMimeType,
    Expression<String>? stagingDirectory,
    Expression<String>? stagedUri,
    Expression<int>? createdAt,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceEntryId != null) 'sourceEntryId': sourceEntryId,
      if (sourceUri != null) 'sourceUri': sourceUri,
      if (sourcePath != null) 'sourcePath': sourcePath,
      if (sourceDirectory != null) 'sourceDirectory': sourceDirectory,
      if (sourceName != null) 'sourceName': sourceName,
      if (sourceMimeType != null) 'sourceMimeType': sourceMimeType,
      if (stagingDirectory != null) 'stagingDirectory': stagingDirectory,
      if (stagedUri != null) 'stagedUri': stagedUri,
      if (createdAt != null) 'createdAt': createdAt,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RefraEditSessionRowsCompanion copyWith({
    Value<String>? id,
    Value<int?>? sourceEntryId,
    Value<String>? sourceUri,
    Value<String>? sourcePath,
    Value<String>? sourceDirectory,
    Value<String>? sourceName,
    Value<String>? sourceMimeType,
    Value<String>? stagingDirectory,
    Value<String>? stagedUri,
    Value<int>? createdAt,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return RefraEditSessionRowsCompanion(
      id: id ?? this.id,
      sourceEntryId: sourceEntryId ?? this.sourceEntryId,
      sourceUri: sourceUri ?? this.sourceUri,
      sourcePath: sourcePath ?? this.sourcePath,
      sourceDirectory: sourceDirectory ?? this.sourceDirectory,
      sourceName: sourceName ?? this.sourceName,
      sourceMimeType: sourceMimeType ?? this.sourceMimeType,
      stagingDirectory: stagingDirectory ?? this.stagingDirectory,
      stagedUri: stagedUri ?? this.stagedUri,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceEntryId.present) {
      map['sourceEntryId'] = Variable<int>(sourceEntryId.value);
    }
    if (sourceUri.present) {
      map['sourceUri'] = Variable<String>(sourceUri.value);
    }
    if (sourcePath.present) {
      map['sourcePath'] = Variable<String>(sourcePath.value);
    }
    if (sourceDirectory.present) {
      map['sourceDirectory'] = Variable<String>(sourceDirectory.value);
    }
    if (sourceName.present) {
      map['sourceName'] = Variable<String>(sourceName.value);
    }
    if (sourceMimeType.present) {
      map['sourceMimeType'] = Variable<String>(sourceMimeType.value);
    }
    if (stagingDirectory.present) {
      map['stagingDirectory'] = Variable<String>(stagingDirectory.value);
    }
    if (stagedUri.present) {
      map['stagedUri'] = Variable<String>(stagedUri.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RefraEditSessionRowsCompanion(')
          ..write('id: $id, ')
          ..write('sourceEntryId: $sourceEntryId, ')
          ..write('sourceUri: $sourceUri, ')
          ..write('sourcePath: $sourcePath, ')
          ..write('sourceDirectory: $sourceDirectory, ')
          ..write('sourceName: $sourceName, ')
          ..write('sourceMimeType: $sourceMimeType, ')
          ..write('stagingDirectory: $stagingDirectory, ')
          ..write('stagedUri: $stagedUri, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RefraEditOutputRowsTable extends RefraEditOutputRows
    with TableInfo<$RefraEditOutputRowsTable, RefraEditOutputRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RefraEditOutputRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'sessionId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'fileName',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'sizeBytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    uri,
    path,
    fileName,
    kind,
    sizeBytes,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'refra_edit_outputs';
  @override
  VerificationContext validateIntegrity(
    Insertable<RefraEditOutputRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sessionId')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['sessionId']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('uri')) {
      context.handle(
        _uriMeta,
        uri.isAcceptableOrUnknown(data['uri']!, _uriMeta),
      );
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('fileName')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['fileName']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('sizeBytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['sizeBytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RefraEditOutputRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RefraEditOutputRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sessionId'],
      )!,
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fileName'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sizeBytes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
    );
  }

  @override
  $RefraEditOutputRowsTable createAlias(String alias) {
    return $RefraEditOutputRowsTable(attachedDatabase, alias);
  }
}

class RefraEditOutputRow extends DataClass
    implements Insertable<RefraEditOutputRow> {
  final String id;
  final String sessionId;
  final String uri;
  final String path;
  final String fileName;

  /// `staged`, `built_in`, `external` or `unknown` for files found by rescanning the folder.
  final String kind;
  final int sizeBytes;
  final int createdAt;
  const RefraEditOutputRow({
    required this.id,
    required this.sessionId,
    required this.uri,
    required this.path,
    required this.fileName,
    required this.kind,
    required this.sizeBytes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['sessionId'] = Variable<String>(sessionId);
    map['uri'] = Variable<String>(uri);
    map['path'] = Variable<String>(path);
    map['fileName'] = Variable<String>(fileName);
    map['kind'] = Variable<String>(kind);
    map['sizeBytes'] = Variable<int>(sizeBytes);
    map['createdAt'] = Variable<int>(createdAt);
    return map;
  }

  RefraEditOutputRowsCompanion toCompanion(bool nullToAbsent) {
    return RefraEditOutputRowsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      uri: Value(uri),
      path: Value(path),
      fileName: Value(fileName),
      kind: Value(kind),
      sizeBytes: Value(sizeBytes),
      createdAt: Value(createdAt),
    );
  }

  factory RefraEditOutputRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RefraEditOutputRow(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      uri: serializer.fromJson<String>(json['uri']),
      path: serializer.fromJson<String>(json['path']),
      fileName: serializer.fromJson<String>(json['fileName']),
      kind: serializer.fromJson<String>(json['kind']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'uri': serializer.toJson<String>(uri),
      'path': serializer.toJson<String>(path),
      'fileName': serializer.toJson<String>(fileName),
      'kind': serializer.toJson<String>(kind),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  RefraEditOutputRow copyWith({
    String? id,
    String? sessionId,
    String? uri,
    String? path,
    String? fileName,
    String? kind,
    int? sizeBytes,
    int? createdAt,
  }) => RefraEditOutputRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    uri: uri ?? this.uri,
    path: path ?? this.path,
    fileName: fileName ?? this.fileName,
    kind: kind ?? this.kind,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    createdAt: createdAt ?? this.createdAt,
  );
  RefraEditOutputRow copyWithCompanion(RefraEditOutputRowsCompanion data) {
    return RefraEditOutputRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      uri: data.uri.present ? data.uri.value : this.uri,
      path: data.path.present ? data.path.value : this.path,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      kind: data.kind.present ? data.kind.value : this.kind,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RefraEditOutputRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('uri: $uri, ')
          ..write('path: $path, ')
          ..write('fileName: $fileName, ')
          ..write('kind: $kind, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    uri,
    path,
    fileName,
    kind,
    sizeBytes,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RefraEditOutputRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.uri == this.uri &&
          other.path == this.path &&
          other.fileName == this.fileName &&
          other.kind == this.kind &&
          other.sizeBytes == this.sizeBytes &&
          other.createdAt == this.createdAt);
}

class RefraEditOutputRowsCompanion extends UpdateCompanion<RefraEditOutputRow> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> uri;
  final Value<String> path;
  final Value<String> fileName;
  final Value<String> kind;
  final Value<int> sizeBytes;
  final Value<int> createdAt;
  final Value<int> rowid;
  const RefraEditOutputRowsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.uri = const Value.absent(),
    this.path = const Value.absent(),
    this.fileName = const Value.absent(),
    this.kind = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RefraEditOutputRowsCompanion.insert({
    required String id,
    required String sessionId,
    required String uri,
    this.path = const Value.absent(),
    required String fileName,
    required String kind,
    this.sizeBytes = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       uri = Value(uri),
       fileName = Value(fileName),
       kind = Value(kind),
       createdAt = Value(createdAt);
  static Insertable<RefraEditOutputRow> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? uri,
    Expression<String>? path,
    Expression<String>? fileName,
    Expression<String>? kind,
    Expression<int>? sizeBytes,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'sessionId': sessionId,
      if (uri != null) 'uri': uri,
      if (path != null) 'path': path,
      if (fileName != null) 'fileName': fileName,
      if (kind != null) 'kind': kind,
      if (sizeBytes != null) 'sizeBytes': sizeBytes,
      if (createdAt != null) 'createdAt': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RefraEditOutputRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? uri,
    Value<String>? path,
    Value<String>? fileName,
    Value<String>? kind,
    Value<int>? sizeBytes,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return RefraEditOutputRowsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      uri: uri ?? this.uri,
      path: path ?? this.path,
      fileName: fileName ?? this.fileName,
      kind: kind ?? this.kind,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['sessionId'] = Variable<String>(sessionId.value);
    }
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (fileName.present) {
      map['fileName'] = Variable<String>(fileName.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (sizeBytes.present) {
      map['sizeBytes'] = Variable<int>(sizeBytes.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RefraEditOutputRowsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('uri: $uri, ')
          ..write('path: $path, ')
          ..write('fileName: $fileName, ')
          ..write('kind: $kind, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BatchResultRowsTable extends BatchResultRows
    with TableInfo<$BatchResultRowsTable, BatchResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BatchResultRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<String> jobId = GeneratedColumn<String>(
    'jobId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceEntryIdMeta = const VerificationMeta(
    'sourceEntryId',
  );
  @override
  late final GeneratedColumn<int> sourceEntryId = GeneratedColumn<int>(
    'sourceEntryId',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceUriMeta = const VerificationMeta(
    'sourceUri',
  );
  @override
  late final GeneratedColumn<String> sourceUri = GeneratedColumn<String>(
    'sourceUri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourcePathMeta = const VerificationMeta(
    'sourcePath',
  );
  @override
  late final GeneratedColumn<String> sourcePath = GeneratedColumn<String>(
    'sourcePath',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sourceDirectoryMeta = const VerificationMeta(
    'sourceDirectory',
  );
  @override
  late final GeneratedColumn<String> sourceDirectory = GeneratedColumn<String>(
    'sourceDirectory',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sourceNameMeta = const VerificationMeta(
    'sourceName',
  );
  @override
  late final GeneratedColumn<String> sourceName = GeneratedColumn<String>(
    'sourceName',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultUriMeta = const VerificationMeta(
    'resultUri',
  );
  @override
  late final GeneratedColumn<String> resultUri = GeneratedColumn<String>(
    'resultUri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultPathMeta = const VerificationMeta(
    'resultPath',
  );
  @override
  late final GeneratedColumn<String> resultPath = GeneratedColumn<String>(
    'resultPath',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _resultFileNameMeta = const VerificationMeta(
    'resultFileName',
  );
  @override
  late final GeneratedColumn<String> resultFileName = GeneratedColumn<String>(
    'resultFileName',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultMimeTypeMeta = const VerificationMeta(
    'resultMimeType',
  );
  @override
  late final GeneratedColumn<String> resultMimeType = GeneratedColumn<String>(
    'resultMimeType',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _resultSizeBytesMeta = const VerificationMeta(
    'resultSizeBytes',
  );
  @override
  late final GeneratedColumn<int> resultSizeBytes = GeneratedColumn<int>(
    'resultSizeBytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _resultModifiedAtMeta = const VerificationMeta(
    'resultModifiedAt',
  );
  @override
  late final GeneratedColumn<int> resultModifiedAt = GeneratedColumn<int>(
    'resultModifiedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _outputKindMeta = const VerificationMeta(
    'outputKind',
  );
  @override
  late final GeneratedColumn<String> outputKind = GeneratedColumn<String>(
    'outputKind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('sink'),
  );
  static const VerificationMeta _validMeta = const VerificationMeta('valid');
  @override
  late final GeneratedColumn<bool> valid = GeneratedColumn<bool>(
    'valid',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("valid" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _actionsJsonMeta = const VerificationMeta(
    'actionsJson',
  );
  @override
  late final GeneratedColumn<String> actionsJson = GeneratedColumn<String>(
    'actionsJson',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _sinkIdMeta = const VerificationMeta('sinkId');
  @override
  late final GeneratedColumn<String> sinkId = GeneratedColumn<String>(
    'sinkId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    jobId,
    sourceEntryId,
    sourceUri,
    sourcePath,
    sourceDirectory,
    sourceName,
    resultUri,
    resultPath,
    resultFileName,
    resultMimeType,
    resultSizeBytes,
    resultModifiedAt,
    outputKind,
    valid,
    actionsJson,
    createdAt,
    status,
    sinkId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'batch_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<BatchResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('jobId')) {
      context.handle(
        _jobIdMeta,
        jobId.isAcceptableOrUnknown(data['jobId']!, _jobIdMeta),
      );
    } else if (isInserting) {
      context.missing(_jobIdMeta);
    }
    if (data.containsKey('sourceEntryId')) {
      context.handle(
        _sourceEntryIdMeta,
        sourceEntryId.isAcceptableOrUnknown(
          data['sourceEntryId']!,
          _sourceEntryIdMeta,
        ),
      );
    }
    if (data.containsKey('sourceUri')) {
      context.handle(
        _sourceUriMeta,
        sourceUri.isAcceptableOrUnknown(data['sourceUri']!, _sourceUriMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceUriMeta);
    }
    if (data.containsKey('sourcePath')) {
      context.handle(
        _sourcePathMeta,
        sourcePath.isAcceptableOrUnknown(data['sourcePath']!, _sourcePathMeta),
      );
    }
    if (data.containsKey('sourceDirectory')) {
      context.handle(
        _sourceDirectoryMeta,
        sourceDirectory.isAcceptableOrUnknown(
          data['sourceDirectory']!,
          _sourceDirectoryMeta,
        ),
      );
    }
    if (data.containsKey('sourceName')) {
      context.handle(
        _sourceNameMeta,
        sourceName.isAcceptableOrUnknown(data['sourceName']!, _sourceNameMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceNameMeta);
    }
    if (data.containsKey('resultUri')) {
      context.handle(
        _resultUriMeta,
        resultUri.isAcceptableOrUnknown(data['resultUri']!, _resultUriMeta),
      );
    } else if (isInserting) {
      context.missing(_resultUriMeta);
    }
    if (data.containsKey('resultPath')) {
      context.handle(
        _resultPathMeta,
        resultPath.isAcceptableOrUnknown(data['resultPath']!, _resultPathMeta),
      );
    }
    if (data.containsKey('resultFileName')) {
      context.handle(
        _resultFileNameMeta,
        resultFileName.isAcceptableOrUnknown(
          data['resultFileName']!,
          _resultFileNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_resultFileNameMeta);
    }
    if (data.containsKey('resultMimeType')) {
      context.handle(
        _resultMimeTypeMeta,
        resultMimeType.isAcceptableOrUnknown(
          data['resultMimeType']!,
          _resultMimeTypeMeta,
        ),
      );
    }
    if (data.containsKey('resultSizeBytes')) {
      context.handle(
        _resultSizeBytesMeta,
        resultSizeBytes.isAcceptableOrUnknown(
          data['resultSizeBytes']!,
          _resultSizeBytesMeta,
        ),
      );
    }
    if (data.containsKey('resultModifiedAt')) {
      context.handle(
        _resultModifiedAtMeta,
        resultModifiedAt.isAcceptableOrUnknown(
          data['resultModifiedAt']!,
          _resultModifiedAtMeta,
        ),
      );
    }
    if (data.containsKey('outputKind')) {
      context.handle(
        _outputKindMeta,
        outputKind.isAcceptableOrUnknown(data['outputKind']!, _outputKindMeta),
      );
    }
    if (data.containsKey('valid')) {
      context.handle(
        _validMeta,
        valid.isAcceptableOrUnknown(data['valid']!, _validMeta),
      );
    }
    if (data.containsKey('actionsJson')) {
      context.handle(
        _actionsJsonMeta,
        actionsJson.isAcceptableOrUnknown(
          data['actionsJson']!,
          _actionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('sinkId')) {
      context.handle(
        _sinkIdMeta,
        sinkId.isAcceptableOrUnknown(data['sinkId']!, _sinkIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BatchResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BatchResultRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      jobId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jobId'],
      )!,
      sourceEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sourceEntryId'],
      ),
      sourceUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourceUri'],
      )!,
      sourcePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourcePath'],
      )!,
      sourceDirectory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourceDirectory'],
      )!,
      sourceName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sourceName'],
      )!,
      resultUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resultUri'],
      )!,
      resultPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resultPath'],
      )!,
      resultFileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resultFileName'],
      )!,
      resultMimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resultMimeType'],
      )!,
      resultSizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resultSizeBytes'],
      )!,
      resultModifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resultModifiedAt'],
      )!,
      outputKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outputKind'],
      )!,
      valid: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}valid'],
      )!,
      actionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actionsJson'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      sinkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sinkId'],
      )!,
    );
  }

  @override
  $BatchResultRowsTable createAlias(String alias) {
    return $BatchResultRowsTable(attachedDatabase, alias);
  }
}

class BatchResultRow extends DataClass implements Insertable<BatchResultRow> {
  /// `${jobId}-${index}`, stable for one item of one job.
  final String id;
  final String jobId;

  /// Aves entry id of the source at run time (informational, ids churn).
  final int? sourceEntryId;
  final String sourceUri;

  /// Absolute path of the source file, empty when the entry has no storage path.
  final String sourcePath;

  /// Absolute directory the result is offered to be moved back to.
  final String sourceDirectory;
  final String sourceName;
  final String resultUri;
  final String resultPath;
  final String resultFileName;
  final String resultMimeType;
  final int resultSizeBytes;

  /// The result's modification time when it was recorded.
  ///
  /// Together with [resultSizeBytes] it is the identity of the file: a
  /// same-named replacement no longer matches, so cleanup never deletes it.
  /// `0` means a row from before the column existed; only the size is checked.
  final int resultModifiedAt;

  /// `sink`, `albumCopy` or `albumMove`.
  ///
  /// An album result is a placement record, not a cleanup candidate: it lives
  /// in the user's own album and has no retention policy.
  final String outputKind;

  /// Whether the recorded file is still the one the row describes.
  ///
  /// A moved-away file, a same-named replacement or a file cleanup deleted
  /// turns this false. The row stays as history and no longer counts toward
  /// the sink's age or capacity.
  final bool valid;

  /// The action chain that produced the result, as profile JSON.
  final String actionsJson;
  final int createdAt;

  /// `pending`, `applied` or `discarded`.
  final String status;

  /// The output container the run wrote into. Empty only on rows recorded
  /// before sinks existed, which fall back to their path.
  final String sinkId;
  const BatchResultRow({
    required this.id,
    required this.jobId,
    this.sourceEntryId,
    required this.sourceUri,
    required this.sourcePath,
    required this.sourceDirectory,
    required this.sourceName,
    required this.resultUri,
    required this.resultPath,
    required this.resultFileName,
    required this.resultMimeType,
    required this.resultSizeBytes,
    required this.resultModifiedAt,
    required this.outputKind,
    required this.valid,
    required this.actionsJson,
    required this.createdAt,
    required this.status,
    required this.sinkId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['jobId'] = Variable<String>(jobId);
    if (!nullToAbsent || sourceEntryId != null) {
      map['sourceEntryId'] = Variable<int>(sourceEntryId);
    }
    map['sourceUri'] = Variable<String>(sourceUri);
    map['sourcePath'] = Variable<String>(sourcePath);
    map['sourceDirectory'] = Variable<String>(sourceDirectory);
    map['sourceName'] = Variable<String>(sourceName);
    map['resultUri'] = Variable<String>(resultUri);
    map['resultPath'] = Variable<String>(resultPath);
    map['resultFileName'] = Variable<String>(resultFileName);
    map['resultMimeType'] = Variable<String>(resultMimeType);
    map['resultSizeBytes'] = Variable<int>(resultSizeBytes);
    map['resultModifiedAt'] = Variable<int>(resultModifiedAt);
    map['outputKind'] = Variable<String>(outputKind);
    map['valid'] = Variable<bool>(valid);
    map['actionsJson'] = Variable<String>(actionsJson);
    map['createdAt'] = Variable<int>(createdAt);
    map['status'] = Variable<String>(status);
    map['sinkId'] = Variable<String>(sinkId);
    return map;
  }

  BatchResultRowsCompanion toCompanion(bool nullToAbsent) {
    return BatchResultRowsCompanion(
      id: Value(id),
      jobId: Value(jobId),
      sourceEntryId: sourceEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceEntryId),
      sourceUri: Value(sourceUri),
      sourcePath: Value(sourcePath),
      sourceDirectory: Value(sourceDirectory),
      sourceName: Value(sourceName),
      resultUri: Value(resultUri),
      resultPath: Value(resultPath),
      resultFileName: Value(resultFileName),
      resultMimeType: Value(resultMimeType),
      resultSizeBytes: Value(resultSizeBytes),
      resultModifiedAt: Value(resultModifiedAt),
      outputKind: Value(outputKind),
      valid: Value(valid),
      actionsJson: Value(actionsJson),
      createdAt: Value(createdAt),
      status: Value(status),
      sinkId: Value(sinkId),
    );
  }

  factory BatchResultRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BatchResultRow(
      id: serializer.fromJson<String>(json['id']),
      jobId: serializer.fromJson<String>(json['jobId']),
      sourceEntryId: serializer.fromJson<int?>(json['sourceEntryId']),
      sourceUri: serializer.fromJson<String>(json['sourceUri']),
      sourcePath: serializer.fromJson<String>(json['sourcePath']),
      sourceDirectory: serializer.fromJson<String>(json['sourceDirectory']),
      sourceName: serializer.fromJson<String>(json['sourceName']),
      resultUri: serializer.fromJson<String>(json['resultUri']),
      resultPath: serializer.fromJson<String>(json['resultPath']),
      resultFileName: serializer.fromJson<String>(json['resultFileName']),
      resultMimeType: serializer.fromJson<String>(json['resultMimeType']),
      resultSizeBytes: serializer.fromJson<int>(json['resultSizeBytes']),
      resultModifiedAt: serializer.fromJson<int>(json['resultModifiedAt']),
      outputKind: serializer.fromJson<String>(json['outputKind']),
      valid: serializer.fromJson<bool>(json['valid']),
      actionsJson: serializer.fromJson<String>(json['actionsJson']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      status: serializer.fromJson<String>(json['status']),
      sinkId: serializer.fromJson<String>(json['sinkId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'jobId': serializer.toJson<String>(jobId),
      'sourceEntryId': serializer.toJson<int?>(sourceEntryId),
      'sourceUri': serializer.toJson<String>(sourceUri),
      'sourcePath': serializer.toJson<String>(sourcePath),
      'sourceDirectory': serializer.toJson<String>(sourceDirectory),
      'sourceName': serializer.toJson<String>(sourceName),
      'resultUri': serializer.toJson<String>(resultUri),
      'resultPath': serializer.toJson<String>(resultPath),
      'resultFileName': serializer.toJson<String>(resultFileName),
      'resultMimeType': serializer.toJson<String>(resultMimeType),
      'resultSizeBytes': serializer.toJson<int>(resultSizeBytes),
      'resultModifiedAt': serializer.toJson<int>(resultModifiedAt),
      'outputKind': serializer.toJson<String>(outputKind),
      'valid': serializer.toJson<bool>(valid),
      'actionsJson': serializer.toJson<String>(actionsJson),
      'createdAt': serializer.toJson<int>(createdAt),
      'status': serializer.toJson<String>(status),
      'sinkId': serializer.toJson<String>(sinkId),
    };
  }

  BatchResultRow copyWith({
    String? id,
    String? jobId,
    Value<int?> sourceEntryId = const Value.absent(),
    String? sourceUri,
    String? sourcePath,
    String? sourceDirectory,
    String? sourceName,
    String? resultUri,
    String? resultPath,
    String? resultFileName,
    String? resultMimeType,
    int? resultSizeBytes,
    int? resultModifiedAt,
    String? outputKind,
    bool? valid,
    String? actionsJson,
    int? createdAt,
    String? status,
    String? sinkId,
  }) => BatchResultRow(
    id: id ?? this.id,
    jobId: jobId ?? this.jobId,
    sourceEntryId: sourceEntryId.present
        ? sourceEntryId.value
        : this.sourceEntryId,
    sourceUri: sourceUri ?? this.sourceUri,
    sourcePath: sourcePath ?? this.sourcePath,
    sourceDirectory: sourceDirectory ?? this.sourceDirectory,
    sourceName: sourceName ?? this.sourceName,
    resultUri: resultUri ?? this.resultUri,
    resultPath: resultPath ?? this.resultPath,
    resultFileName: resultFileName ?? this.resultFileName,
    resultMimeType: resultMimeType ?? this.resultMimeType,
    resultSizeBytes: resultSizeBytes ?? this.resultSizeBytes,
    resultModifiedAt: resultModifiedAt ?? this.resultModifiedAt,
    outputKind: outputKind ?? this.outputKind,
    valid: valid ?? this.valid,
    actionsJson: actionsJson ?? this.actionsJson,
    createdAt: createdAt ?? this.createdAt,
    status: status ?? this.status,
    sinkId: sinkId ?? this.sinkId,
  );
  BatchResultRow copyWithCompanion(BatchResultRowsCompanion data) {
    return BatchResultRow(
      id: data.id.present ? data.id.value : this.id,
      jobId: data.jobId.present ? data.jobId.value : this.jobId,
      sourceEntryId: data.sourceEntryId.present
          ? data.sourceEntryId.value
          : this.sourceEntryId,
      sourceUri: data.sourceUri.present ? data.sourceUri.value : this.sourceUri,
      sourcePath: data.sourcePath.present
          ? data.sourcePath.value
          : this.sourcePath,
      sourceDirectory: data.sourceDirectory.present
          ? data.sourceDirectory.value
          : this.sourceDirectory,
      sourceName: data.sourceName.present
          ? data.sourceName.value
          : this.sourceName,
      resultUri: data.resultUri.present ? data.resultUri.value : this.resultUri,
      resultPath: data.resultPath.present
          ? data.resultPath.value
          : this.resultPath,
      resultFileName: data.resultFileName.present
          ? data.resultFileName.value
          : this.resultFileName,
      resultMimeType: data.resultMimeType.present
          ? data.resultMimeType.value
          : this.resultMimeType,
      resultSizeBytes: data.resultSizeBytes.present
          ? data.resultSizeBytes.value
          : this.resultSizeBytes,
      resultModifiedAt: data.resultModifiedAt.present
          ? data.resultModifiedAt.value
          : this.resultModifiedAt,
      outputKind: data.outputKind.present
          ? data.outputKind.value
          : this.outputKind,
      valid: data.valid.present ? data.valid.value : this.valid,
      actionsJson: data.actionsJson.present
          ? data.actionsJson.value
          : this.actionsJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      status: data.status.present ? data.status.value : this.status,
      sinkId: data.sinkId.present ? data.sinkId.value : this.sinkId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BatchResultRow(')
          ..write('id: $id, ')
          ..write('jobId: $jobId, ')
          ..write('sourceEntryId: $sourceEntryId, ')
          ..write('sourceUri: $sourceUri, ')
          ..write('sourcePath: $sourcePath, ')
          ..write('sourceDirectory: $sourceDirectory, ')
          ..write('sourceName: $sourceName, ')
          ..write('resultUri: $resultUri, ')
          ..write('resultPath: $resultPath, ')
          ..write('resultFileName: $resultFileName, ')
          ..write('resultMimeType: $resultMimeType, ')
          ..write('resultSizeBytes: $resultSizeBytes, ')
          ..write('resultModifiedAt: $resultModifiedAt, ')
          ..write('outputKind: $outputKind, ')
          ..write('valid: $valid, ')
          ..write('actionsJson: $actionsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('sinkId: $sinkId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    jobId,
    sourceEntryId,
    sourceUri,
    sourcePath,
    sourceDirectory,
    sourceName,
    resultUri,
    resultPath,
    resultFileName,
    resultMimeType,
    resultSizeBytes,
    resultModifiedAt,
    outputKind,
    valid,
    actionsJson,
    createdAt,
    status,
    sinkId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BatchResultRow &&
          other.id == this.id &&
          other.jobId == this.jobId &&
          other.sourceEntryId == this.sourceEntryId &&
          other.sourceUri == this.sourceUri &&
          other.sourcePath == this.sourcePath &&
          other.sourceDirectory == this.sourceDirectory &&
          other.sourceName == this.sourceName &&
          other.resultUri == this.resultUri &&
          other.resultPath == this.resultPath &&
          other.resultFileName == this.resultFileName &&
          other.resultMimeType == this.resultMimeType &&
          other.resultSizeBytes == this.resultSizeBytes &&
          other.resultModifiedAt == this.resultModifiedAt &&
          other.outputKind == this.outputKind &&
          other.valid == this.valid &&
          other.actionsJson == this.actionsJson &&
          other.createdAt == this.createdAt &&
          other.status == this.status &&
          other.sinkId == this.sinkId);
}

class BatchResultRowsCompanion extends UpdateCompanion<BatchResultRow> {
  final Value<String> id;
  final Value<String> jobId;
  final Value<int?> sourceEntryId;
  final Value<String> sourceUri;
  final Value<String> sourcePath;
  final Value<String> sourceDirectory;
  final Value<String> sourceName;
  final Value<String> resultUri;
  final Value<String> resultPath;
  final Value<String> resultFileName;
  final Value<String> resultMimeType;
  final Value<int> resultSizeBytes;
  final Value<int> resultModifiedAt;
  final Value<String> outputKind;
  final Value<bool> valid;
  final Value<String> actionsJson;
  final Value<int> createdAt;
  final Value<String> status;
  final Value<String> sinkId;
  final Value<int> rowid;
  const BatchResultRowsCompanion({
    this.id = const Value.absent(),
    this.jobId = const Value.absent(),
    this.sourceEntryId = const Value.absent(),
    this.sourceUri = const Value.absent(),
    this.sourcePath = const Value.absent(),
    this.sourceDirectory = const Value.absent(),
    this.sourceName = const Value.absent(),
    this.resultUri = const Value.absent(),
    this.resultPath = const Value.absent(),
    this.resultFileName = const Value.absent(),
    this.resultMimeType = const Value.absent(),
    this.resultSizeBytes = const Value.absent(),
    this.resultModifiedAt = const Value.absent(),
    this.outputKind = const Value.absent(),
    this.valid = const Value.absent(),
    this.actionsJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.status = const Value.absent(),
    this.sinkId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BatchResultRowsCompanion.insert({
    required String id,
    required String jobId,
    this.sourceEntryId = const Value.absent(),
    required String sourceUri,
    this.sourcePath = const Value.absent(),
    this.sourceDirectory = const Value.absent(),
    required String sourceName,
    required String resultUri,
    this.resultPath = const Value.absent(),
    required String resultFileName,
    this.resultMimeType = const Value.absent(),
    this.resultSizeBytes = const Value.absent(),
    this.resultModifiedAt = const Value.absent(),
    this.outputKind = const Value.absent(),
    this.valid = const Value.absent(),
    this.actionsJson = const Value.absent(),
    required int createdAt,
    this.status = const Value.absent(),
    this.sinkId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       jobId = Value(jobId),
       sourceUri = Value(sourceUri),
       sourceName = Value(sourceName),
       resultUri = Value(resultUri),
       resultFileName = Value(resultFileName),
       createdAt = Value(createdAt);
  static Insertable<BatchResultRow> custom({
    Expression<String>? id,
    Expression<String>? jobId,
    Expression<int>? sourceEntryId,
    Expression<String>? sourceUri,
    Expression<String>? sourcePath,
    Expression<String>? sourceDirectory,
    Expression<String>? sourceName,
    Expression<String>? resultUri,
    Expression<String>? resultPath,
    Expression<String>? resultFileName,
    Expression<String>? resultMimeType,
    Expression<int>? resultSizeBytes,
    Expression<int>? resultModifiedAt,
    Expression<String>? outputKind,
    Expression<bool>? valid,
    Expression<String>? actionsJson,
    Expression<int>? createdAt,
    Expression<String>? status,
    Expression<String>? sinkId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jobId != null) 'jobId': jobId,
      if (sourceEntryId != null) 'sourceEntryId': sourceEntryId,
      if (sourceUri != null) 'sourceUri': sourceUri,
      if (sourcePath != null) 'sourcePath': sourcePath,
      if (sourceDirectory != null) 'sourceDirectory': sourceDirectory,
      if (sourceName != null) 'sourceName': sourceName,
      if (resultUri != null) 'resultUri': resultUri,
      if (resultPath != null) 'resultPath': resultPath,
      if (resultFileName != null) 'resultFileName': resultFileName,
      if (resultMimeType != null) 'resultMimeType': resultMimeType,
      if (resultSizeBytes != null) 'resultSizeBytes': resultSizeBytes,
      if (resultModifiedAt != null) 'resultModifiedAt': resultModifiedAt,
      if (outputKind != null) 'outputKind': outputKind,
      if (valid != null) 'valid': valid,
      if (actionsJson != null) 'actionsJson': actionsJson,
      if (createdAt != null) 'createdAt': createdAt,
      if (status != null) 'status': status,
      if (sinkId != null) 'sinkId': sinkId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BatchResultRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? jobId,
    Value<int?>? sourceEntryId,
    Value<String>? sourceUri,
    Value<String>? sourcePath,
    Value<String>? sourceDirectory,
    Value<String>? sourceName,
    Value<String>? resultUri,
    Value<String>? resultPath,
    Value<String>? resultFileName,
    Value<String>? resultMimeType,
    Value<int>? resultSizeBytes,
    Value<int>? resultModifiedAt,
    Value<String>? outputKind,
    Value<bool>? valid,
    Value<String>? actionsJson,
    Value<int>? createdAt,
    Value<String>? status,
    Value<String>? sinkId,
    Value<int>? rowid,
  }) {
    return BatchResultRowsCompanion(
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      sourceEntryId: sourceEntryId ?? this.sourceEntryId,
      sourceUri: sourceUri ?? this.sourceUri,
      sourcePath: sourcePath ?? this.sourcePath,
      sourceDirectory: sourceDirectory ?? this.sourceDirectory,
      sourceName: sourceName ?? this.sourceName,
      resultUri: resultUri ?? this.resultUri,
      resultPath: resultPath ?? this.resultPath,
      resultFileName: resultFileName ?? this.resultFileName,
      resultMimeType: resultMimeType ?? this.resultMimeType,
      resultSizeBytes: resultSizeBytes ?? this.resultSizeBytes,
      resultModifiedAt: resultModifiedAt ?? this.resultModifiedAt,
      outputKind: outputKind ?? this.outputKind,
      valid: valid ?? this.valid,
      actionsJson: actionsJson ?? this.actionsJson,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      sinkId: sinkId ?? this.sinkId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (jobId.present) {
      map['jobId'] = Variable<String>(jobId.value);
    }
    if (sourceEntryId.present) {
      map['sourceEntryId'] = Variable<int>(sourceEntryId.value);
    }
    if (sourceUri.present) {
      map['sourceUri'] = Variable<String>(sourceUri.value);
    }
    if (sourcePath.present) {
      map['sourcePath'] = Variable<String>(sourcePath.value);
    }
    if (sourceDirectory.present) {
      map['sourceDirectory'] = Variable<String>(sourceDirectory.value);
    }
    if (sourceName.present) {
      map['sourceName'] = Variable<String>(sourceName.value);
    }
    if (resultUri.present) {
      map['resultUri'] = Variable<String>(resultUri.value);
    }
    if (resultPath.present) {
      map['resultPath'] = Variable<String>(resultPath.value);
    }
    if (resultFileName.present) {
      map['resultFileName'] = Variable<String>(resultFileName.value);
    }
    if (resultMimeType.present) {
      map['resultMimeType'] = Variable<String>(resultMimeType.value);
    }
    if (resultSizeBytes.present) {
      map['resultSizeBytes'] = Variable<int>(resultSizeBytes.value);
    }
    if (resultModifiedAt.present) {
      map['resultModifiedAt'] = Variable<int>(resultModifiedAt.value);
    }
    if (outputKind.present) {
      map['outputKind'] = Variable<String>(outputKind.value);
    }
    if (valid.present) {
      map['valid'] = Variable<bool>(valid.value);
    }
    if (actionsJson.present) {
      map['actionsJson'] = Variable<String>(actionsJson.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (sinkId.present) {
      map['sinkId'] = Variable<String>(sinkId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BatchResultRowsCompanion(')
          ..write('id: $id, ')
          ..write('jobId: $jobId, ')
          ..write('sourceEntryId: $sourceEntryId, ')
          ..write('sourceUri: $sourceUri, ')
          ..write('sourcePath: $sourcePath, ')
          ..write('sourceDirectory: $sourceDirectory, ')
          ..write('sourceName: $sourceName, ')
          ..write('resultUri: $resultUri, ')
          ..write('resultPath: $resultPath, ')
          ..write('resultFileName: $resultFileName, ')
          ..write('resultMimeType: $resultMimeType, ')
          ..write('resultSizeBytes: $resultSizeBytes, ')
          ..write('resultModifiedAt: $resultModifiedAt, ')
          ..write('outputKind: $outputKind, ')
          ..write('valid: $valid, ')
          ..write('actionsJson: $actionsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('sinkId: $sinkId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BatchProfileRowsTable extends BatchProfileRows
    with TableInfo<$BatchProfileRowsTable, BatchProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BatchProfileRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _serialMeta = const VerificationMeta('serial');
  @override
  late final GeneratedColumn<int> serial = GeneratedColumn<int>(
    'serial',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _actionsJsonMeta = const VerificationMeta(
    'actionsJson',
  );
  @override
  late final GeneratedColumn<String> actionsJson = GeneratedColumn<String>(
    'actionsJson',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('batch'),
  );
  static const VerificationMeta _sinkIdMeta = const VerificationMeta('sinkId');
  @override
  late final GeneratedColumn<String> sinkId = GeneratedColumn<String>(
    'sinkId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('results'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sortOrder',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'isActive',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("isActive" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    serial,
    actionsJson,
    kind,
    sinkId,
    sortOrder,
    isActive,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'batch_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<BatchProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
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
    if (data.containsKey('serial')) {
      context.handle(
        _serialMeta,
        serial.isAcceptableOrUnknown(data['serial']!, _serialMeta),
      );
    }
    if (data.containsKey('actionsJson')) {
      context.handle(
        _actionsJsonMeta,
        actionsJson.isAcceptableOrUnknown(
          data['actionsJson']!,
          _actionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('sinkId')) {
      context.handle(
        _sinkIdMeta,
        sinkId.isAcceptableOrUnknown(data['sinkId']!, _sinkIdMeta),
      );
    }
    if (data.containsKey('sortOrder')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sortOrder']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('isActive')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['isActive']!, _isActiveMeta),
      );
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BatchProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BatchProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      serial: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}serial'],
      )!,
      actionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actionsJson'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      sinkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sinkId'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sortOrder'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}isActive'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
    );
  }

  @override
  $BatchProfileRowsTable createAlias(String alias) {
    return $BatchProfileRowsTable(attachedDatabase, alias);
  }
}

class BatchProfileRow extends DataClass implements Insertable<BatchProfileRow> {
  final String id;
  final String name;

  /// A user-written note; empty means the view shows [createdAt].
  final String description;

  /// Incrementing number of a user-created preset; seeded rows keep `0`.
  final int serial;
  final String actionsJson;

  /// `batch`, `share`, `groupedWallpaper` or `triage`.
  final String kind;

  /// The output container the preset runs into.
  final String sinkId;
  final int sortOrder;
  final bool isActive;
  final int createdAt;
  final int updatedAt;
  const BatchProfileRow({
    required this.id,
    required this.name,
    required this.description,
    required this.serial,
    required this.actionsJson,
    required this.kind,
    required this.sinkId,
    required this.sortOrder,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['serial'] = Variable<int>(serial);
    map['actionsJson'] = Variable<String>(actionsJson);
    map['kind'] = Variable<String>(kind);
    map['sinkId'] = Variable<String>(sinkId);
    map['sortOrder'] = Variable<int>(sortOrder);
    map['isActive'] = Variable<bool>(isActive);
    map['createdAt'] = Variable<int>(createdAt);
    map['updatedAt'] = Variable<int>(updatedAt);
    return map;
  }

  BatchProfileRowsCompanion toCompanion(bool nullToAbsent) {
    return BatchProfileRowsCompanion(
      id: Value(id),
      name: Value(name),
      description: Value(description),
      serial: Value(serial),
      actionsJson: Value(actionsJson),
      kind: Value(kind),
      sinkId: Value(sinkId),
      sortOrder: Value(sortOrder),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BatchProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BatchProfileRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      serial: serializer.fromJson<int>(json['serial']),
      actionsJson: serializer.fromJson<String>(json['actionsJson']),
      kind: serializer.fromJson<String>(json['kind']),
      sinkId: serializer.fromJson<String>(json['sinkId']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'serial': serializer.toJson<int>(serial),
      'actionsJson': serializer.toJson<String>(actionsJson),
      'kind': serializer.toJson<String>(kind),
      'sinkId': serializer.toJson<String>(sinkId),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BatchProfileRow copyWith({
    String? id,
    String? name,
    String? description,
    int? serial,
    String? actionsJson,
    String? kind,
    String? sinkId,
    int? sortOrder,
    bool? isActive,
    int? createdAt,
    int? updatedAt,
  }) => BatchProfileRow(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    serial: serial ?? this.serial,
    actionsJson: actionsJson ?? this.actionsJson,
    kind: kind ?? this.kind,
    sinkId: sinkId ?? this.sinkId,
    sortOrder: sortOrder ?? this.sortOrder,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BatchProfileRow copyWithCompanion(BatchProfileRowsCompanion data) {
    return BatchProfileRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      serial: data.serial.present ? data.serial.value : this.serial,
      actionsJson: data.actionsJson.present
          ? data.actionsJson.value
          : this.actionsJson,
      kind: data.kind.present ? data.kind.value : this.kind,
      sinkId: data.sinkId.present ? data.sinkId.value : this.sinkId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BatchProfileRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('serial: $serial, ')
          ..write('actionsJson: $actionsJson, ')
          ..write('kind: $kind, ')
          ..write('sinkId: $sinkId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    serial,
    actionsJson,
    kind,
    sinkId,
    sortOrder,
    isActive,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BatchProfileRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.serial == this.serial &&
          other.actionsJson == this.actionsJson &&
          other.kind == this.kind &&
          other.sinkId == this.sinkId &&
          other.sortOrder == this.sortOrder &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BatchProfileRowsCompanion extends UpdateCompanion<BatchProfileRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> description;
  final Value<int> serial;
  final Value<String> actionsJson;
  final Value<String> kind;
  final Value<String> sinkId;
  final Value<int> sortOrder;
  final Value<bool> isActive;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BatchProfileRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.serial = const Value.absent(),
    this.actionsJson = const Value.absent(),
    this.kind = const Value.absent(),
    this.sinkId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BatchProfileRowsCompanion.insert({
    required String id,
    required String name,
    this.description = const Value.absent(),
    this.serial = const Value.absent(),
    this.actionsJson = const Value.absent(),
    this.kind = const Value.absent(),
    this.sinkId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isActive = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<BatchProfileRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<int>? serial,
    Expression<String>? actionsJson,
    Expression<String>? kind,
    Expression<String>? sinkId,
    Expression<int>? sortOrder,
    Expression<bool>? isActive,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (serial != null) 'serial': serial,
      if (actionsJson != null) 'actionsJson': actionsJson,
      if (kind != null) 'kind': kind,
      if (sinkId != null) 'sinkId': sinkId,
      if (sortOrder != null) 'sortOrder': sortOrder,
      if (isActive != null) 'isActive': isActive,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BatchProfileRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? description,
    Value<int>? serial,
    Value<String>? actionsJson,
    Value<String>? kind,
    Value<String>? sinkId,
    Value<int>? sortOrder,
    Value<bool>? isActive,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BatchProfileRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      serial: serial ?? this.serial,
      actionsJson: actionsJson ?? this.actionsJson,
      kind: kind ?? this.kind,
      sinkId: sinkId ?? this.sinkId,
      sortOrder: sortOrder ?? this.sortOrder,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (serial.present) {
      map['serial'] = Variable<int>(serial.value);
    }
    if (actionsJson.present) {
      map['actionsJson'] = Variable<String>(actionsJson.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (sinkId.present) {
      map['sinkId'] = Variable<String>(sinkId.value);
    }
    if (sortOrder.present) {
      map['sortOrder'] = Variable<int>(sortOrder.value);
    }
    if (isActive.present) {
      map['isActive'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BatchProfileRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('serial: $serial, ')
          ..write('actionsJson: $actionsJson, ')
          ..write('kind: $kind, ')
          ..write('sinkId: $sinkId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BatchRunHistoryRowsTable extends BatchRunHistoryRows
    with TableInfo<$BatchRunHistoryRowsTable, BatchRunHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BatchRunHistoryRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionsJsonMeta = const VerificationMeta(
    'actionsJson',
  );
  @override
  late final GeneratedColumn<String> actionsJson = GeneratedColumn<String>(
    'actionsJson',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sinkIdMeta = const VerificationMeta('sinkId');
  @override
  late final GeneratedColumn<String> sinkId = GeneratedColumn<String>(
    'sinkId',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('results'),
  );
  static const VerificationMeta _fileCountMeta = const VerificationMeta(
    'fileCount',
  );
  @override
  late final GeneratedColumn<int> fileCount = GeneratedColumn<int>(
    'fileCount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actionsJson,
    target,
    sinkId,
    fileCount,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'batch_run_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<BatchRunHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('actionsJson')) {
      context.handle(
        _actionsJsonMeta,
        actionsJson.isAcceptableOrUnknown(
          data['actionsJson']!,
          _actionsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_actionsJsonMeta);
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('sinkId')) {
      context.handle(
        _sinkIdMeta,
        sinkId.isAcceptableOrUnknown(data['sinkId']!, _sinkIdMeta),
      );
    }
    if (data.containsKey('fileCount')) {
      context.handle(
        _fileCountMeta,
        fileCount.isAcceptableOrUnknown(data['fileCount']!, _fileCountMeta),
      );
    } else if (isInserting) {
      context.missing(_fileCountMeta);
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BatchRunHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BatchRunHistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}actionsJson'],
      )!,
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target'],
      )!,
      sinkId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sinkId'],
      )!,
      fileCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fileCount'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
    );
  }

  @override
  $BatchRunHistoryRowsTable createAlias(String alias) {
    return $BatchRunHistoryRowsTable(attachedDatabase, alias);
  }
}

class BatchRunHistoryRow extends DataClass
    implements Insertable<BatchRunHistoryRow> {
  /// A microsecond timestamp, unique for one run.
  final String id;
  final String actionsJson;

  /// The legacy `BatchRunTarget.name` the row was written with.
  final String target;

  /// The output container the run used; the history restores it on replay.
  final String sinkId;

  /// How many images the run was started on.
  final int fileCount;
  final int createdAt;
  const BatchRunHistoryRow({
    required this.id,
    required this.actionsJson,
    required this.target,
    required this.sinkId,
    required this.fileCount,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['actionsJson'] = Variable<String>(actionsJson);
    map['target'] = Variable<String>(target);
    map['sinkId'] = Variable<String>(sinkId);
    map['fileCount'] = Variable<int>(fileCount);
    map['createdAt'] = Variable<int>(createdAt);
    return map;
  }

  BatchRunHistoryRowsCompanion toCompanion(bool nullToAbsent) {
    return BatchRunHistoryRowsCompanion(
      id: Value(id),
      actionsJson: Value(actionsJson),
      target: Value(target),
      sinkId: Value(sinkId),
      fileCount: Value(fileCount),
      createdAt: Value(createdAt),
    );
  }

  factory BatchRunHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BatchRunHistoryRow(
      id: serializer.fromJson<String>(json['id']),
      actionsJson: serializer.fromJson<String>(json['actionsJson']),
      target: serializer.fromJson<String>(json['target']),
      sinkId: serializer.fromJson<String>(json['sinkId']),
      fileCount: serializer.fromJson<int>(json['fileCount']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actionsJson': serializer.toJson<String>(actionsJson),
      'target': serializer.toJson<String>(target),
      'sinkId': serializer.toJson<String>(sinkId),
      'fileCount': serializer.toJson<int>(fileCount),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  BatchRunHistoryRow copyWith({
    String? id,
    String? actionsJson,
    String? target,
    String? sinkId,
    int? fileCount,
    int? createdAt,
  }) => BatchRunHistoryRow(
    id: id ?? this.id,
    actionsJson: actionsJson ?? this.actionsJson,
    target: target ?? this.target,
    sinkId: sinkId ?? this.sinkId,
    fileCount: fileCount ?? this.fileCount,
    createdAt: createdAt ?? this.createdAt,
  );
  BatchRunHistoryRow copyWithCompanion(BatchRunHistoryRowsCompanion data) {
    return BatchRunHistoryRow(
      id: data.id.present ? data.id.value : this.id,
      actionsJson: data.actionsJson.present
          ? data.actionsJson.value
          : this.actionsJson,
      target: data.target.present ? data.target.value : this.target,
      sinkId: data.sinkId.present ? data.sinkId.value : this.sinkId,
      fileCount: data.fileCount.present ? data.fileCount.value : this.fileCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BatchRunHistoryRow(')
          ..write('id: $id, ')
          ..write('actionsJson: $actionsJson, ')
          ..write('target: $target, ')
          ..write('sinkId: $sinkId, ')
          ..write('fileCount: $fileCount, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, actionsJson, target, sinkId, fileCount, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BatchRunHistoryRow &&
          other.id == this.id &&
          other.actionsJson == this.actionsJson &&
          other.target == this.target &&
          other.sinkId == this.sinkId &&
          other.fileCount == this.fileCount &&
          other.createdAt == this.createdAt);
}

class BatchRunHistoryRowsCompanion extends UpdateCompanion<BatchRunHistoryRow> {
  final Value<String> id;
  final Value<String> actionsJson;
  final Value<String> target;
  final Value<String> sinkId;
  final Value<int> fileCount;
  final Value<int> createdAt;
  final Value<int> rowid;
  const BatchRunHistoryRowsCompanion({
    this.id = const Value.absent(),
    this.actionsJson = const Value.absent(),
    this.target = const Value.absent(),
    this.sinkId = const Value.absent(),
    this.fileCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BatchRunHistoryRowsCompanion.insert({
    required String id,
    required String actionsJson,
    required String target,
    this.sinkId = const Value.absent(),
    required int fileCount,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       actionsJson = Value(actionsJson),
       target = Value(target),
       fileCount = Value(fileCount),
       createdAt = Value(createdAt);
  static Insertable<BatchRunHistoryRow> custom({
    Expression<String>? id,
    Expression<String>? actionsJson,
    Expression<String>? target,
    Expression<String>? sinkId,
    Expression<int>? fileCount,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actionsJson != null) 'actionsJson': actionsJson,
      if (target != null) 'target': target,
      if (sinkId != null) 'sinkId': sinkId,
      if (fileCount != null) 'fileCount': fileCount,
      if (createdAt != null) 'createdAt': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BatchRunHistoryRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? actionsJson,
    Value<String>? target,
    Value<String>? sinkId,
    Value<int>? fileCount,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return BatchRunHistoryRowsCompanion(
      id: id ?? this.id,
      actionsJson: actionsJson ?? this.actionsJson,
      target: target ?? this.target,
      sinkId: sinkId ?? this.sinkId,
      fileCount: fileCount ?? this.fileCount,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actionsJson.present) {
      map['actionsJson'] = Variable<String>(actionsJson.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    if (sinkId.present) {
      map['sinkId'] = Variable<String>(sinkId.value);
    }
    if (fileCount.present) {
      map['fileCount'] = Variable<int>(fileCount.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BatchRunHistoryRowsCompanion(')
          ..write('id: $id, ')
          ..write('actionsJson: $actionsJson, ')
          ..write('target: $target, ')
          ..write('sinkId: $sinkId, ')
          ..write('fileCount: $fileCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BatchSinkRowsTable extends BatchSinkRows
    with TableInfo<$BatchSinkRowsTable, BatchSinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BatchSinkRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relativePath',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _namePatternMeta = const VerificationMeta(
    'namePattern',
  );
  @override
  late final GeneratedColumn<String> namePattern = GeneratedColumn<String>(
    'namePattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{name}'),
  );
  static const VerificationMeta _retentionDaysMeta = const VerificationMeta(
    'retentionDays',
  );
  @override
  late final GeneratedColumn<int> retentionDays = GeneratedColumn<int>(
    'retentionDays',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _capacityMeta = const VerificationMeta(
    'capacity',
  );
  @override
  late final GeneratedColumn<int> capacity = GeneratedColumn<int>(
    'capacity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _outputTimeMeta = const VerificationMeta(
    'outputTime',
  );
  @override
  late final GeneratedColumn<String> outputTime = GeneratedColumn<String>(
    'outputTime',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('now'),
  );
  static const VerificationMeta _builtInMeta = const VerificationMeta(
    'builtIn',
  );
  @override
  late final GeneratedColumn<bool> builtIn = GeneratedColumn<bool>(
    'builtIn',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("builtIn" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'createdAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updatedAt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    relativePath,
    namePattern,
    retentionDays,
    capacity,
    outputTime,
    builtIn,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'batch_sinks';
  @override
  VerificationContext validateIntegrity(
    Insertable<BatchSinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('relativePath')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relativePath']!,
          _relativePathMeta,
        ),
      );
    }
    if (data.containsKey('namePattern')) {
      context.handle(
        _namePatternMeta,
        namePattern.isAcceptableOrUnknown(
          data['namePattern']!,
          _namePatternMeta,
        ),
      );
    }
    if (data.containsKey('retentionDays')) {
      context.handle(
        _retentionDaysMeta,
        retentionDays.isAcceptableOrUnknown(
          data['retentionDays']!,
          _retentionDaysMeta,
        ),
      );
    }
    if (data.containsKey('capacity')) {
      context.handle(
        _capacityMeta,
        capacity.isAcceptableOrUnknown(data['capacity']!, _capacityMeta),
      );
    }
    if (data.containsKey('outputTime')) {
      context.handle(
        _outputTimeMeta,
        outputTime.isAcceptableOrUnknown(data['outputTime']!, _outputTimeMeta),
      );
    }
    if (data.containsKey('builtIn')) {
      context.handle(
        _builtInMeta,
        builtIn.isAcceptableOrUnknown(data['builtIn']!, _builtInMeta),
      );
    }
    if (data.containsKey('createdAt')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['createdAt']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updatedAt')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updatedAt']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BatchSinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BatchSinkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relativePath'],
      )!,
      namePattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}namePattern'],
      )!,
      retentionDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retentionDays'],
      )!,
      capacity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}capacity'],
      )!,
      outputTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outputTime'],
      )!,
      builtIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}builtIn'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}createdAt'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updatedAt'],
      )!,
    );
  }

  @override
  $BatchSinkRowsTable createAlias(String alias) {
    return $BatchSinkRowsTable(attachedDatabase, alias);
  }
}

class BatchSinkRow extends DataClass implements Insertable<BatchSinkRow> {
  final String id;

  /// Empty for a built-in seed: the view resolves its localized label from [id].
  final String name;

  /// MediaStore relative path below the primary storage root; empty for `none`.
  final String relativePath;
  final String namePattern;

  /// Delete results older than this many days; `0` turns the rule off.
  final int retentionDays;

  /// Keep at most this many results, oldest first; `0` means unlimited.
  final int capacity;

  /// `BatchOutputTime.name`: `now` or `sourceModified`.
  final String outputTime;
  final bool builtIn;
  final int createdAt;
  final int updatedAt;
  const BatchSinkRow({
    required this.id,
    required this.name,
    required this.relativePath,
    required this.namePattern,
    required this.retentionDays,
    required this.capacity,
    required this.outputTime,
    required this.builtIn,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['relativePath'] = Variable<String>(relativePath);
    map['namePattern'] = Variable<String>(namePattern);
    map['retentionDays'] = Variable<int>(retentionDays);
    map['capacity'] = Variable<int>(capacity);
    map['outputTime'] = Variable<String>(outputTime);
    map['builtIn'] = Variable<bool>(builtIn);
    map['createdAt'] = Variable<int>(createdAt);
    map['updatedAt'] = Variable<int>(updatedAt);
    return map;
  }

  BatchSinkRowsCompanion toCompanion(bool nullToAbsent) {
    return BatchSinkRowsCompanion(
      id: Value(id),
      name: Value(name),
      relativePath: Value(relativePath),
      namePattern: Value(namePattern),
      retentionDays: Value(retentionDays),
      capacity: Value(capacity),
      outputTime: Value(outputTime),
      builtIn: Value(builtIn),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BatchSinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BatchSinkRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      namePattern: serializer.fromJson<String>(json['namePattern']),
      retentionDays: serializer.fromJson<int>(json['retentionDays']),
      capacity: serializer.fromJson<int>(json['capacity']),
      outputTime: serializer.fromJson<String>(json['outputTime']),
      builtIn: serializer.fromJson<bool>(json['builtIn']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'relativePath': serializer.toJson<String>(relativePath),
      'namePattern': serializer.toJson<String>(namePattern),
      'retentionDays': serializer.toJson<int>(retentionDays),
      'capacity': serializer.toJson<int>(capacity),
      'outputTime': serializer.toJson<String>(outputTime),
      'builtIn': serializer.toJson<bool>(builtIn),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BatchSinkRow copyWith({
    String? id,
    String? name,
    String? relativePath,
    String? namePattern,
    int? retentionDays,
    int? capacity,
    String? outputTime,
    bool? builtIn,
    int? createdAt,
    int? updatedAt,
  }) => BatchSinkRow(
    id: id ?? this.id,
    name: name ?? this.name,
    relativePath: relativePath ?? this.relativePath,
    namePattern: namePattern ?? this.namePattern,
    retentionDays: retentionDays ?? this.retentionDays,
    capacity: capacity ?? this.capacity,
    outputTime: outputTime ?? this.outputTime,
    builtIn: builtIn ?? this.builtIn,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BatchSinkRow copyWithCompanion(BatchSinkRowsCompanion data) {
    return BatchSinkRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      namePattern: data.namePattern.present
          ? data.namePattern.value
          : this.namePattern,
      retentionDays: data.retentionDays.present
          ? data.retentionDays.value
          : this.retentionDays,
      capacity: data.capacity.present ? data.capacity.value : this.capacity,
      outputTime: data.outputTime.present
          ? data.outputTime.value
          : this.outputTime,
      builtIn: data.builtIn.present ? data.builtIn.value : this.builtIn,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BatchSinkRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('relativePath: $relativePath, ')
          ..write('namePattern: $namePattern, ')
          ..write('retentionDays: $retentionDays, ')
          ..write('capacity: $capacity, ')
          ..write('outputTime: $outputTime, ')
          ..write('builtIn: $builtIn, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    relativePath,
    namePattern,
    retentionDays,
    capacity,
    outputTime,
    builtIn,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BatchSinkRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.relativePath == this.relativePath &&
          other.namePattern == this.namePattern &&
          other.retentionDays == this.retentionDays &&
          other.capacity == this.capacity &&
          other.outputTime == this.outputTime &&
          other.builtIn == this.builtIn &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BatchSinkRowsCompanion extends UpdateCompanion<BatchSinkRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> relativePath;
  final Value<String> namePattern;
  final Value<int> retentionDays;
  final Value<int> capacity;
  final Value<String> outputTime;
  final Value<bool> builtIn;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BatchSinkRowsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.namePattern = const Value.absent(),
    this.retentionDays = const Value.absent(),
    this.capacity = const Value.absent(),
    this.outputTime = const Value.absent(),
    this.builtIn = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BatchSinkRowsCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.namePattern = const Value.absent(),
    this.retentionDays = const Value.absent(),
    this.capacity = const Value.absent(),
    this.outputTime = const Value.absent(),
    this.builtIn = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<BatchSinkRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? relativePath,
    Expression<String>? namePattern,
    Expression<int>? retentionDays,
    Expression<int>? capacity,
    Expression<String>? outputTime,
    Expression<bool>? builtIn,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (relativePath != null) 'relativePath': relativePath,
      if (namePattern != null) 'namePattern': namePattern,
      if (retentionDays != null) 'retentionDays': retentionDays,
      if (capacity != null) 'capacity': capacity,
      if (outputTime != null) 'outputTime': outputTime,
      if (builtIn != null) 'builtIn': builtIn,
      if (createdAt != null) 'createdAt': createdAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BatchSinkRowsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? relativePath,
    Value<String>? namePattern,
    Value<int>? retentionDays,
    Value<int>? capacity,
    Value<String>? outputTime,
    Value<bool>? builtIn,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BatchSinkRowsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      relativePath: relativePath ?? this.relativePath,
      namePattern: namePattern ?? this.namePattern,
      retentionDays: retentionDays ?? this.retentionDays,
      capacity: capacity ?? this.capacity,
      outputTime: outputTime ?? this.outputTime,
      builtIn: builtIn ?? this.builtIn,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (relativePath.present) {
      map['relativePath'] = Variable<String>(relativePath.value);
    }
    if (namePattern.present) {
      map['namePattern'] = Variable<String>(namePattern.value);
    }
    if (retentionDays.present) {
      map['retentionDays'] = Variable<int>(retentionDays.value);
    }
    if (capacity.present) {
      map['capacity'] = Variable<int>(capacity.value);
    }
    if (outputTime.present) {
      map['outputTime'] = Variable<String>(outputTime.value);
    }
    if (builtIn.present) {
      map['builtIn'] = Variable<bool>(builtIn.value);
    }
    if (createdAt.present) {
      map['createdAt'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updatedAt'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BatchSinkRowsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('relativePath: $relativePath, ')
          ..write('namePattern: $namePattern, ')
          ..write('retentionDays: $retentionDays, ')
          ..write('capacity: $capacity, ')
          ..write('outputTime: $outputTime, ')
          ..write('builtIn: $builtIn, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $EntriesTableTable entriesTable = $EntriesTableTable(this);
  late final $DateTakenTableTable dateTakenTable = $DateTakenTableTable(this);
  late final $MetadataTableTable metadataTable = $MetadataTableTable(this);
  late final $AddressesTableTable addressesTable = $AddressesTableTable(this);
  late final $FavouritesTableTable favouritesTable = $FavouritesTableTable(
    this,
  );
  late final $CoversTableTable coversTable = $CoversTableTable(this);
  late final $DynamicAlbumsTableTable dynamicAlbumsTable =
      $DynamicAlbumsTableTable(this);
  late final $VaultsTableTable vaultsTable = $VaultsTableTable(this);
  late final $TrashTableTable trashTable = $TrashTableTable(this);
  late final $VideoPlaybackTableTable videoPlaybackTable =
      $VideoPlaybackTableTable(this);
  late final $DebugTableTable debugTable = $DebugTableTable(this);
  late final $AppMetaTableTable appMetaTable = $AppMetaTableTable(this);
  late final $SettingsValuesTableTable settingsValuesTable =
      $SettingsValuesTableTable(this);
  late final $VisibleRangePresetRowsTable visibleRangePresetRows =
      $VisibleRangePresetRowsTable(this);
  late final $VisibleRangeRowsTable visibleRangeRows = $VisibleRangeRowsTable(
    this,
  );
  late final $VisibleRangeRuleRowsTable visibleRangeRuleRows =
      $VisibleRangeRuleRowsTable(this);
  late final $VisibleRangeRuleUsageRowsTable visibleRangeRuleUsageRows =
      $VisibleRangeRuleUsageRowsTable(this);
  late final $VisibleRangeKeyValuesTable visibleRangeKeyValues =
      $VisibleRangeKeyValuesTable(this);
  late final $WallpaperGroupRowsTable wallpaperGroupRows =
      $WallpaperGroupRowsTable(this);
  late final $GroupedWallpaperHistoryRowsTable groupedWallpaperHistoryRows =
      $GroupedWallpaperHistoryRowsTable(this);
  late final $RefraEditSessionRowsTable refraEditSessionRows =
      $RefraEditSessionRowsTable(this);
  late final $RefraEditOutputRowsTable refraEditOutputRows =
      $RefraEditOutputRowsTable(this);
  late final $BatchResultRowsTable batchResultRows = $BatchResultRowsTable(
    this,
  );
  late final $BatchProfileRowsTable batchProfileRows = $BatchProfileRowsTable(
    this,
  );
  late final $BatchRunHistoryRowsTable batchRunHistoryRows =
      $BatchRunHistoryRowsTable(this);
  late final $BatchSinkRowsTable batchSinkRows = $BatchSinkRowsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    entriesTable,
    dateTakenTable,
    metadataTable,
    addressesTable,
    favouritesTable,
    coversTable,
    dynamicAlbumsTable,
    vaultsTable,
    trashTable,
    videoPlaybackTable,
    debugTable,
    appMetaTable,
    settingsValuesTable,
    visibleRangePresetRows,
    visibleRangeRows,
    visibleRangeRuleRows,
    visibleRangeRuleUsageRows,
    visibleRangeKeyValues,
    wallpaperGroupRows,
    groupedWallpaperHistoryRows,
    refraEditSessionRows,
    refraEditOutputRows,
    batchResultRows,
    batchProfileRows,
    batchRunHistoryRows,
    batchSinkRows,
  ];
}

typedef $$EntriesTableTableCreateCompanionBuilder =
    EntriesTableCompanion Function({
      Value<int> id,
      Value<int?> contentId,
      Value<String?> uri,
      Value<String?> path,
      Value<String?> mimeType,
      Value<int?> width,
      Value<int?> height,
      Value<int?> rotationDegrees,
      Value<int?> sizeBytes,
      Value<String?> title,
      Value<int?> dateAddedSecs,
      Value<int?> dateModifiedMillis,
      Value<int?> sourceDateTakenMillis,
      Value<int?> durationMillis,
      Value<int?> trashed,
      Value<int?> origin,
      Value<String?> directory,
      Value<String?> baseName,
      Value<String?> stackKey,
      Value<int?> stackTileId,
    });
typedef $$EntriesTableTableUpdateCompanionBuilder =
    EntriesTableCompanion Function({
      Value<int> id,
      Value<int?> contentId,
      Value<String?> uri,
      Value<String?> path,
      Value<String?> mimeType,
      Value<int?> width,
      Value<int?> height,
      Value<int?> rotationDegrees,
      Value<int?> sizeBytes,
      Value<String?> title,
      Value<int?> dateAddedSecs,
      Value<int?> dateModifiedMillis,
      Value<int?> sourceDateTakenMillis,
      Value<int?> durationMillis,
      Value<int?> trashed,
      Value<int?> origin,
      Value<String?> directory,
      Value<String?> baseName,
      Value<String?> stackKey,
      Value<int?> stackTileId,
    });

class $$EntriesTableTableFilterComposer
    extends Composer<_$AppDatabase, $EntriesTableTable> {
  $$EntriesTableTableFilterComposer({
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

  ColumnFilters<int> get contentId => $composableBuilder(
    column: $table.contentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rotationDegrees => $composableBuilder(
    column: $table.rotationDegrees,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateAddedSecs => $composableBuilder(
    column: $table.dateAddedSecs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateModifiedMillis => $composableBuilder(
    column: $table.dateModifiedMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourceDateTakenMillis => $composableBuilder(
    column: $table.sourceDateTakenMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMillis => $composableBuilder(
    column: $table.durationMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trashed => $composableBuilder(
    column: $table.trashed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get directory => $composableBuilder(
    column: $table.directory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseName => $composableBuilder(
    column: $table.baseName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stackKey => $composableBuilder(
    column: $table.stackKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stackTileId => $composableBuilder(
    column: $table.stackTileId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EntriesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EntriesTableTable> {
  $$EntriesTableTableOrderingComposer({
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

  ColumnOrderings<int> get contentId => $composableBuilder(
    column: $table.contentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rotationDegrees => $composableBuilder(
    column: $table.rotationDegrees,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateAddedSecs => $composableBuilder(
    column: $table.dateAddedSecs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateModifiedMillis => $composableBuilder(
    column: $table.dateModifiedMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceDateTakenMillis => $composableBuilder(
    column: $table.sourceDateTakenMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMillis => $composableBuilder(
    column: $table.durationMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trashed => $composableBuilder(
    column: $table.trashed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get directory => $composableBuilder(
    column: $table.directory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseName => $composableBuilder(
    column: $table.baseName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stackKey => $composableBuilder(
    column: $table.stackKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stackTileId => $composableBuilder(
    column: $table.stackTileId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EntriesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntriesTableTable> {
  $$EntriesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get contentId =>
      $composableBuilder(column: $table.contentId, builder: (column) => column);

  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get rotationDegrees => $composableBuilder(
    column: $table.rotationDegrees,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get dateAddedSecs => $composableBuilder(
    column: $table.dateAddedSecs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dateModifiedMillis => $composableBuilder(
    column: $table.dateModifiedMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sourceDateTakenMillis => $composableBuilder(
    column: $table.sourceDateTakenMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMillis => $composableBuilder(
    column: $table.durationMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trashed =>
      $composableBuilder(column: $table.trashed, builder: (column) => column);

  GeneratedColumn<int> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get directory =>
      $composableBuilder(column: $table.directory, builder: (column) => column);

  GeneratedColumn<String> get baseName =>
      $composableBuilder(column: $table.baseName, builder: (column) => column);

  GeneratedColumn<String> get stackKey =>
      $composableBuilder(column: $table.stackKey, builder: (column) => column);

  GeneratedColumn<int> get stackTileId => $composableBuilder(
    column: $table.stackTileId,
    builder: (column) => column,
  );
}

class $$EntriesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntriesTableTable,
          EntriesTableData,
          $$EntriesTableTableFilterComposer,
          $$EntriesTableTableOrderingComposer,
          $$EntriesTableTableAnnotationComposer,
          $$EntriesTableTableCreateCompanionBuilder,
          $$EntriesTableTableUpdateCompanionBuilder,
          (
            EntriesTableData,
            BaseReferences<_$AppDatabase, $EntriesTableTable, EntriesTableData>,
          ),
          EntriesTableData,
          PrefetchHooks Function()
        > {
  $$EntriesTableTableTableManager(_$AppDatabase db, $EntriesTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntriesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntriesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntriesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> contentId = const Value.absent(),
                Value<String?> uri = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> rotationDegrees = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<int?> dateAddedSecs = const Value.absent(),
                Value<int?> dateModifiedMillis = const Value.absent(),
                Value<int?> sourceDateTakenMillis = const Value.absent(),
                Value<int?> durationMillis = const Value.absent(),
                Value<int?> trashed = const Value.absent(),
                Value<int?> origin = const Value.absent(),
                Value<String?> directory = const Value.absent(),
                Value<String?> baseName = const Value.absent(),
                Value<String?> stackKey = const Value.absent(),
                Value<int?> stackTileId = const Value.absent(),
              }) => EntriesTableCompanion(
                id: id,
                contentId: contentId,
                uri: uri,
                path: path,
                mimeType: mimeType,
                width: width,
                height: height,
                rotationDegrees: rotationDegrees,
                sizeBytes: sizeBytes,
                title: title,
                dateAddedSecs: dateAddedSecs,
                dateModifiedMillis: dateModifiedMillis,
                sourceDateTakenMillis: sourceDateTakenMillis,
                durationMillis: durationMillis,
                trashed: trashed,
                origin: origin,
                directory: directory,
                baseName: baseName,
                stackKey: stackKey,
                stackTileId: stackTileId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> contentId = const Value.absent(),
                Value<String?> uri = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> rotationDegrees = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<int?> dateAddedSecs = const Value.absent(),
                Value<int?> dateModifiedMillis = const Value.absent(),
                Value<int?> sourceDateTakenMillis = const Value.absent(),
                Value<int?> durationMillis = const Value.absent(),
                Value<int?> trashed = const Value.absent(),
                Value<int?> origin = const Value.absent(),
                Value<String?> directory = const Value.absent(),
                Value<String?> baseName = const Value.absent(),
                Value<String?> stackKey = const Value.absent(),
                Value<int?> stackTileId = const Value.absent(),
              }) => EntriesTableCompanion.insert(
                id: id,
                contentId: contentId,
                uri: uri,
                path: path,
                mimeType: mimeType,
                width: width,
                height: height,
                rotationDegrees: rotationDegrees,
                sizeBytes: sizeBytes,
                title: title,
                dateAddedSecs: dateAddedSecs,
                dateModifiedMillis: dateModifiedMillis,
                sourceDateTakenMillis: sourceDateTakenMillis,
                durationMillis: durationMillis,
                trashed: trashed,
                origin: origin,
                directory: directory,
                baseName: baseName,
                stackKey: stackKey,
                stackTileId: stackTileId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EntriesTableTable, EntriesTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $EntriesTableTable,
                    EntriesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EntriesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntriesTableTable,
      EntriesTableData,
      $$EntriesTableTableFilterComposer,
      $$EntriesTableTableOrderingComposer,
      $$EntriesTableTableAnnotationComposer,
      $$EntriesTableTableCreateCompanionBuilder,
      $$EntriesTableTableUpdateCompanionBuilder,
      (
        EntriesTableData,
        BaseReferences<_$AppDatabase, $EntriesTableTable, EntriesTableData>,
      ),
      EntriesTableData,
      PrefetchHooks Function()
    >;
typedef $$DateTakenTableTableCreateCompanionBuilder =
    DateTakenTableCompanion Function({
      Value<int> id,
      Value<int?> dateMillis,
      Value<int?> timeZoneOffsetMinutes,
    });
typedef $$DateTakenTableTableUpdateCompanionBuilder =
    DateTakenTableCompanion Function({
      Value<int> id,
      Value<int?> dateMillis,
      Value<int?> timeZoneOffsetMinutes,
    });

class $$DateTakenTableTableFilterComposer
    extends Composer<_$AppDatabase, $DateTakenTableTable> {
  $$DateTakenTableTableFilterComposer({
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

  ColumnFilters<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeZoneOffsetMinutes => $composableBuilder(
    column: $table.timeZoneOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DateTakenTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DateTakenTableTable> {
  $$DateTakenTableTableOrderingComposer({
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

  ColumnOrderings<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeZoneOffsetMinutes => $composableBuilder(
    column: $table.timeZoneOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DateTakenTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DateTakenTableTable> {
  $$DateTakenTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get timeZoneOffsetMinutes => $composableBuilder(
    column: $table.timeZoneOffsetMinutes,
    builder: (column) => column,
  );
}

class $$DateTakenTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DateTakenTableTable,
          DateTakenTableData,
          $$DateTakenTableTableFilterComposer,
          $$DateTakenTableTableOrderingComposer,
          $$DateTakenTableTableAnnotationComposer,
          $$DateTakenTableTableCreateCompanionBuilder,
          $$DateTakenTableTableUpdateCompanionBuilder,
          (
            DateTakenTableData,
            BaseReferences<
              _$AppDatabase,
              $DateTakenTableTable,
              DateTakenTableData
            >,
          ),
          DateTakenTableData,
          PrefetchHooks Function()
        > {
  $$DateTakenTableTableTableManager(
    _$AppDatabase db,
    $DateTakenTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DateTakenTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DateTakenTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DateTakenTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> dateMillis = const Value.absent(),
                Value<int?> timeZoneOffsetMinutes = const Value.absent(),
              }) => DateTakenTableCompanion(
                id: id,
                dateMillis: dateMillis,
                timeZoneOffsetMinutes: timeZoneOffsetMinutes,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> dateMillis = const Value.absent(),
                Value<int?> timeZoneOffsetMinutes = const Value.absent(),
              }) => DateTakenTableCompanion.insert(
                id: id,
                dateMillis: dateMillis,
                timeZoneOffsetMinutes: timeZoneOffsetMinutes,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DateTakenTableTable, DateTakenTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DateTakenTableTable,
                    DateTakenTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DateTakenTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DateTakenTableTable,
      DateTakenTableData,
      $$DateTakenTableTableFilterComposer,
      $$DateTakenTableTableOrderingComposer,
      $$DateTakenTableTableAnnotationComposer,
      $$DateTakenTableTableCreateCompanionBuilder,
      $$DateTakenTableTableUpdateCompanionBuilder,
      (
        DateTakenTableData,
        BaseReferences<_$AppDatabase, $DateTakenTableTable, DateTakenTableData>,
      ),
      DateTakenTableData,
      PrefetchHooks Function()
    >;
typedef $$MetadataTableTableCreateCompanionBuilder =
    MetadataTableCompanion Function({
      Value<int> id,
      Value<String?> mimeType,
      Value<int?> dateMillis,
      Value<int?> timeZoneOffsetMinutes,
      Value<int?> flags,
      Value<int?> rotationDegrees,
      Value<String?> xmpSubjects,
      Value<String?> xmpTitle,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<int?> rating,
    });
typedef $$MetadataTableTableUpdateCompanionBuilder =
    MetadataTableCompanion Function({
      Value<int> id,
      Value<String?> mimeType,
      Value<int?> dateMillis,
      Value<int?> timeZoneOffsetMinutes,
      Value<int?> flags,
      Value<int?> rotationDegrees,
      Value<String?> xmpSubjects,
      Value<String?> xmpTitle,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<int?> rating,
    });

class $$MetadataTableTableFilterComposer
    extends Composer<_$AppDatabase, $MetadataTableTable> {
  $$MetadataTableTableFilterComposer({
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

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeZoneOffsetMinutes => $composableBuilder(
    column: $table.timeZoneOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get flags => $composableBuilder(
    column: $table.flags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rotationDegrees => $composableBuilder(
    column: $table.rotationDegrees,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get xmpSubjects => $composableBuilder(
    column: $table.xmpSubjects,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get xmpTitle => $composableBuilder(
    column: $table.xmpTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetadataTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MetadataTableTable> {
  $$MetadataTableTableOrderingComposer({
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

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeZoneOffsetMinutes => $composableBuilder(
    column: $table.timeZoneOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get flags => $composableBuilder(
    column: $table.flags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rotationDegrees => $composableBuilder(
    column: $table.rotationDegrees,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get xmpSubjects => $composableBuilder(
    column: $table.xmpSubjects,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get xmpTitle => $composableBuilder(
    column: $table.xmpTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetadataTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MetadataTableTable> {
  $$MetadataTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => column,
  );

  GeneratedColumn<int> get timeZoneOffsetMinutes => $composableBuilder(
    column: $table.timeZoneOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get flags =>
      $composableBuilder(column: $table.flags, builder: (column) => column);

  GeneratedColumn<int> get rotationDegrees => $composableBuilder(
    column: $table.rotationDegrees,
    builder: (column) => column,
  );

  GeneratedColumn<String> get xmpSubjects => $composableBuilder(
    column: $table.xmpSubjects,
    builder: (column) => column,
  );

  GeneratedColumn<String> get xmpTitle =>
      $composableBuilder(column: $table.xmpTitle, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);
}

class $$MetadataTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MetadataTableTable,
          MetadataTableData,
          $$MetadataTableTableFilterComposer,
          $$MetadataTableTableOrderingComposer,
          $$MetadataTableTableAnnotationComposer,
          $$MetadataTableTableCreateCompanionBuilder,
          $$MetadataTableTableUpdateCompanionBuilder,
          (
            MetadataTableData,
            BaseReferences<
              _$AppDatabase,
              $MetadataTableTable,
              MetadataTableData
            >,
          ),
          MetadataTableData,
          PrefetchHooks Function()
        > {
  $$MetadataTableTableTableManager(_$AppDatabase db, $MetadataTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetadataTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetadataTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetadataTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<int?> dateMillis = const Value.absent(),
                Value<int?> timeZoneOffsetMinutes = const Value.absent(),
                Value<int?> flags = const Value.absent(),
                Value<int?> rotationDegrees = const Value.absent(),
                Value<String?> xmpSubjects = const Value.absent(),
                Value<String?> xmpTitle = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<int?> rating = const Value.absent(),
              }) => MetadataTableCompanion(
                id: id,
                mimeType: mimeType,
                dateMillis: dateMillis,
                timeZoneOffsetMinutes: timeZoneOffsetMinutes,
                flags: flags,
                rotationDegrees: rotationDegrees,
                xmpSubjects: xmpSubjects,
                xmpTitle: xmpTitle,
                latitude: latitude,
                longitude: longitude,
                rating: rating,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<int?> dateMillis = const Value.absent(),
                Value<int?> timeZoneOffsetMinutes = const Value.absent(),
                Value<int?> flags = const Value.absent(),
                Value<int?> rotationDegrees = const Value.absent(),
                Value<String?> xmpSubjects = const Value.absent(),
                Value<String?> xmpTitle = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<int?> rating = const Value.absent(),
              }) => MetadataTableCompanion.insert(
                id: id,
                mimeType: mimeType,
                dateMillis: dateMillis,
                timeZoneOffsetMinutes: timeZoneOffsetMinutes,
                flags: flags,
                rotationDegrees: rotationDegrees,
                xmpSubjects: xmpSubjects,
                xmpTitle: xmpTitle,
                latitude: latitude,
                longitude: longitude,
                rating: rating,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetadataTableTable, MetadataTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MetadataTableTable,
                    MetadataTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetadataTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MetadataTableTable,
      MetadataTableData,
      $$MetadataTableTableFilterComposer,
      $$MetadataTableTableOrderingComposer,
      $$MetadataTableTableAnnotationComposer,
      $$MetadataTableTableCreateCompanionBuilder,
      $$MetadataTableTableUpdateCompanionBuilder,
      (
        MetadataTableData,
        BaseReferences<_$AppDatabase, $MetadataTableTable, MetadataTableData>,
      ),
      MetadataTableData,
      PrefetchHooks Function()
    >;
typedef $$AddressesTableTableCreateCompanionBuilder =
    AddressesTableCompanion Function({
      Value<int> id,
      Value<String?> addressLine,
      Value<String?> countryCode,
      Value<String?> countryName,
      Value<String?> adminArea,
      Value<String?> locality,
    });
typedef $$AddressesTableTableUpdateCompanionBuilder =
    AddressesTableCompanion Function({
      Value<int> id,
      Value<String?> addressLine,
      Value<String?> countryCode,
      Value<String?> countryName,
      Value<String?> adminArea,
      Value<String?> locality,
    });

class $$AddressesTableTableFilterComposer
    extends Composer<_$AppDatabase, $AddressesTableTable> {
  $$AddressesTableTableFilterComposer({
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

  ColumnFilters<String> get addressLine => $composableBuilder(
    column: $table.addressLine,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryName => $composableBuilder(
    column: $table.countryName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adminArea => $composableBuilder(
    column: $table.adminArea,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locality => $composableBuilder(
    column: $table.locality,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AddressesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AddressesTableTable> {
  $$AddressesTableTableOrderingComposer({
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

  ColumnOrderings<String> get addressLine => $composableBuilder(
    column: $table.addressLine,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryName => $composableBuilder(
    column: $table.countryName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adminArea => $composableBuilder(
    column: $table.adminArea,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locality => $composableBuilder(
    column: $table.locality,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AddressesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AddressesTableTable> {
  $$AddressesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get addressLine => $composableBuilder(
    column: $table.addressLine,
    builder: (column) => column,
  );

  GeneratedColumn<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get countryName => $composableBuilder(
    column: $table.countryName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get adminArea =>
      $composableBuilder(column: $table.adminArea, builder: (column) => column);

  GeneratedColumn<String> get locality =>
      $composableBuilder(column: $table.locality, builder: (column) => column);
}

class $$AddressesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AddressesTableTable,
          AddressesTableData,
          $$AddressesTableTableFilterComposer,
          $$AddressesTableTableOrderingComposer,
          $$AddressesTableTableAnnotationComposer,
          $$AddressesTableTableCreateCompanionBuilder,
          $$AddressesTableTableUpdateCompanionBuilder,
          (
            AddressesTableData,
            BaseReferences<
              _$AppDatabase,
              $AddressesTableTable,
              AddressesTableData
            >,
          ),
          AddressesTableData,
          PrefetchHooks Function()
        > {
  $$AddressesTableTableTableManager(
    _$AppDatabase db,
    $AddressesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AddressesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AddressesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AddressesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> addressLine = const Value.absent(),
                Value<String?> countryCode = const Value.absent(),
                Value<String?> countryName = const Value.absent(),
                Value<String?> adminArea = const Value.absent(),
                Value<String?> locality = const Value.absent(),
              }) => AddressesTableCompanion(
                id: id,
                addressLine: addressLine,
                countryCode: countryCode,
                countryName: countryName,
                adminArea: adminArea,
                locality: locality,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> addressLine = const Value.absent(),
                Value<String?> countryCode = const Value.absent(),
                Value<String?> countryName = const Value.absent(),
                Value<String?> adminArea = const Value.absent(),
                Value<String?> locality = const Value.absent(),
              }) => AddressesTableCompanion.insert(
                id: id,
                addressLine: addressLine,
                countryCode: countryCode,
                countryName: countryName,
                adminArea: adminArea,
                locality: locality,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AddressesTableTable, AddressesTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AddressesTableTable,
                    AddressesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AddressesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AddressesTableTable,
      AddressesTableData,
      $$AddressesTableTableFilterComposer,
      $$AddressesTableTableOrderingComposer,
      $$AddressesTableTableAnnotationComposer,
      $$AddressesTableTableCreateCompanionBuilder,
      $$AddressesTableTableUpdateCompanionBuilder,
      (
        AddressesTableData,
        BaseReferences<_$AppDatabase, $AddressesTableTable, AddressesTableData>,
      ),
      AddressesTableData,
      PrefetchHooks Function()
    >;
typedef $$FavouritesTableTableCreateCompanionBuilder =
    FavouritesTableCompanion Function({Value<int> id});
typedef $$FavouritesTableTableUpdateCompanionBuilder =
    FavouritesTableCompanion Function({Value<int> id});

class $$FavouritesTableTableFilterComposer
    extends Composer<_$AppDatabase, $FavouritesTableTable> {
  $$FavouritesTableTableFilterComposer({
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
}

class $$FavouritesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FavouritesTableTable> {
  $$FavouritesTableTableOrderingComposer({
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
}

class $$FavouritesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FavouritesTableTable> {
  $$FavouritesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);
}

class $$FavouritesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FavouritesTableTable,
          FavouritesTableData,
          $$FavouritesTableTableFilterComposer,
          $$FavouritesTableTableOrderingComposer,
          $$FavouritesTableTableAnnotationComposer,
          $$FavouritesTableTableCreateCompanionBuilder,
          $$FavouritesTableTableUpdateCompanionBuilder,
          (
            FavouritesTableData,
            BaseReferences<
              _$AppDatabase,
              $FavouritesTableTable,
              FavouritesTableData
            >,
          ),
          FavouritesTableData,
          PrefetchHooks Function()
        > {
  $$FavouritesTableTableTableManager(
    _$AppDatabase db,
    $FavouritesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FavouritesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FavouritesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FavouritesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({Value<int> id = const Value.absent()}) =>
              FavouritesTableCompanion(id: id),
          createCompanionCallback: ({Value<int> id = const Value.absent()}) =>
              FavouritesTableCompanion.insert(id: id),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FavouritesTableTable, FavouritesTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $FavouritesTableTable,
                    FavouritesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FavouritesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FavouritesTableTable,
      FavouritesTableData,
      $$FavouritesTableTableFilterComposer,
      $$FavouritesTableTableOrderingComposer,
      $$FavouritesTableTableAnnotationComposer,
      $$FavouritesTableTableCreateCompanionBuilder,
      $$FavouritesTableTableUpdateCompanionBuilder,
      (
        FavouritesTableData,
        BaseReferences<
          _$AppDatabase,
          $FavouritesTableTable,
          FavouritesTableData
        >,
      ),
      FavouritesTableData,
      PrefetchHooks Function()
    >;
typedef $$CoversTableTableCreateCompanionBuilder =
    CoversTableCompanion Function({
      required String filter,
      Value<int?> entryId,
      Value<String?> packageName,
      Value<String?> color,
      Value<int> rowid,
    });
typedef $$CoversTableTableUpdateCompanionBuilder =
    CoversTableCompanion Function({
      Value<String> filter,
      Value<int?> entryId,
      Value<String?> packageName,
      Value<String?> color,
      Value<int> rowid,
    });

class $$CoversTableTableFilterComposer
    extends Composer<_$AppDatabase, $CoversTableTable> {
  $$CoversTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get filter => $composableBuilder(
    column: $table.filter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CoversTableTableOrderingComposer
    extends Composer<_$AppDatabase, $CoversTableTable> {
  $$CoversTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get filter => $composableBuilder(
    column: $table.filter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CoversTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $CoversTableTable> {
  $$CoversTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get filter =>
      $composableBuilder(column: $table.filter, builder: (column) => column);

  GeneratedColumn<int> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);
}

class $$CoversTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CoversTableTable,
          CoversTableData,
          $$CoversTableTableFilterComposer,
          $$CoversTableTableOrderingComposer,
          $$CoversTableTableAnnotationComposer,
          $$CoversTableTableCreateCompanionBuilder,
          $$CoversTableTableUpdateCompanionBuilder,
          (
            CoversTableData,
            BaseReferences<_$AppDatabase, $CoversTableTable, CoversTableData>,
          ),
          CoversTableData,
          PrefetchHooks Function()
        > {
  $$CoversTableTableTableManager(_$AppDatabase db, $CoversTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CoversTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CoversTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CoversTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> filter = const Value.absent(),
                Value<int?> entryId = const Value.absent(),
                Value<String?> packageName = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CoversTableCompanion(
                filter: filter,
                entryId: entryId,
                packageName: packageName,
                color: color,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String filter,
                Value<int?> entryId = const Value.absent(),
                Value<String?> packageName = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CoversTableCompanion.insert(
                filter: filter,
                entryId: entryId,
                packageName: packageName,
                color: color,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CoversTableTable, CoversTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CoversTableTable,
                    CoversTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CoversTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CoversTableTable,
      CoversTableData,
      $$CoversTableTableFilterComposer,
      $$CoversTableTableOrderingComposer,
      $$CoversTableTableAnnotationComposer,
      $$CoversTableTableCreateCompanionBuilder,
      $$CoversTableTableUpdateCompanionBuilder,
      (
        CoversTableData,
        BaseReferences<_$AppDatabase, $CoversTableTable, CoversTableData>,
      ),
      CoversTableData,
      PrefetchHooks Function()
    >;
typedef $$DynamicAlbumsTableTableCreateCompanionBuilder =
    DynamicAlbumsTableCompanion Function({
      required String name,
      Value<String?> filter,
      Value<int> rowid,
    });
typedef $$DynamicAlbumsTableTableUpdateCompanionBuilder =
    DynamicAlbumsTableCompanion Function({
      Value<String> name,
      Value<String?> filter,
      Value<int> rowid,
    });

class $$DynamicAlbumsTableTableFilterComposer
    extends Composer<_$AppDatabase, $DynamicAlbumsTableTable> {
  $$DynamicAlbumsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filter => $composableBuilder(
    column: $table.filter,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DynamicAlbumsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DynamicAlbumsTableTable> {
  $$DynamicAlbumsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filter => $composableBuilder(
    column: $table.filter,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DynamicAlbumsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DynamicAlbumsTableTable> {
  $$DynamicAlbumsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get filter =>
      $composableBuilder(column: $table.filter, builder: (column) => column);
}

class $$DynamicAlbumsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DynamicAlbumsTableTable,
          DynamicAlbumsTableData,
          $$DynamicAlbumsTableTableFilterComposer,
          $$DynamicAlbumsTableTableOrderingComposer,
          $$DynamicAlbumsTableTableAnnotationComposer,
          $$DynamicAlbumsTableTableCreateCompanionBuilder,
          $$DynamicAlbumsTableTableUpdateCompanionBuilder,
          (
            DynamicAlbumsTableData,
            BaseReferences<
              _$AppDatabase,
              $DynamicAlbumsTableTable,
              DynamicAlbumsTableData
            >,
          ),
          DynamicAlbumsTableData,
          PrefetchHooks Function()
        > {
  $$DynamicAlbumsTableTableTableManager(
    _$AppDatabase db,
    $DynamicAlbumsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DynamicAlbumsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DynamicAlbumsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DynamicAlbumsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> name = const Value.absent(),
                Value<String?> filter = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DynamicAlbumsTableCompanion(
                name: name,
                filter: filter,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String name,
                Value<String?> filter = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DynamicAlbumsTableCompanion.insert(
                name: name,
                filter: filter,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DynamicAlbumsTableTable, DynamicAlbumsTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $DynamicAlbumsTableTable,
                    DynamicAlbumsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DynamicAlbumsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DynamicAlbumsTableTable,
      DynamicAlbumsTableData,
      $$DynamicAlbumsTableTableFilterComposer,
      $$DynamicAlbumsTableTableOrderingComposer,
      $$DynamicAlbumsTableTableAnnotationComposer,
      $$DynamicAlbumsTableTableCreateCompanionBuilder,
      $$DynamicAlbumsTableTableUpdateCompanionBuilder,
      (
        DynamicAlbumsTableData,
        BaseReferences<
          _$AppDatabase,
          $DynamicAlbumsTableTable,
          DynamicAlbumsTableData
        >,
      ),
      DynamicAlbumsTableData,
      PrefetchHooks Function()
    >;
typedef $$VaultsTableTableCreateCompanionBuilder =
    VaultsTableCompanion Function({
      required String name,
      Value<int?> autoLock,
      Value<int?> useBin,
      Value<String?> lockType,
      Value<int> rowid,
    });
typedef $$VaultsTableTableUpdateCompanionBuilder =
    VaultsTableCompanion Function({
      Value<String> name,
      Value<int?> autoLock,
      Value<int?> useBin,
      Value<String?> lockType,
      Value<int> rowid,
    });

class $$VaultsTableTableFilterComposer
    extends Composer<_$AppDatabase, $VaultsTableTable> {
  $$VaultsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get autoLock => $composableBuilder(
    column: $table.autoLock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get useBin => $composableBuilder(
    column: $table.useBin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lockType => $composableBuilder(
    column: $table.lockType,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VaultsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $VaultsTableTable> {
  $$VaultsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get autoLock => $composableBuilder(
    column: $table.autoLock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get useBin => $composableBuilder(
    column: $table.useBin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lockType => $composableBuilder(
    column: $table.lockType,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VaultsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $VaultsTableTable> {
  $$VaultsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get autoLock =>
      $composableBuilder(column: $table.autoLock, builder: (column) => column);

  GeneratedColumn<int> get useBin =>
      $composableBuilder(column: $table.useBin, builder: (column) => column);

  GeneratedColumn<String> get lockType =>
      $composableBuilder(column: $table.lockType, builder: (column) => column);
}

class $$VaultsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VaultsTableTable,
          VaultsTableData,
          $$VaultsTableTableFilterComposer,
          $$VaultsTableTableOrderingComposer,
          $$VaultsTableTableAnnotationComposer,
          $$VaultsTableTableCreateCompanionBuilder,
          $$VaultsTableTableUpdateCompanionBuilder,
          (
            VaultsTableData,
            BaseReferences<_$AppDatabase, $VaultsTableTable, VaultsTableData>,
          ),
          VaultsTableData,
          PrefetchHooks Function()
        > {
  $$VaultsTableTableTableManager(_$AppDatabase db, $VaultsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> name = const Value.absent(),
                Value<int?> autoLock = const Value.absent(),
                Value<int?> useBin = const Value.absent(),
                Value<String?> lockType = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultsTableCompanion(
                name: name,
                autoLock: autoLock,
                useBin: useBin,
                lockType: lockType,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String name,
                Value<int?> autoLock = const Value.absent(),
                Value<int?> useBin = const Value.absent(),
                Value<String?> lockType = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultsTableCompanion.insert(
                name: name,
                autoLock: autoLock,
                useBin: useBin,
                lockType: lockType,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VaultsTableTable, VaultsTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $VaultsTableTable,
                    VaultsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VaultsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VaultsTableTable,
      VaultsTableData,
      $$VaultsTableTableFilterComposer,
      $$VaultsTableTableOrderingComposer,
      $$VaultsTableTableAnnotationComposer,
      $$VaultsTableTableCreateCompanionBuilder,
      $$VaultsTableTableUpdateCompanionBuilder,
      (
        VaultsTableData,
        BaseReferences<_$AppDatabase, $VaultsTableTable, VaultsTableData>,
      ),
      VaultsTableData,
      PrefetchHooks Function()
    >;
typedef $$TrashTableTableCreateCompanionBuilder = TrashTableCompanion Function({
  Value<int> id,
  Value<String?> path,
  Value<int?> dateMillis,
});
typedef $$TrashTableTableUpdateCompanionBuilder = TrashTableCompanion Function({
  Value<int> id,
  Value<String?> path,
  Value<int?> dateMillis,
});

class $$TrashTableTableFilterComposer
    extends Composer<_$AppDatabase, $TrashTableTable> {
  $$TrashTableTableFilterComposer({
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

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrashTableTableOrderingComposer
    extends Composer<_$AppDatabase, $TrashTableTable> {
  $$TrashTableTableOrderingComposer({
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

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrashTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrashTableTable> {
  $$TrashTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get dateMillis => $composableBuilder(
    column: $table.dateMillis,
    builder: (column) => column,
  );
}

class $$TrashTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrashTableTable,
          TrashTableData,
          $$TrashTableTableFilterComposer,
          $$TrashTableTableOrderingComposer,
          $$TrashTableTableAnnotationComposer,
          $$TrashTableTableCreateCompanionBuilder,
          $$TrashTableTableUpdateCompanionBuilder,
          (
            TrashTableData,
            BaseReferences<_$AppDatabase, $TrashTableTable, TrashTableData>,
          ),
          TrashTableData,
          PrefetchHooks Function()
        > {
  $$TrashTableTableTableManager(_$AppDatabase db, $TrashTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrashTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrashTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrashTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> path = const Value.absent(),
            Value<int?> dateMillis = const Value.absent(),
          }) => TrashTableCompanion(id: id, path: path, dateMillis: dateMillis),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<int?> dateMillis = const Value.absent(),
              }) => TrashTableCompanion.insert(
                id: id,
                path: path,
                dateMillis: dateMillis,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrashTableTable, TrashTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $TrashTableTable,
                    TrashTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrashTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrashTableTable,
      TrashTableData,
      $$TrashTableTableFilterComposer,
      $$TrashTableTableOrderingComposer,
      $$TrashTableTableAnnotationComposer,
      $$TrashTableTableCreateCompanionBuilder,
      $$TrashTableTableUpdateCompanionBuilder,
      (
        TrashTableData,
        BaseReferences<_$AppDatabase, $TrashTableTable, TrashTableData>,
      ),
      TrashTableData,
      PrefetchHooks Function()
    >;
typedef $$VideoPlaybackTableTableCreateCompanionBuilder =
    VideoPlaybackTableCompanion Function({
      Value<int> id,
      Value<int?> resumeTimeMillis,
    });
typedef $$VideoPlaybackTableTableUpdateCompanionBuilder =
    VideoPlaybackTableCompanion Function({
      Value<int> id,
      Value<int?> resumeTimeMillis,
    });

class $$VideoPlaybackTableTableFilterComposer
    extends Composer<_$AppDatabase, $VideoPlaybackTableTable> {
  $$VideoPlaybackTableTableFilterComposer({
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

  ColumnFilters<int> get resumeTimeMillis => $composableBuilder(
    column: $table.resumeTimeMillis,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VideoPlaybackTableTableOrderingComposer
    extends Composer<_$AppDatabase, $VideoPlaybackTableTable> {
  $$VideoPlaybackTableTableOrderingComposer({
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

  ColumnOrderings<int> get resumeTimeMillis => $composableBuilder(
    column: $table.resumeTimeMillis,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VideoPlaybackTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $VideoPlaybackTableTable> {
  $$VideoPlaybackTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get resumeTimeMillis => $composableBuilder(
    column: $table.resumeTimeMillis,
    builder: (column) => column,
  );
}

class $$VideoPlaybackTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VideoPlaybackTableTable,
          VideoPlaybackTableData,
          $$VideoPlaybackTableTableFilterComposer,
          $$VideoPlaybackTableTableOrderingComposer,
          $$VideoPlaybackTableTableAnnotationComposer,
          $$VideoPlaybackTableTableCreateCompanionBuilder,
          $$VideoPlaybackTableTableUpdateCompanionBuilder,
          (
            VideoPlaybackTableData,
            BaseReferences<
              _$AppDatabase,
              $VideoPlaybackTableTable,
              VideoPlaybackTableData
            >,
          ),
          VideoPlaybackTableData,
          PrefetchHooks Function()
        > {
  $$VideoPlaybackTableTableTableManager(
    _$AppDatabase db,
    $VideoPlaybackTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VideoPlaybackTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VideoPlaybackTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VideoPlaybackTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> resumeTimeMillis = const Value.absent(),
              }) => VideoPlaybackTableCompanion(
                id: id,
                resumeTimeMillis: resumeTimeMillis,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> resumeTimeMillis = const Value.absent(),
              }) => VideoPlaybackTableCompanion.insert(
                id: id,
                resumeTimeMillis: resumeTimeMillis,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VideoPlaybackTableTable, VideoPlaybackTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $VideoPlaybackTableTable,
                    VideoPlaybackTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VideoPlaybackTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VideoPlaybackTableTable,
      VideoPlaybackTableData,
      $$VideoPlaybackTableTableFilterComposer,
      $$VideoPlaybackTableTableOrderingComposer,
      $$VideoPlaybackTableTableAnnotationComposer,
      $$VideoPlaybackTableTableCreateCompanionBuilder,
      $$VideoPlaybackTableTableUpdateCompanionBuilder,
      (
        VideoPlaybackTableData,
        BaseReferences<
          _$AppDatabase,
          $VideoPlaybackTableTable,
          VideoPlaybackTableData
        >,
      ),
      VideoPlaybackTableData,
      PrefetchHooks Function()
    >;
typedef $$DebugTableTableCreateCompanionBuilder = DebugTableCompanion Function({
  Value<int> id,
  Value<String?> message,
});
typedef $$DebugTableTableUpdateCompanionBuilder = DebugTableCompanion Function({
  Value<int> id,
  Value<String?> message,
});

class $$DebugTableTableFilterComposer
    extends Composer<_$AppDatabase, $DebugTableTable> {
  $$DebugTableTableFilterComposer({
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

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DebugTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DebugTableTable> {
  $$DebugTableTableOrderingComposer({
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

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DebugTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DebugTableTable> {
  $$DebugTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);
}

class $$DebugTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DebugTableTable,
          DebugTableData,
          $$DebugTableTableFilterComposer,
          $$DebugTableTableOrderingComposer,
          $$DebugTableTableAnnotationComposer,
          $$DebugTableTableCreateCompanionBuilder,
          $$DebugTableTableUpdateCompanionBuilder,
          (
            DebugTableData,
            BaseReferences<_$AppDatabase, $DebugTableTable, DebugTableData>,
          ),
          DebugTableData,
          PrefetchHooks Function()
        > {
  $$DebugTableTableTableManager(_$AppDatabase db, $DebugTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DebugTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DebugTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DebugTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> message = const Value.absent(),
          }) => DebugTableCompanion(id: id, message: message),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> message = const Value.absent(),
          }) => DebugTableCompanion.insert(id: id, message: message),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DebugTableTable, DebugTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DebugTableTable,
                    DebugTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DebugTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DebugTableTable,
      DebugTableData,
      $$DebugTableTableFilterComposer,
      $$DebugTableTableOrderingComposer,
      $$DebugTableTableAnnotationComposer,
      $$DebugTableTableCreateCompanionBuilder,
      $$DebugTableTableUpdateCompanionBuilder,
      (
        DebugTableData,
        BaseReferences<_$AppDatabase, $DebugTableTable, DebugTableData>,
      ),
      DebugTableData,
      PrefetchHooks Function()
    >;
typedef $$AppMetaTableTableCreateCompanionBuilder =
    AppMetaTableCompanion Function({
      required String key,
      Value<String?> value,
      Value<int> rowid,
    });
typedef $$AppMetaTableTableUpdateCompanionBuilder =
    AppMetaTableCompanion Function({
      Value<String> key,
      Value<String?> value,
      Value<int> rowid,
    });

class $$AppMetaTableTableFilterComposer
    extends Composer<_$AppDatabase, $AppMetaTableTable> {
  $$AppMetaTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppMetaTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AppMetaTableTable> {
  $$AppMetaTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppMetaTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppMetaTableTable> {
  $$AppMetaTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppMetaTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppMetaTableTable,
          AppMetaTableData,
          $$AppMetaTableTableFilterComposer,
          $$AppMetaTableTableOrderingComposer,
          $$AppMetaTableTableAnnotationComposer,
          $$AppMetaTableTableCreateCompanionBuilder,
          $$AppMetaTableTableUpdateCompanionBuilder,
          (
            AppMetaTableData,
            BaseReferences<_$AppDatabase, $AppMetaTableTable, AppMetaTableData>,
          ),
          AppMetaTableData,
          PrefetchHooks Function()
        > {
  $$AppMetaTableTableTableManager(_$AppDatabase db, $AppMetaTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppMetaTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppMetaTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppMetaTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String?> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppMetaTableCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                Value<String?> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppMetaTableCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppMetaTableTable, AppMetaTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppMetaTableTable,
                    AppMetaTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppMetaTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppMetaTableTable,
      AppMetaTableData,
      $$AppMetaTableTableFilterComposer,
      $$AppMetaTableTableOrderingComposer,
      $$AppMetaTableTableAnnotationComposer,
      $$AppMetaTableTableCreateCompanionBuilder,
      $$AppMetaTableTableUpdateCompanionBuilder,
      (
        AppMetaTableData,
        BaseReferences<_$AppDatabase, $AppMetaTableTable, AppMetaTableData>,
      ),
      AppMetaTableData,
      PrefetchHooks Function()
    >;
typedef $$SettingsValuesTableTableCreateCompanionBuilder =
    SettingsValuesTableCompanion Function({
      required String key,
      required String type,
      required String value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$SettingsValuesTableTableUpdateCompanionBuilder =
    SettingsValuesTableCompanion Function({
      Value<String> key,
      Value<String> type,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SettingsValuesTableTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsValuesTableTable> {
  $$SettingsValuesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsValuesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsValuesTableTable> {
  $$SettingsValuesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsValuesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsValuesTableTable> {
  $$SettingsValuesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SettingsValuesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsValuesTableTable,
          SettingsValuesTableData,
          $$SettingsValuesTableTableFilterComposer,
          $$SettingsValuesTableTableOrderingComposer,
          $$SettingsValuesTableTableAnnotationComposer,
          $$SettingsValuesTableTableCreateCompanionBuilder,
          $$SettingsValuesTableTableUpdateCompanionBuilder,
          (
            SettingsValuesTableData,
            BaseReferences<
              _$AppDatabase,
              $SettingsValuesTableTable,
              SettingsValuesTableData
            >,
          ),
          SettingsValuesTableData,
          PrefetchHooks Function()
        > {
  $$SettingsValuesTableTableTableManager(
    _$AppDatabase db,
    $SettingsValuesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsValuesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsValuesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SettingsValuesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsValuesTableCompanion(
                key: key,
                type: type,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String type,
                required String value,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsValuesTableCompanion.insert(
                key: key,
                type: type,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $SettingsValuesTableTable,
                    SettingsValuesTableData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SettingsValuesTableTable,
                    SettingsValuesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsValuesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsValuesTableTable,
      SettingsValuesTableData,
      $$SettingsValuesTableTableFilterComposer,
      $$SettingsValuesTableTableOrderingComposer,
      $$SettingsValuesTableTableAnnotationComposer,
      $$SettingsValuesTableTableCreateCompanionBuilder,
      $$SettingsValuesTableTableUpdateCompanionBuilder,
      (
        SettingsValuesTableData,
        BaseReferences<
          _$AppDatabase,
          $SettingsValuesTableTable,
          SettingsValuesTableData
        >,
      ),
      SettingsValuesTableData,
      PrefetchHooks Function()
    >;
typedef $$VisibleRangePresetRowsTableCreateCompanionBuilder =
    VisibleRangePresetRowsCompanion Function({
      required String id,
      required String name,
      Value<String> description,
      Value<String> filters,
      Value<bool> builtin,
      Value<int> position,
      Value<int> rowid,
    });
typedef $$VisibleRangePresetRowsTableUpdateCompanionBuilder =
    VisibleRangePresetRowsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> description,
      Value<String> filters,
      Value<bool> builtin,
      Value<int> position,
      Value<int> rowid,
    });

class $$VisibleRangePresetRowsTableFilterComposer
    extends Composer<_$AppDatabase, $VisibleRangePresetRowsTable> {
  $$VisibleRangePresetRowsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filters => $composableBuilder(
    column: $table.filters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get builtin => $composableBuilder(
    column: $table.builtin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VisibleRangePresetRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $VisibleRangePresetRowsTable> {
  $$VisibleRangePresetRowsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filters => $composableBuilder(
    column: $table.filters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get builtin => $composableBuilder(
    column: $table.builtin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VisibleRangePresetRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VisibleRangePresetRowsTable> {
  $$VisibleRangePresetRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filters =>
      $composableBuilder(column: $table.filters, builder: (column) => column);

  GeneratedColumn<bool> get builtin =>
      $composableBuilder(column: $table.builtin, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$VisibleRangePresetRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VisibleRangePresetRowsTable,
          VisibleRangePresetRow,
          $$VisibleRangePresetRowsTableFilterComposer,
          $$VisibleRangePresetRowsTableOrderingComposer,
          $$VisibleRangePresetRowsTableAnnotationComposer,
          $$VisibleRangePresetRowsTableCreateCompanionBuilder,
          $$VisibleRangePresetRowsTableUpdateCompanionBuilder,
          (
            VisibleRangePresetRow,
            BaseReferences<
              _$AppDatabase,
              $VisibleRangePresetRowsTable,
              VisibleRangePresetRow
            >,
          ),
          VisibleRangePresetRow,
          PrefetchHooks Function()
        > {
  $$VisibleRangePresetRowsTableTableManager(
    _$AppDatabase db,
    $VisibleRangePresetRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VisibleRangePresetRowsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$VisibleRangePresetRowsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$VisibleRangePresetRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> filters = const Value.absent(),
                Value<bool> builtin = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangePresetRowsCompanion(
                id: id,
                name: name,
                description: description,
                filters: filters,
                builtin: builtin,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> description = const Value.absent(),
                Value<String> filters = const Value.absent(),
                Value<bool> builtin = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangePresetRowsCompanion.insert(
                id: id,
                name: name,
                description: description,
                filters: filters,
                builtin: builtin,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $VisibleRangePresetRowsTable,
                    VisibleRangePresetRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $VisibleRangePresetRowsTable,
                    VisibleRangePresetRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VisibleRangePresetRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VisibleRangePresetRowsTable,
      VisibleRangePresetRow,
      $$VisibleRangePresetRowsTableFilterComposer,
      $$VisibleRangePresetRowsTableOrderingComposer,
      $$VisibleRangePresetRowsTableAnnotationComposer,
      $$VisibleRangePresetRowsTableCreateCompanionBuilder,
      $$VisibleRangePresetRowsTableUpdateCompanionBuilder,
      (
        VisibleRangePresetRow,
        BaseReferences<
          _$AppDatabase,
          $VisibleRangePresetRowsTable,
          VisibleRangePresetRow
        >,
      ),
      VisibleRangePresetRow,
      PrefetchHooks Function()
    >;
typedef $$VisibleRangeRowsTableCreateCompanionBuilder =
    VisibleRangeRowsCompanion Function({
      required String id,
      required String scope,
      Value<String> kind,
      required String ownerId,
      Value<String> name,
      Value<int> position,
      Value<String> baseName,
      Value<String> basePresetId,
      Value<String> baseFilters,
      Value<bool> baseActive,
      Value<int> baseSurfaces,
      Value<String> orderMode,
      Value<bool> enabled,
      Value<bool> locked,
      Value<String?> permissions,
      Value<int?> expiresAt,
      Value<bool> transient,
      Value<String?> returnToGroupId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$VisibleRangeRowsTableUpdateCompanionBuilder =
    VisibleRangeRowsCompanion Function({
      Value<String> id,
      Value<String> scope,
      Value<String> kind,
      Value<String> ownerId,
      Value<String> name,
      Value<int> position,
      Value<String> baseName,
      Value<String> basePresetId,
      Value<String> baseFilters,
      Value<bool> baseActive,
      Value<int> baseSurfaces,
      Value<String> orderMode,
      Value<bool> enabled,
      Value<bool> locked,
      Value<String?> permissions,
      Value<int?> expiresAt,
      Value<bool> transient,
      Value<String?> returnToGroupId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$VisibleRangeRowsTableFilterComposer
    extends Composer<_$AppDatabase, $VisibleRangeRowsTable> {
  $$VisibleRangeRowsTableFilterComposer({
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

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseName => $composableBuilder(
    column: $table.baseName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get basePresetId => $composableBuilder(
    column: $table.basePresetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseFilters => $composableBuilder(
    column: $table.baseFilters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get baseActive => $composableBuilder(
    column: $table.baseActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseSurfaces => $composableBuilder(
    column: $table.baseSurfaces,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderMode => $composableBuilder(
    column: $table.orderMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get locked => $composableBuilder(
    column: $table.locked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get permissions => $composableBuilder(
    column: $table.permissions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get transient => $composableBuilder(
    column: $table.transient,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get returnToGroupId => $composableBuilder(
    column: $table.returnToGroupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VisibleRangeRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $VisibleRangeRowsTable> {
  $$VisibleRangeRowsTableOrderingComposer({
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

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseName => $composableBuilder(
    column: $table.baseName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get basePresetId => $composableBuilder(
    column: $table.basePresetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseFilters => $composableBuilder(
    column: $table.baseFilters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get baseActive => $composableBuilder(
    column: $table.baseActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseSurfaces => $composableBuilder(
    column: $table.baseSurfaces,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderMode => $composableBuilder(
    column: $table.orderMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get locked => $composableBuilder(
    column: $table.locked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get permissions => $composableBuilder(
    column: $table.permissions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get transient => $composableBuilder(
    column: $table.transient,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get returnToGroupId => $composableBuilder(
    column: $table.returnToGroupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VisibleRangeRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VisibleRangeRowsTable> {
  $$VisibleRangeRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get baseName =>
      $composableBuilder(column: $table.baseName, builder: (column) => column);

  GeneratedColumn<String> get basePresetId => $composableBuilder(
    column: $table.basePresetId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseFilters => $composableBuilder(
    column: $table.baseFilters,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get baseActive => $composableBuilder(
    column: $table.baseActive,
    builder: (column) => column,
  );

  GeneratedColumn<int> get baseSurfaces => $composableBuilder(
    column: $table.baseSurfaces,
    builder: (column) => column,
  );

  GeneratedColumn<String> get orderMode =>
      $composableBuilder(column: $table.orderMode, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<bool> get locked =>
      $composableBuilder(column: $table.locked, builder: (column) => column);

  GeneratedColumn<String> get permissions => $composableBuilder(
    column: $table.permissions,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<bool> get transient =>
      $composableBuilder(column: $table.transient, builder: (column) => column);

  GeneratedColumn<String> get returnToGroupId => $composableBuilder(
    column: $table.returnToGroupId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$VisibleRangeRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VisibleRangeRowsTable,
          VisibleRangeRow,
          $$VisibleRangeRowsTableFilterComposer,
          $$VisibleRangeRowsTableOrderingComposer,
          $$VisibleRangeRowsTableAnnotationComposer,
          $$VisibleRangeRowsTableCreateCompanionBuilder,
          $$VisibleRangeRowsTableUpdateCompanionBuilder,
          (
            VisibleRangeRow,
            BaseReferences<
              _$AppDatabase,
              $VisibleRangeRowsTable,
              VisibleRangeRow
            >,
          ),
          VisibleRangeRow,
          PrefetchHooks Function()
        > {
  $$VisibleRangeRowsTableTableManager(
    _$AppDatabase db,
    $VisibleRangeRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VisibleRangeRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VisibleRangeRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VisibleRangeRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> baseName = const Value.absent(),
                Value<String> basePresetId = const Value.absent(),
                Value<String> baseFilters = const Value.absent(),
                Value<bool> baseActive = const Value.absent(),
                Value<int> baseSurfaces = const Value.absent(),
                Value<String> orderMode = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<bool> locked = const Value.absent(),
                Value<String?> permissions = const Value.absent(),
                Value<int?> expiresAt = const Value.absent(),
                Value<bool> transient = const Value.absent(),
                Value<String?> returnToGroupId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangeRowsCompanion(
                id: id,
                scope: scope,
                kind: kind,
                ownerId: ownerId,
                name: name,
                position: position,
                baseName: baseName,
                basePresetId: basePresetId,
                baseFilters: baseFilters,
                baseActive: baseActive,
                baseSurfaces: baseSurfaces,
                orderMode: orderMode,
                enabled: enabled,
                locked: locked,
                permissions: permissions,
                expiresAt: expiresAt,
                transient: transient,
                returnToGroupId: returnToGroupId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String scope,
                Value<String> kind = const Value.absent(),
                required String ownerId,
                Value<String> name = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> baseName = const Value.absent(),
                Value<String> basePresetId = const Value.absent(),
                Value<String> baseFilters = const Value.absent(),
                Value<bool> baseActive = const Value.absent(),
                Value<int> baseSurfaces = const Value.absent(),
                Value<String> orderMode = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<bool> locked = const Value.absent(),
                Value<String?> permissions = const Value.absent(),
                Value<int?> expiresAt = const Value.absent(),
                Value<bool> transient = const Value.absent(),
                Value<String?> returnToGroupId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangeRowsCompanion.insert(
                id: id,
                scope: scope,
                kind: kind,
                ownerId: ownerId,
                name: name,
                position: position,
                baseName: baseName,
                basePresetId: basePresetId,
                baseFilters: baseFilters,
                baseActive: baseActive,
                baseSurfaces: baseSurfaces,
                orderMode: orderMode,
                enabled: enabled,
                locked: locked,
                permissions: permissions,
                expiresAt: expiresAt,
                transient: transient,
                returnToGroupId: returnToGroupId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VisibleRangeRowsTable, VisibleRangeRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $VisibleRangeRowsTable,
                    VisibleRangeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VisibleRangeRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VisibleRangeRowsTable,
      VisibleRangeRow,
      $$VisibleRangeRowsTableFilterComposer,
      $$VisibleRangeRowsTableOrderingComposer,
      $$VisibleRangeRowsTableAnnotationComposer,
      $$VisibleRangeRowsTableCreateCompanionBuilder,
      $$VisibleRangeRowsTableUpdateCompanionBuilder,
      (
        VisibleRangeRow,
        BaseReferences<_$AppDatabase, $VisibleRangeRowsTable, VisibleRangeRow>,
      ),
      VisibleRangeRow,
      PrefetchHooks Function()
    >;
typedef $$VisibleRangeRuleRowsTableCreateCompanionBuilder =
    VisibleRangeRuleRowsCompanion Function({
      required String id,
      required String rangeId,
      required String kind,
      Value<int> position,
      Value<String> label,
      Value<String> description,
      Value<String> filters,
      Value<bool> active,
      Value<int> surfaces,
      Value<int> rowid,
    });
typedef $$VisibleRangeRuleRowsTableUpdateCompanionBuilder =
    VisibleRangeRuleRowsCompanion Function({
      Value<String> id,
      Value<String> rangeId,
      Value<String> kind,
      Value<int> position,
      Value<String> label,
      Value<String> description,
      Value<String> filters,
      Value<bool> active,
      Value<int> surfaces,
      Value<int> rowid,
    });

class $$VisibleRangeRuleRowsTableFilterComposer
    extends Composer<_$AppDatabase, $VisibleRangeRuleRowsTable> {
  $$VisibleRangeRuleRowsTableFilterComposer({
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

  ColumnFilters<String> get rangeId => $composableBuilder(
    column: $table.rangeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filters => $composableBuilder(
    column: $table.filters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get surfaces => $composableBuilder(
    column: $table.surfaces,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VisibleRangeRuleRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $VisibleRangeRuleRowsTable> {
  $$VisibleRangeRuleRowsTableOrderingComposer({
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

  ColumnOrderings<String> get rangeId => $composableBuilder(
    column: $table.rangeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filters => $composableBuilder(
    column: $table.filters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get surfaces => $composableBuilder(
    column: $table.surfaces,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VisibleRangeRuleRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VisibleRangeRuleRowsTable> {
  $$VisibleRangeRuleRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get rangeId =>
      $composableBuilder(column: $table.rangeId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filters =>
      $composableBuilder(column: $table.filters, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get surfaces =>
      $composableBuilder(column: $table.surfaces, builder: (column) => column);
}

class $$VisibleRangeRuleRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VisibleRangeRuleRowsTable,
          VisibleRangeRuleRow,
          $$VisibleRangeRuleRowsTableFilterComposer,
          $$VisibleRangeRuleRowsTableOrderingComposer,
          $$VisibleRangeRuleRowsTableAnnotationComposer,
          $$VisibleRangeRuleRowsTableCreateCompanionBuilder,
          $$VisibleRangeRuleRowsTableUpdateCompanionBuilder,
          (
            VisibleRangeRuleRow,
            BaseReferences<
              _$AppDatabase,
              $VisibleRangeRuleRowsTable,
              VisibleRangeRuleRow
            >,
          ),
          VisibleRangeRuleRow,
          PrefetchHooks Function()
        > {
  $$VisibleRangeRuleRowsTableTableManager(
    _$AppDatabase db,
    $VisibleRangeRuleRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VisibleRangeRuleRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VisibleRangeRuleRowsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$VisibleRangeRuleRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> rangeId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> filters = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> surfaces = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangeRuleRowsCompanion(
                id: id,
                rangeId: rangeId,
                kind: kind,
                position: position,
                label: label,
                description: description,
                filters: filters,
                active: active,
                surfaces: surfaces,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String rangeId,
                required String kind,
                Value<int> position = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> filters = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> surfaces = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangeRuleRowsCompanion.insert(
                id: id,
                rangeId: rangeId,
                kind: kind,
                position: position,
                label: label,
                description: description,
                filters: filters,
                active: active,
                surfaces: surfaces,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VisibleRangeRuleRowsTable, VisibleRangeRuleRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $VisibleRangeRuleRowsTable,
                    VisibleRangeRuleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VisibleRangeRuleRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VisibleRangeRuleRowsTable,
      VisibleRangeRuleRow,
      $$VisibleRangeRuleRowsTableFilterComposer,
      $$VisibleRangeRuleRowsTableOrderingComposer,
      $$VisibleRangeRuleRowsTableAnnotationComposer,
      $$VisibleRangeRuleRowsTableCreateCompanionBuilder,
      $$VisibleRangeRuleRowsTableUpdateCompanionBuilder,
      (
        VisibleRangeRuleRow,
        BaseReferences<
          _$AppDatabase,
          $VisibleRangeRuleRowsTable,
          VisibleRangeRuleRow
        >,
      ),
      VisibleRangeRuleRow,
      PrefetchHooks Function()
    >;
typedef $$VisibleRangeRuleUsageRowsTableCreateCompanionBuilder =
    VisibleRangeRuleUsageRowsCompanion Function({
      required String id,
      required String rangeId,
      Value<String> targetId,
      required String kind,
      required int usedAt,
      Value<int> rowid,
    });
typedef $$VisibleRangeRuleUsageRowsTableUpdateCompanionBuilder =
    VisibleRangeRuleUsageRowsCompanion Function({
      Value<String> id,
      Value<String> rangeId,
      Value<String> targetId,
      Value<String> kind,
      Value<int> usedAt,
      Value<int> rowid,
    });

class $$VisibleRangeRuleUsageRowsTableFilterComposer
    extends Composer<_$AppDatabase, $VisibleRangeRuleUsageRowsTable> {
  $$VisibleRangeRuleUsageRowsTableFilterComposer({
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

  ColumnFilters<String> get rangeId => $composableBuilder(
    column: $table.rangeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get usedAt => $composableBuilder(
    column: $table.usedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VisibleRangeRuleUsageRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $VisibleRangeRuleUsageRowsTable> {
  $$VisibleRangeRuleUsageRowsTableOrderingComposer({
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

  ColumnOrderings<String> get rangeId => $composableBuilder(
    column: $table.rangeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get usedAt => $composableBuilder(
    column: $table.usedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VisibleRangeRuleUsageRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VisibleRangeRuleUsageRowsTable> {
  $$VisibleRangeRuleUsageRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get rangeId =>
      $composableBuilder(column: $table.rangeId, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get usedAt =>
      $composableBuilder(column: $table.usedAt, builder: (column) => column);
}

class $$VisibleRangeRuleUsageRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VisibleRangeRuleUsageRowsTable,
          VisibleRangeRuleUsageRow,
          $$VisibleRangeRuleUsageRowsTableFilterComposer,
          $$VisibleRangeRuleUsageRowsTableOrderingComposer,
          $$VisibleRangeRuleUsageRowsTableAnnotationComposer,
          $$VisibleRangeRuleUsageRowsTableCreateCompanionBuilder,
          $$VisibleRangeRuleUsageRowsTableUpdateCompanionBuilder,
          (
            VisibleRangeRuleUsageRow,
            BaseReferences<
              _$AppDatabase,
              $VisibleRangeRuleUsageRowsTable,
              VisibleRangeRuleUsageRow
            >,
          ),
          VisibleRangeRuleUsageRow,
          PrefetchHooks Function()
        > {
  $$VisibleRangeRuleUsageRowsTableTableManager(
    _$AppDatabase db,
    $VisibleRangeRuleUsageRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VisibleRangeRuleUsageRowsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$VisibleRangeRuleUsageRowsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$VisibleRangeRuleUsageRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> rangeId = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> usedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangeRuleUsageRowsCompanion(
                id: id,
                rangeId: rangeId,
                targetId: targetId,
                kind: kind,
                usedAt: usedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String rangeId,
                Value<String> targetId = const Value.absent(),
                required String kind,
                required int usedAt,
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangeRuleUsageRowsCompanion.insert(
                id: id,
                rangeId: rangeId,
                targetId: targetId,
                kind: kind,
                usedAt: usedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $VisibleRangeRuleUsageRowsTable,
                    VisibleRangeRuleUsageRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $VisibleRangeRuleUsageRowsTable,
                    VisibleRangeRuleUsageRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VisibleRangeRuleUsageRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VisibleRangeRuleUsageRowsTable,
      VisibleRangeRuleUsageRow,
      $$VisibleRangeRuleUsageRowsTableFilterComposer,
      $$VisibleRangeRuleUsageRowsTableOrderingComposer,
      $$VisibleRangeRuleUsageRowsTableAnnotationComposer,
      $$VisibleRangeRuleUsageRowsTableCreateCompanionBuilder,
      $$VisibleRangeRuleUsageRowsTableUpdateCompanionBuilder,
      (
        VisibleRangeRuleUsageRow,
        BaseReferences<
          _$AppDatabase,
          $VisibleRangeRuleUsageRowsTable,
          VisibleRangeRuleUsageRow
        >,
      ),
      VisibleRangeRuleUsageRow,
      PrefetchHooks Function()
    >;
typedef $$VisibleRangeKeyValuesTableCreateCompanionBuilder =
    VisibleRangeKeyValuesCompanion Function({
      required String key,
      Value<String?> value,
      Value<int> rowid,
    });
typedef $$VisibleRangeKeyValuesTableUpdateCompanionBuilder =
    VisibleRangeKeyValuesCompanion Function({
      Value<String> key,
      Value<String?> value,
      Value<int> rowid,
    });

class $$VisibleRangeKeyValuesTableFilterComposer
    extends Composer<_$AppDatabase, $VisibleRangeKeyValuesTable> {
  $$VisibleRangeKeyValuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VisibleRangeKeyValuesTableOrderingComposer
    extends Composer<_$AppDatabase, $VisibleRangeKeyValuesTable> {
  $$VisibleRangeKeyValuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VisibleRangeKeyValuesTableAnnotationComposer
    extends Composer<_$AppDatabase, $VisibleRangeKeyValuesTable> {
  $$VisibleRangeKeyValuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$VisibleRangeKeyValuesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VisibleRangeKeyValuesTable,
          VisibleRangeKeyValue,
          $$VisibleRangeKeyValuesTableFilterComposer,
          $$VisibleRangeKeyValuesTableOrderingComposer,
          $$VisibleRangeKeyValuesTableAnnotationComposer,
          $$VisibleRangeKeyValuesTableCreateCompanionBuilder,
          $$VisibleRangeKeyValuesTableUpdateCompanionBuilder,
          (
            VisibleRangeKeyValue,
            BaseReferences<
              _$AppDatabase,
              $VisibleRangeKeyValuesTable,
              VisibleRangeKeyValue
            >,
          ),
          VisibleRangeKeyValue,
          PrefetchHooks Function()
        > {
  $$VisibleRangeKeyValuesTableTableManager(
    _$AppDatabase db,
    $VisibleRangeKeyValuesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VisibleRangeKeyValuesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$VisibleRangeKeyValuesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$VisibleRangeKeyValuesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String?> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangeKeyValuesCompanion(
                key: key,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                Value<String?> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VisibleRangeKeyValuesCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $VisibleRangeKeyValuesTable,
                    VisibleRangeKeyValue
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $VisibleRangeKeyValuesTable,
                    VisibleRangeKeyValue
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VisibleRangeKeyValuesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VisibleRangeKeyValuesTable,
      VisibleRangeKeyValue,
      $$VisibleRangeKeyValuesTableFilterComposer,
      $$VisibleRangeKeyValuesTableOrderingComposer,
      $$VisibleRangeKeyValuesTableAnnotationComposer,
      $$VisibleRangeKeyValuesTableCreateCompanionBuilder,
      $$VisibleRangeKeyValuesTableUpdateCompanionBuilder,
      (
        VisibleRangeKeyValue,
        BaseReferences<
          _$AppDatabase,
          $VisibleRangeKeyValuesTable,
          VisibleRangeKeyValue
        >,
      ),
      VisibleRangeKeyValue,
      PrefetchHooks Function()
    >;
typedef $$WallpaperGroupRowsTableCreateCompanionBuilder =
    WallpaperGroupRowsCompanion Function({
      required String id,
      Value<String> name,
      Value<String> description,
      Value<bool> enabled,
      Value<bool> current,
      Value<int> position,
      required int createdAt,
      required int updatedAt,
      Value<String> effects,
      Value<int> interval,
      Value<String> ordering,
      Value<bool> separateLockRange,
      Value<bool> lockRangeSeeded,
      Value<int> rowid,
    });
typedef $$WallpaperGroupRowsTableUpdateCompanionBuilder =
    WallpaperGroupRowsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> description,
      Value<bool> enabled,
      Value<bool> current,
      Value<int> position,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<String> effects,
      Value<int> interval,
      Value<String> ordering,
      Value<bool> separateLockRange,
      Value<bool> lockRangeSeeded,
      Value<int> rowid,
    });

class $$WallpaperGroupRowsTableFilterComposer
    extends Composer<_$AppDatabase, $WallpaperGroupRowsTable> {
  $$WallpaperGroupRowsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get current => $composableBuilder(
    column: $table.current,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get effects => $composableBuilder(
    column: $table.effects,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get interval => $composableBuilder(
    column: $table.interval,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ordering => $composableBuilder(
    column: $table.ordering,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get separateLockRange => $composableBuilder(
    column: $table.separateLockRange,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get lockRangeSeeded => $composableBuilder(
    column: $table.lockRangeSeeded,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WallpaperGroupRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $WallpaperGroupRowsTable> {
  $$WallpaperGroupRowsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get current => $composableBuilder(
    column: $table.current,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effects => $composableBuilder(
    column: $table.effects,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get interval => $composableBuilder(
    column: $table.interval,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ordering => $composableBuilder(
    column: $table.ordering,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get separateLockRange => $composableBuilder(
    column: $table.separateLockRange,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get lockRangeSeeded => $composableBuilder(
    column: $table.lockRangeSeeded,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WallpaperGroupRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WallpaperGroupRowsTable> {
  $$WallpaperGroupRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<bool> get current =>
      $composableBuilder(column: $table.current, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get effects =>
      $composableBuilder(column: $table.effects, builder: (column) => column);

  GeneratedColumn<int> get interval =>
      $composableBuilder(column: $table.interval, builder: (column) => column);

  GeneratedColumn<String> get ordering =>
      $composableBuilder(column: $table.ordering, builder: (column) => column);

  GeneratedColumn<bool> get separateLockRange => $composableBuilder(
    column: $table.separateLockRange,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get lockRangeSeeded => $composableBuilder(
    column: $table.lockRangeSeeded,
    builder: (column) => column,
  );
}

class $$WallpaperGroupRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WallpaperGroupRowsTable,
          WallpaperGroupRow,
          $$WallpaperGroupRowsTableFilterComposer,
          $$WallpaperGroupRowsTableOrderingComposer,
          $$WallpaperGroupRowsTableAnnotationComposer,
          $$WallpaperGroupRowsTableCreateCompanionBuilder,
          $$WallpaperGroupRowsTableUpdateCompanionBuilder,
          (
            WallpaperGroupRow,
            BaseReferences<
              _$AppDatabase,
              $WallpaperGroupRowsTable,
              WallpaperGroupRow
            >,
          ),
          WallpaperGroupRow,
          PrefetchHooks Function()
        > {
  $$WallpaperGroupRowsTableTableManager(
    _$AppDatabase db,
    $WallpaperGroupRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WallpaperGroupRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WallpaperGroupRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WallpaperGroupRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<bool> current = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> effects = const Value.absent(),
                Value<int> interval = const Value.absent(),
                Value<String> ordering = const Value.absent(),
                Value<bool> separateLockRange = const Value.absent(),
                Value<bool> lockRangeSeeded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WallpaperGroupRowsCompanion(
                id: id,
                name: name,
                description: description,
                enabled: enabled,
                current: current,
                position: position,
                createdAt: createdAt,
                updatedAt: updatedAt,
                effects: effects,
                interval: interval,
                ordering: ordering,
                separateLockRange: separateLockRange,
                lockRangeSeeded: lockRangeSeeded,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<bool> current = const Value.absent(),
                Value<int> position = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<String> effects = const Value.absent(),
                Value<int> interval = const Value.absent(),
                Value<String> ordering = const Value.absent(),
                Value<bool> separateLockRange = const Value.absent(),
                Value<bool> lockRangeSeeded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WallpaperGroupRowsCompanion.insert(
                id: id,
                name: name,
                description: description,
                enabled: enabled,
                current: current,
                position: position,
                createdAt: createdAt,
                updatedAt: updatedAt,
                effects: effects,
                interval: interval,
                ordering: ordering,
                separateLockRange: separateLockRange,
                lockRangeSeeded: lockRangeSeeded,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WallpaperGroupRowsTable, WallpaperGroupRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $WallpaperGroupRowsTable,
                    WallpaperGroupRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WallpaperGroupRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WallpaperGroupRowsTable,
      WallpaperGroupRow,
      $$WallpaperGroupRowsTableFilterComposer,
      $$WallpaperGroupRowsTableOrderingComposer,
      $$WallpaperGroupRowsTableAnnotationComposer,
      $$WallpaperGroupRowsTableCreateCompanionBuilder,
      $$WallpaperGroupRowsTableUpdateCompanionBuilder,
      (
        WallpaperGroupRow,
        BaseReferences<
          _$AppDatabase,
          $WallpaperGroupRowsTable,
          WallpaperGroupRow
        >,
      ),
      WallpaperGroupRow,
      PrefetchHooks Function()
    >;
typedef $$GroupedWallpaperHistoryRowsTableCreateCompanionBuilder =
    GroupedWallpaperHistoryRowsCompanion Function({
      Value<int> id,
      required int entryId,
      required String groupId,
      Value<String> groupName,
      Value<int> groupNumber,
      Value<String> surface,
      required int usedAt,
    });
typedef $$GroupedWallpaperHistoryRowsTableUpdateCompanionBuilder =
    GroupedWallpaperHistoryRowsCompanion Function({
      Value<int> id,
      Value<int> entryId,
      Value<String> groupId,
      Value<String> groupName,
      Value<int> groupNumber,
      Value<String> surface,
      Value<int> usedAt,
    });

class $$GroupedWallpaperHistoryRowsTableFilterComposer
    extends Composer<_$AppDatabase, $GroupedWallpaperHistoryRowsTable> {
  $$GroupedWallpaperHistoryRowsTableFilterComposer({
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

  ColumnFilters<int> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupName => $composableBuilder(
    column: $table.groupName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get groupNumber => $composableBuilder(
    column: $table.groupNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get surface => $composableBuilder(
    column: $table.surface,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get usedAt => $composableBuilder(
    column: $table.usedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GroupedWallpaperHistoryRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $GroupedWallpaperHistoryRowsTable> {
  $$GroupedWallpaperHistoryRowsTableOrderingComposer({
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

  ColumnOrderings<int> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupName => $composableBuilder(
    column: $table.groupName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get groupNumber => $composableBuilder(
    column: $table.groupNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get surface => $composableBuilder(
    column: $table.surface,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get usedAt => $composableBuilder(
    column: $table.usedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GroupedWallpaperHistoryRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroupedWallpaperHistoryRowsTable> {
  $$GroupedWallpaperHistoryRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get groupName =>
      $composableBuilder(column: $table.groupName, builder: (column) => column);

  GeneratedColumn<int> get groupNumber => $composableBuilder(
    column: $table.groupNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get surface =>
      $composableBuilder(column: $table.surface, builder: (column) => column);

  GeneratedColumn<int> get usedAt =>
      $composableBuilder(column: $table.usedAt, builder: (column) => column);
}

class $$GroupedWallpaperHistoryRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroupedWallpaperHistoryRowsTable,
          GroupedWallpaperHistoryRow,
          $$GroupedWallpaperHistoryRowsTableFilterComposer,
          $$GroupedWallpaperHistoryRowsTableOrderingComposer,
          $$GroupedWallpaperHistoryRowsTableAnnotationComposer,
          $$GroupedWallpaperHistoryRowsTableCreateCompanionBuilder,
          $$GroupedWallpaperHistoryRowsTableUpdateCompanionBuilder,
          (
            GroupedWallpaperHistoryRow,
            BaseReferences<
              _$AppDatabase,
              $GroupedWallpaperHistoryRowsTable,
              GroupedWallpaperHistoryRow
            >,
          ),
          GroupedWallpaperHistoryRow,
          PrefetchHooks Function()
        > {
  $$GroupedWallpaperHistoryRowsTableTableManager(
    _$AppDatabase db,
    $GroupedWallpaperHistoryRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupedWallpaperHistoryRowsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$GroupedWallpaperHistoryRowsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$GroupedWallpaperHistoryRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> entryId = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> groupName = const Value.absent(),
                Value<int> groupNumber = const Value.absent(),
                Value<String> surface = const Value.absent(),
                Value<int> usedAt = const Value.absent(),
              }) => GroupedWallpaperHistoryRowsCompanion(
                id: id,
                entryId: entryId,
                groupId: groupId,
                groupName: groupName,
                groupNumber: groupNumber,
                surface: surface,
                usedAt: usedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int entryId,
                required String groupId,
                Value<String> groupName = const Value.absent(),
                Value<int> groupNumber = const Value.absent(),
                Value<String> surface = const Value.absent(),
                required int usedAt,
              }) => GroupedWallpaperHistoryRowsCompanion.insert(
                id: id,
                entryId: entryId,
                groupId: groupId,
                groupName: groupName,
                groupNumber: groupNumber,
                surface: surface,
                usedAt: usedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $GroupedWallpaperHistoryRowsTable,
                    GroupedWallpaperHistoryRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $GroupedWallpaperHistoryRowsTable,
                    GroupedWallpaperHistoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$GroupedWallpaperHistoryRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroupedWallpaperHistoryRowsTable,
      GroupedWallpaperHistoryRow,
      $$GroupedWallpaperHistoryRowsTableFilterComposer,
      $$GroupedWallpaperHistoryRowsTableOrderingComposer,
      $$GroupedWallpaperHistoryRowsTableAnnotationComposer,
      $$GroupedWallpaperHistoryRowsTableCreateCompanionBuilder,
      $$GroupedWallpaperHistoryRowsTableUpdateCompanionBuilder,
      (
        GroupedWallpaperHistoryRow,
        BaseReferences<
          _$AppDatabase,
          $GroupedWallpaperHistoryRowsTable,
          GroupedWallpaperHistoryRow
        >,
      ),
      GroupedWallpaperHistoryRow,
      PrefetchHooks Function()
    >;
typedef $$RefraEditSessionRowsTableCreateCompanionBuilder =
    RefraEditSessionRowsCompanion Function({
      required String id,
      Value<int?> sourceEntryId,
      required String sourceUri,
      Value<String> sourcePath,
      Value<String> sourceDirectory,
      required String sourceName,
      required String sourceMimeType,
      required String stagingDirectory,
      required String stagedUri,
      required int createdAt,
      Value<String> status,
      Value<int> rowid,
    });
typedef $$RefraEditSessionRowsTableUpdateCompanionBuilder =
    RefraEditSessionRowsCompanion Function({
      Value<String> id,
      Value<int?> sourceEntryId,
      Value<String> sourceUri,
      Value<String> sourcePath,
      Value<String> sourceDirectory,
      Value<String> sourceName,
      Value<String> sourceMimeType,
      Value<String> stagingDirectory,
      Value<String> stagedUri,
      Value<int> createdAt,
      Value<String> status,
      Value<int> rowid,
    });

class $$RefraEditSessionRowsTableFilterComposer
    extends Composer<_$AppDatabase, $RefraEditSessionRowsTable> {
  $$RefraEditSessionRowsTableFilterComposer({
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

  ColumnFilters<int> get sourceEntryId => $composableBuilder(
    column: $table.sourceEntryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceUri => $composableBuilder(
    column: $table.sourceUri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDirectory => $composableBuilder(
    column: $table.sourceDirectory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceMimeType => $composableBuilder(
    column: $table.sourceMimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stagingDirectory => $composableBuilder(
    column: $table.stagingDirectory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stagedUri => $composableBuilder(
    column: $table.stagedUri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RefraEditSessionRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $RefraEditSessionRowsTable> {
  $$RefraEditSessionRowsTableOrderingComposer({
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

  ColumnOrderings<int> get sourceEntryId => $composableBuilder(
    column: $table.sourceEntryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceUri => $composableBuilder(
    column: $table.sourceUri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDirectory => $composableBuilder(
    column: $table.sourceDirectory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceMimeType => $composableBuilder(
    column: $table.sourceMimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stagingDirectory => $composableBuilder(
    column: $table.stagingDirectory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stagedUri => $composableBuilder(
    column: $table.stagedUri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RefraEditSessionRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RefraEditSessionRowsTable> {
  $$RefraEditSessionRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sourceEntryId => $composableBuilder(
    column: $table.sourceEntryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceUri =>
      $composableBuilder(column: $table.sourceUri, builder: (column) => column);

  GeneratedColumn<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceDirectory => $composableBuilder(
    column: $table.sourceDirectory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceMimeType => $composableBuilder(
    column: $table.sourceMimeType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stagingDirectory => $composableBuilder(
    column: $table.stagingDirectory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stagedUri =>
      $composableBuilder(column: $table.stagedUri, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$RefraEditSessionRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RefraEditSessionRowsTable,
          RefraEditSessionRow,
          $$RefraEditSessionRowsTableFilterComposer,
          $$RefraEditSessionRowsTableOrderingComposer,
          $$RefraEditSessionRowsTableAnnotationComposer,
          $$RefraEditSessionRowsTableCreateCompanionBuilder,
          $$RefraEditSessionRowsTableUpdateCompanionBuilder,
          (
            RefraEditSessionRow,
            BaseReferences<
              _$AppDatabase,
              $RefraEditSessionRowsTable,
              RefraEditSessionRow
            >,
          ),
          RefraEditSessionRow,
          PrefetchHooks Function()
        > {
  $$RefraEditSessionRowsTableTableManager(
    _$AppDatabase db,
    $RefraEditSessionRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RefraEditSessionRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RefraEditSessionRowsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RefraEditSessionRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int?> sourceEntryId = const Value.absent(),
                Value<String> sourceUri = const Value.absent(),
                Value<String> sourcePath = const Value.absent(),
                Value<String> sourceDirectory = const Value.absent(),
                Value<String> sourceName = const Value.absent(),
                Value<String> sourceMimeType = const Value.absent(),
                Value<String> stagingDirectory = const Value.absent(),
                Value<String> stagedUri = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RefraEditSessionRowsCompanion(
                id: id,
                sourceEntryId: sourceEntryId,
                sourceUri: sourceUri,
                sourcePath: sourcePath,
                sourceDirectory: sourceDirectory,
                sourceName: sourceName,
                sourceMimeType: sourceMimeType,
                stagingDirectory: stagingDirectory,
                stagedUri: stagedUri,
                createdAt: createdAt,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<int?> sourceEntryId = const Value.absent(),
                required String sourceUri,
                Value<String> sourcePath = const Value.absent(),
                Value<String> sourceDirectory = const Value.absent(),
                required String sourceName,
                required String sourceMimeType,
                required String stagingDirectory,
                required String stagedUri,
                required int createdAt,
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RefraEditSessionRowsCompanion.insert(
                id: id,
                sourceEntryId: sourceEntryId,
                sourceUri: sourceUri,
                sourcePath: sourcePath,
                sourceDirectory: sourceDirectory,
                sourceName: sourceName,
                sourceMimeType: sourceMimeType,
                stagingDirectory: stagingDirectory,
                stagedUri: stagedUri,
                createdAt: createdAt,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RefraEditSessionRowsTable, RefraEditSessionRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $RefraEditSessionRowsTable,
                    RefraEditSessionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RefraEditSessionRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RefraEditSessionRowsTable,
      RefraEditSessionRow,
      $$RefraEditSessionRowsTableFilterComposer,
      $$RefraEditSessionRowsTableOrderingComposer,
      $$RefraEditSessionRowsTableAnnotationComposer,
      $$RefraEditSessionRowsTableCreateCompanionBuilder,
      $$RefraEditSessionRowsTableUpdateCompanionBuilder,
      (
        RefraEditSessionRow,
        BaseReferences<
          _$AppDatabase,
          $RefraEditSessionRowsTable,
          RefraEditSessionRow
        >,
      ),
      RefraEditSessionRow,
      PrefetchHooks Function()
    >;
typedef $$RefraEditOutputRowsTableCreateCompanionBuilder =
    RefraEditOutputRowsCompanion Function({
      required String id,
      required String sessionId,
      required String uri,
      Value<String> path,
      required String fileName,
      required String kind,
      Value<int> sizeBytes,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$RefraEditOutputRowsTableUpdateCompanionBuilder =
    RefraEditOutputRowsCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String> uri,
      Value<String> path,
      Value<String> fileName,
      Value<String> kind,
      Value<int> sizeBytes,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$RefraEditOutputRowsTableFilterComposer
    extends Composer<_$AppDatabase, $RefraEditOutputRowsTable> {
  $$RefraEditOutputRowsTableFilterComposer({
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

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RefraEditOutputRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $RefraEditOutputRowsTable> {
  $$RefraEditOutputRowsTableOrderingComposer({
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

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RefraEditOutputRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RefraEditOutputRowsTable> {
  $$RefraEditOutputRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$RefraEditOutputRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RefraEditOutputRowsTable,
          RefraEditOutputRow,
          $$RefraEditOutputRowsTableFilterComposer,
          $$RefraEditOutputRowsTableOrderingComposer,
          $$RefraEditOutputRowsTableAnnotationComposer,
          $$RefraEditOutputRowsTableCreateCompanionBuilder,
          $$RefraEditOutputRowsTableUpdateCompanionBuilder,
          (
            RefraEditOutputRow,
            BaseReferences<
              _$AppDatabase,
              $RefraEditOutputRowsTable,
              RefraEditOutputRow
            >,
          ),
          RefraEditOutputRow,
          PrefetchHooks Function()
        > {
  $$RefraEditOutputRowsTableTableManager(
    _$AppDatabase db,
    $RefraEditOutputRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RefraEditOutputRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RefraEditOutputRowsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RefraEditOutputRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> uri = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RefraEditOutputRowsCompanion(
                id: id,
                sessionId: sessionId,
                uri: uri,
                path: path,
                fileName: fileName,
                kind: kind,
                sizeBytes: sizeBytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String uri,
                Value<String> path = const Value.absent(),
                required String fileName,
                required String kind,
                Value<int> sizeBytes = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => RefraEditOutputRowsCompanion.insert(
                id: id,
                sessionId: sessionId,
                uri: uri,
                path: path,
                fileName: fileName,
                kind: kind,
                sizeBytes: sizeBytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RefraEditOutputRowsTable, RefraEditOutputRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $RefraEditOutputRowsTable,
                    RefraEditOutputRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RefraEditOutputRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RefraEditOutputRowsTable,
      RefraEditOutputRow,
      $$RefraEditOutputRowsTableFilterComposer,
      $$RefraEditOutputRowsTableOrderingComposer,
      $$RefraEditOutputRowsTableAnnotationComposer,
      $$RefraEditOutputRowsTableCreateCompanionBuilder,
      $$RefraEditOutputRowsTableUpdateCompanionBuilder,
      (
        RefraEditOutputRow,
        BaseReferences<
          _$AppDatabase,
          $RefraEditOutputRowsTable,
          RefraEditOutputRow
        >,
      ),
      RefraEditOutputRow,
      PrefetchHooks Function()
    >;
typedef $$BatchResultRowsTableCreateCompanionBuilder =
    BatchResultRowsCompanion Function({
      required String id,
      required String jobId,
      Value<int?> sourceEntryId,
      required String sourceUri,
      Value<String> sourcePath,
      Value<String> sourceDirectory,
      required String sourceName,
      required String resultUri,
      Value<String> resultPath,
      required String resultFileName,
      Value<String> resultMimeType,
      Value<int> resultSizeBytes,
      Value<int> resultModifiedAt,
      Value<String> outputKind,
      Value<bool> valid,
      Value<String> actionsJson,
      required int createdAt,
      Value<String> status,
      Value<String> sinkId,
      Value<int> rowid,
    });
typedef $$BatchResultRowsTableUpdateCompanionBuilder =
    BatchResultRowsCompanion Function({
      Value<String> id,
      Value<String> jobId,
      Value<int?> sourceEntryId,
      Value<String> sourceUri,
      Value<String> sourcePath,
      Value<String> sourceDirectory,
      Value<String> sourceName,
      Value<String> resultUri,
      Value<String> resultPath,
      Value<String> resultFileName,
      Value<String> resultMimeType,
      Value<int> resultSizeBytes,
      Value<int> resultModifiedAt,
      Value<String> outputKind,
      Value<bool> valid,
      Value<String> actionsJson,
      Value<int> createdAt,
      Value<String> status,
      Value<String> sinkId,
      Value<int> rowid,
    });

class $$BatchResultRowsTableFilterComposer
    extends Composer<_$AppDatabase, $BatchResultRowsTable> {
  $$BatchResultRowsTableFilterComposer({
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

  ColumnFilters<String> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sourceEntryId => $composableBuilder(
    column: $table.sourceEntryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceUri => $composableBuilder(
    column: $table.sourceUri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDirectory => $composableBuilder(
    column: $table.sourceDirectory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultUri => $composableBuilder(
    column: $table.resultUri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultPath => $composableBuilder(
    column: $table.resultPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultFileName => $composableBuilder(
    column: $table.resultFileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultMimeType => $composableBuilder(
    column: $table.resultMimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resultSizeBytes => $composableBuilder(
    column: $table.resultSizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resultModifiedAt => $composableBuilder(
    column: $table.resultModifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outputKind => $composableBuilder(
    column: $table.outputKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get valid => $composableBuilder(
    column: $table.valid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sinkId => $composableBuilder(
    column: $table.sinkId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BatchResultRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $BatchResultRowsTable> {
  $$BatchResultRowsTableOrderingComposer({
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

  ColumnOrderings<String> get jobId => $composableBuilder(
    column: $table.jobId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceEntryId => $composableBuilder(
    column: $table.sourceEntryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceUri => $composableBuilder(
    column: $table.sourceUri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDirectory => $composableBuilder(
    column: $table.sourceDirectory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultUri => $composableBuilder(
    column: $table.resultUri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultPath => $composableBuilder(
    column: $table.resultPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultFileName => $composableBuilder(
    column: $table.resultFileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultMimeType => $composableBuilder(
    column: $table.resultMimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resultSizeBytes => $composableBuilder(
    column: $table.resultSizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resultModifiedAt => $composableBuilder(
    column: $table.resultModifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outputKind => $composableBuilder(
    column: $table.outputKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get valid => $composableBuilder(
    column: $table.valid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sinkId => $composableBuilder(
    column: $table.sinkId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BatchResultRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BatchResultRowsTable> {
  $$BatchResultRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jobId =>
      $composableBuilder(column: $table.jobId, builder: (column) => column);

  GeneratedColumn<int> get sourceEntryId => $composableBuilder(
    column: $table.sourceEntryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceUri =>
      $composableBuilder(column: $table.sourceUri, builder: (column) => column);

  GeneratedColumn<String> get sourcePath => $composableBuilder(
    column: $table.sourcePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceDirectory => $composableBuilder(
    column: $table.sourceDirectory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceName => $composableBuilder(
    column: $table.sourceName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resultUri =>
      $composableBuilder(column: $table.resultUri, builder: (column) => column);

  GeneratedColumn<String> get resultPath => $composableBuilder(
    column: $table.resultPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resultFileName => $composableBuilder(
    column: $table.resultFileName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resultMimeType => $composableBuilder(
    column: $table.resultMimeType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resultSizeBytes => $composableBuilder(
    column: $table.resultSizeBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get resultModifiedAt => $composableBuilder(
    column: $table.resultModifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outputKind => $composableBuilder(
    column: $table.outputKind,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get valid =>
      $composableBuilder(column: $table.valid, builder: (column) => column);

  GeneratedColumn<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get sinkId =>
      $composableBuilder(column: $table.sinkId, builder: (column) => column);
}

class $$BatchResultRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BatchResultRowsTable,
          BatchResultRow,
          $$BatchResultRowsTableFilterComposer,
          $$BatchResultRowsTableOrderingComposer,
          $$BatchResultRowsTableAnnotationComposer,
          $$BatchResultRowsTableCreateCompanionBuilder,
          $$BatchResultRowsTableUpdateCompanionBuilder,
          (
            BatchResultRow,
            BaseReferences<
              _$AppDatabase,
              $BatchResultRowsTable,
              BatchResultRow
            >,
          ),
          BatchResultRow,
          PrefetchHooks Function()
        > {
  $$BatchResultRowsTableTableManager(
    _$AppDatabase db,
    $BatchResultRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BatchResultRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BatchResultRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BatchResultRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> jobId = const Value.absent(),
                Value<int?> sourceEntryId = const Value.absent(),
                Value<String> sourceUri = const Value.absent(),
                Value<String> sourcePath = const Value.absent(),
                Value<String> sourceDirectory = const Value.absent(),
                Value<String> sourceName = const Value.absent(),
                Value<String> resultUri = const Value.absent(),
                Value<String> resultPath = const Value.absent(),
                Value<String> resultFileName = const Value.absent(),
                Value<String> resultMimeType = const Value.absent(),
                Value<int> resultSizeBytes = const Value.absent(),
                Value<int> resultModifiedAt = const Value.absent(),
                Value<String> outputKind = const Value.absent(),
                Value<bool> valid = const Value.absent(),
                Value<String> actionsJson = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> sinkId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatchResultRowsCompanion(
                id: id,
                jobId: jobId,
                sourceEntryId: sourceEntryId,
                sourceUri: sourceUri,
                sourcePath: sourcePath,
                sourceDirectory: sourceDirectory,
                sourceName: sourceName,
                resultUri: resultUri,
                resultPath: resultPath,
                resultFileName: resultFileName,
                resultMimeType: resultMimeType,
                resultSizeBytes: resultSizeBytes,
                resultModifiedAt: resultModifiedAt,
                outputKind: outputKind,
                valid: valid,
                actionsJson: actionsJson,
                createdAt: createdAt,
                status: status,
                sinkId: sinkId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String jobId,
                Value<int?> sourceEntryId = const Value.absent(),
                required String sourceUri,
                Value<String> sourcePath = const Value.absent(),
                Value<String> sourceDirectory = const Value.absent(),
                required String sourceName,
                required String resultUri,
                Value<String> resultPath = const Value.absent(),
                required String resultFileName,
                Value<String> resultMimeType = const Value.absent(),
                Value<int> resultSizeBytes = const Value.absent(),
                Value<int> resultModifiedAt = const Value.absent(),
                Value<String> outputKind = const Value.absent(),
                Value<bool> valid = const Value.absent(),
                Value<String> actionsJson = const Value.absent(),
                required int createdAt,
                Value<String> status = const Value.absent(),
                Value<String> sinkId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatchResultRowsCompanion.insert(
                id: id,
                jobId: jobId,
                sourceEntryId: sourceEntryId,
                sourceUri: sourceUri,
                sourcePath: sourcePath,
                sourceDirectory: sourceDirectory,
                sourceName: sourceName,
                resultUri: resultUri,
                resultPath: resultPath,
                resultFileName: resultFileName,
                resultMimeType: resultMimeType,
                resultSizeBytes: resultSizeBytes,
                resultModifiedAt: resultModifiedAt,
                outputKind: outputKind,
                valid: valid,
                actionsJson: actionsJson,
                createdAt: createdAt,
                status: status,
                sinkId: sinkId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BatchResultRowsTable, BatchResultRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BatchResultRowsTable,
                    BatchResultRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BatchResultRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BatchResultRowsTable,
      BatchResultRow,
      $$BatchResultRowsTableFilterComposer,
      $$BatchResultRowsTableOrderingComposer,
      $$BatchResultRowsTableAnnotationComposer,
      $$BatchResultRowsTableCreateCompanionBuilder,
      $$BatchResultRowsTableUpdateCompanionBuilder,
      (
        BatchResultRow,
        BaseReferences<_$AppDatabase, $BatchResultRowsTable, BatchResultRow>,
      ),
      BatchResultRow,
      PrefetchHooks Function()
    >;
typedef $$BatchProfileRowsTableCreateCompanionBuilder =
    BatchProfileRowsCompanion Function({
      required String id,
      required String name,
      Value<String> description,
      Value<int> serial,
      Value<String> actionsJson,
      Value<String> kind,
      Value<String> sinkId,
      Value<int> sortOrder,
      Value<bool> isActive,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BatchProfileRowsTableUpdateCompanionBuilder =
    BatchProfileRowsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> description,
      Value<int> serial,
      Value<String> actionsJson,
      Value<String> kind,
      Value<String> sinkId,
      Value<int> sortOrder,
      Value<bool> isActive,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BatchProfileRowsTableFilterComposer
    extends Composer<_$AppDatabase, $BatchProfileRowsTable> {
  $$BatchProfileRowsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serial => $composableBuilder(
    column: $table.serial,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sinkId => $composableBuilder(
    column: $table.sinkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BatchProfileRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $BatchProfileRowsTable> {
  $$BatchProfileRowsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serial => $composableBuilder(
    column: $table.serial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sinkId => $composableBuilder(
    column: $table.sinkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BatchProfileRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BatchProfileRowsTable> {
  $$BatchProfileRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get serial =>
      $composableBuilder(column: $table.serial, builder: (column) => column);

  GeneratedColumn<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get sinkId =>
      $composableBuilder(column: $table.sinkId, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BatchProfileRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BatchProfileRowsTable,
          BatchProfileRow,
          $$BatchProfileRowsTableFilterComposer,
          $$BatchProfileRowsTableOrderingComposer,
          $$BatchProfileRowsTableAnnotationComposer,
          $$BatchProfileRowsTableCreateCompanionBuilder,
          $$BatchProfileRowsTableUpdateCompanionBuilder,
          (
            BatchProfileRow,
            BaseReferences<
              _$AppDatabase,
              $BatchProfileRowsTable,
              BatchProfileRow
            >,
          ),
          BatchProfileRow,
          PrefetchHooks Function()
        > {
  $$BatchProfileRowsTableTableManager(
    _$AppDatabase db,
    $BatchProfileRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BatchProfileRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BatchProfileRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BatchProfileRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> serial = const Value.absent(),
                Value<String> actionsJson = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> sinkId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatchProfileRowsCompanion(
                id: id,
                name: name,
                description: description,
                serial: serial,
                actionsJson: actionsJson,
                kind: kind,
                sinkId: sinkId,
                sortOrder: sortOrder,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> description = const Value.absent(),
                Value<int> serial = const Value.absent(),
                Value<String> actionsJson = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> sinkId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BatchProfileRowsCompanion.insert(
                id: id,
                name: name,
                description: description,
                serial: serial,
                actionsJson: actionsJson,
                kind: kind,
                sinkId: sinkId,
                sortOrder: sortOrder,
                isActive: isActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BatchProfileRowsTable, BatchProfileRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BatchProfileRowsTable,
                    BatchProfileRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BatchProfileRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BatchProfileRowsTable,
      BatchProfileRow,
      $$BatchProfileRowsTableFilterComposer,
      $$BatchProfileRowsTableOrderingComposer,
      $$BatchProfileRowsTableAnnotationComposer,
      $$BatchProfileRowsTableCreateCompanionBuilder,
      $$BatchProfileRowsTableUpdateCompanionBuilder,
      (
        BatchProfileRow,
        BaseReferences<_$AppDatabase, $BatchProfileRowsTable, BatchProfileRow>,
      ),
      BatchProfileRow,
      PrefetchHooks Function()
    >;
typedef $$BatchRunHistoryRowsTableCreateCompanionBuilder =
    BatchRunHistoryRowsCompanion Function({
      required String id,
      required String actionsJson,
      required String target,
      Value<String> sinkId,
      required int fileCount,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$BatchRunHistoryRowsTableUpdateCompanionBuilder =
    BatchRunHistoryRowsCompanion Function({
      Value<String> id,
      Value<String> actionsJson,
      Value<String> target,
      Value<String> sinkId,
      Value<int> fileCount,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$BatchRunHistoryRowsTableFilterComposer
    extends Composer<_$AppDatabase, $BatchRunHistoryRowsTable> {
  $$BatchRunHistoryRowsTableFilterComposer({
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

  ColumnFilters<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sinkId => $composableBuilder(
    column: $table.sinkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileCount => $composableBuilder(
    column: $table.fileCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BatchRunHistoryRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $BatchRunHistoryRowsTable> {
  $$BatchRunHistoryRowsTableOrderingComposer({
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

  ColumnOrderings<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sinkId => $composableBuilder(
    column: $table.sinkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileCount => $composableBuilder(
    column: $table.fileCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BatchRunHistoryRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BatchRunHistoryRowsTable> {
  $$BatchRunHistoryRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get actionsJson => $composableBuilder(
    column: $table.actionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<String> get sinkId =>
      $composableBuilder(column: $table.sinkId, builder: (column) => column);

  GeneratedColumn<int> get fileCount =>
      $composableBuilder(column: $table.fileCount, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BatchRunHistoryRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BatchRunHistoryRowsTable,
          BatchRunHistoryRow,
          $$BatchRunHistoryRowsTableFilterComposer,
          $$BatchRunHistoryRowsTableOrderingComposer,
          $$BatchRunHistoryRowsTableAnnotationComposer,
          $$BatchRunHistoryRowsTableCreateCompanionBuilder,
          $$BatchRunHistoryRowsTableUpdateCompanionBuilder,
          (
            BatchRunHistoryRow,
            BaseReferences<
              _$AppDatabase,
              $BatchRunHistoryRowsTable,
              BatchRunHistoryRow
            >,
          ),
          BatchRunHistoryRow,
          PrefetchHooks Function()
        > {
  $$BatchRunHistoryRowsTableTableManager(
    _$AppDatabase db,
    $BatchRunHistoryRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BatchRunHistoryRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BatchRunHistoryRowsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$BatchRunHistoryRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> actionsJson = const Value.absent(),
                Value<String> target = const Value.absent(),
                Value<String> sinkId = const Value.absent(),
                Value<int> fileCount = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatchRunHistoryRowsCompanion(
                id: id,
                actionsJson: actionsJson,
                target: target,
                sinkId: sinkId,
                fileCount: fileCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String actionsJson,
                required String target,
                Value<String> sinkId = const Value.absent(),
                required int fileCount,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => BatchRunHistoryRowsCompanion.insert(
                id: id,
                actionsJson: actionsJson,
                target: target,
                sinkId: sinkId,
                fileCount: fileCount,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BatchRunHistoryRowsTable, BatchRunHistoryRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $BatchRunHistoryRowsTable,
                    BatchRunHistoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BatchRunHistoryRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BatchRunHistoryRowsTable,
      BatchRunHistoryRow,
      $$BatchRunHistoryRowsTableFilterComposer,
      $$BatchRunHistoryRowsTableOrderingComposer,
      $$BatchRunHistoryRowsTableAnnotationComposer,
      $$BatchRunHistoryRowsTableCreateCompanionBuilder,
      $$BatchRunHistoryRowsTableUpdateCompanionBuilder,
      (
        BatchRunHistoryRow,
        BaseReferences<
          _$AppDatabase,
          $BatchRunHistoryRowsTable,
          BatchRunHistoryRow
        >,
      ),
      BatchRunHistoryRow,
      PrefetchHooks Function()
    >;
typedef $$BatchSinkRowsTableCreateCompanionBuilder =
    BatchSinkRowsCompanion Function({
      required String id,
      Value<String> name,
      Value<String> relativePath,
      Value<String> namePattern,
      Value<int> retentionDays,
      Value<int> capacity,
      Value<String> outputTime,
      Value<bool> builtIn,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BatchSinkRowsTableUpdateCompanionBuilder =
    BatchSinkRowsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> relativePath,
      Value<String> namePattern,
      Value<int> retentionDays,
      Value<int> capacity,
      Value<String> outputTime,
      Value<bool> builtIn,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BatchSinkRowsTableFilterComposer
    extends Composer<_$AppDatabase, $BatchSinkRowsTable> {
  $$BatchSinkRowsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get namePattern => $composableBuilder(
    column: $table.namePattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retentionDays => $composableBuilder(
    column: $table.retentionDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capacity => $composableBuilder(
    column: $table.capacity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outputTime => $composableBuilder(
    column: $table.outputTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get builtIn => $composableBuilder(
    column: $table.builtIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BatchSinkRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $BatchSinkRowsTable> {
  $$BatchSinkRowsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get namePattern => $composableBuilder(
    column: $table.namePattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retentionDays => $composableBuilder(
    column: $table.retentionDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capacity => $composableBuilder(
    column: $table.capacity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outputTime => $composableBuilder(
    column: $table.outputTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get builtIn => $composableBuilder(
    column: $table.builtIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BatchSinkRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BatchSinkRowsTable> {
  $$BatchSinkRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get namePattern => $composableBuilder(
    column: $table.namePattern,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retentionDays => $composableBuilder(
    column: $table.retentionDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get capacity =>
      $composableBuilder(column: $table.capacity, builder: (column) => column);

  GeneratedColumn<String> get outputTime => $composableBuilder(
    column: $table.outputTime,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get builtIn =>
      $composableBuilder(column: $table.builtIn, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BatchSinkRowsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BatchSinkRowsTable,
          BatchSinkRow,
          $$BatchSinkRowsTableFilterComposer,
          $$BatchSinkRowsTableOrderingComposer,
          $$BatchSinkRowsTableAnnotationComposer,
          $$BatchSinkRowsTableCreateCompanionBuilder,
          $$BatchSinkRowsTableUpdateCompanionBuilder,
          (
            BatchSinkRow,
            BaseReferences<_$AppDatabase, $BatchSinkRowsTable, BatchSinkRow>,
          ),
          BatchSinkRow,
          PrefetchHooks Function()
        > {
  $$BatchSinkRowsTableTableManager(_$AppDatabase db, $BatchSinkRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BatchSinkRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BatchSinkRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BatchSinkRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<String> namePattern = const Value.absent(),
                Value<int> retentionDays = const Value.absent(),
                Value<int> capacity = const Value.absent(),
                Value<String> outputTime = const Value.absent(),
                Value<bool> builtIn = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BatchSinkRowsCompanion(
                id: id,
                name: name,
                relativePath: relativePath,
                namePattern: namePattern,
                retentionDays: retentionDays,
                capacity: capacity,
                outputTime: outputTime,
                builtIn: builtIn,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> name = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<String> namePattern = const Value.absent(),
                Value<int> retentionDays = const Value.absent(),
                Value<int> capacity = const Value.absent(),
                Value<String> outputTime = const Value.absent(),
                Value<bool> builtIn = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BatchSinkRowsCompanion.insert(
                id: id,
                name: name,
                relativePath: relativePath,
                namePattern: namePattern,
                retentionDays: retentionDays,
                capacity: capacity,
                outputTime: outputTime,
                builtIn: builtIn,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BatchSinkRowsTable, BatchSinkRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BatchSinkRowsTable,
                    BatchSinkRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BatchSinkRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BatchSinkRowsTable,
      BatchSinkRow,
      $$BatchSinkRowsTableFilterComposer,
      $$BatchSinkRowsTableOrderingComposer,
      $$BatchSinkRowsTableAnnotationComposer,
      $$BatchSinkRowsTableCreateCompanionBuilder,
      $$BatchSinkRowsTableUpdateCompanionBuilder,
      (
        BatchSinkRow,
        BaseReferences<_$AppDatabase, $BatchSinkRowsTable, BatchSinkRow>,
      ),
      BatchSinkRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$EntriesTableTableTableManager get entriesTable =>
      $$EntriesTableTableTableManager(_db, _db.entriesTable);
  $$DateTakenTableTableTableManager get dateTakenTable =>
      $$DateTakenTableTableTableManager(_db, _db.dateTakenTable);
  $$MetadataTableTableTableManager get metadataTable =>
      $$MetadataTableTableTableManager(_db, _db.metadataTable);
  $$AddressesTableTableTableManager get addressesTable =>
      $$AddressesTableTableTableManager(_db, _db.addressesTable);
  $$FavouritesTableTableTableManager get favouritesTable =>
      $$FavouritesTableTableTableManager(_db, _db.favouritesTable);
  $$CoversTableTableTableManager get coversTable =>
      $$CoversTableTableTableManager(_db, _db.coversTable);
  $$DynamicAlbumsTableTableTableManager get dynamicAlbumsTable =>
      $$DynamicAlbumsTableTableTableManager(_db, _db.dynamicAlbumsTable);
  $$VaultsTableTableTableManager get vaultsTable =>
      $$VaultsTableTableTableManager(_db, _db.vaultsTable);
  $$TrashTableTableTableManager get trashTable =>
      $$TrashTableTableTableManager(_db, _db.trashTable);
  $$VideoPlaybackTableTableTableManager get videoPlaybackTable =>
      $$VideoPlaybackTableTableTableManager(_db, _db.videoPlaybackTable);
  $$DebugTableTableTableManager get debugTable =>
      $$DebugTableTableTableManager(_db, _db.debugTable);
  $$AppMetaTableTableTableManager get appMetaTable =>
      $$AppMetaTableTableTableManager(_db, _db.appMetaTable);
  $$SettingsValuesTableTableTableManager get settingsValuesTable =>
      $$SettingsValuesTableTableTableManager(_db, _db.settingsValuesTable);
  $$VisibleRangePresetRowsTableTableManager get visibleRangePresetRows =>
      $$VisibleRangePresetRowsTableTableManager(
        _db,
        _db.visibleRangePresetRows,
      );
  $$VisibleRangeRowsTableTableManager get visibleRangeRows =>
      $$VisibleRangeRowsTableTableManager(_db, _db.visibleRangeRows);
  $$VisibleRangeRuleRowsTableTableManager get visibleRangeRuleRows =>
      $$VisibleRangeRuleRowsTableTableManager(_db, _db.visibleRangeRuleRows);
  $$VisibleRangeRuleUsageRowsTableTableManager get visibleRangeRuleUsageRows =>
      $$VisibleRangeRuleUsageRowsTableTableManager(
        _db,
        _db.visibleRangeRuleUsageRows,
      );
  $$VisibleRangeKeyValuesTableTableManager get visibleRangeKeyValues =>
      $$VisibleRangeKeyValuesTableTableManager(_db, _db.visibleRangeKeyValues);
  $$WallpaperGroupRowsTableTableManager get wallpaperGroupRows =>
      $$WallpaperGroupRowsTableTableManager(_db, _db.wallpaperGroupRows);
  $$GroupedWallpaperHistoryRowsTableTableManager
  get groupedWallpaperHistoryRows =>
      $$GroupedWallpaperHistoryRowsTableTableManager(
        _db,
        _db.groupedWallpaperHistoryRows,
      );
  $$RefraEditSessionRowsTableTableManager get refraEditSessionRows =>
      $$RefraEditSessionRowsTableTableManager(_db, _db.refraEditSessionRows);
  $$RefraEditOutputRowsTableTableManager get refraEditOutputRows =>
      $$RefraEditOutputRowsTableTableManager(_db, _db.refraEditOutputRows);
  $$BatchResultRowsTableTableManager get batchResultRows =>
      $$BatchResultRowsTableTableManager(_db, _db.batchResultRows);
  $$BatchProfileRowsTableTableManager get batchProfileRows =>
      $$BatchProfileRowsTableTableManager(_db, _db.batchProfileRows);
  $$BatchRunHistoryRowsTableTableManager get batchRunHistoryRows =>
      $$BatchRunHistoryRowsTableTableManager(_db, _db.batchRunHistoryRows);
  $$BatchSinkRowsTableTableManager get batchSinkRows =>
      $$BatchSinkRowsTableTableManager(_db, _db.batchSinkRows);
}
