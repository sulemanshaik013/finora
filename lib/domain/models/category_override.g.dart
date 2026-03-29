// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_override.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetCategoryOverrideCollection on Isar {
  IsarCollection<CategoryOverride> get categoryOverrides => this.collection();
}

const CategoryOverrideSchema = CollectionSchema(
  name: r'CategoryOverride',
  id: -1442284902461188789,
  properties: {
    r'categoryId': PropertySchema(
      id: 0,
      name: r'categoryId',
      type: IsarType.long,
    ),
    r'merchantName': PropertySchema(
      id: 1,
      name: r'merchantName',
      type: IsarType.string,
    )
  },
  estimateSize: _categoryOverrideEstimateSize,
  serialize: _categoryOverrideSerialize,
  deserialize: _categoryOverrideDeserialize,
  deserializeProp: _categoryOverrideDeserializeProp,
  idName: r'id',
  indexes: {
    r'merchantName': IndexSchema(
      id: -167418277628519047,
      name: r'merchantName',
      unique: true,
      replace: false,
      properties: [
        IndexPropertySchema(
          name: r'merchantName',
          type: IndexType.hash,
          caseSensitive: true,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _categoryOverrideGetId,
  getLinks: _categoryOverrideGetLinks,
  attach: _categoryOverrideAttach,
  version: '3.1.0+1',
);

int _categoryOverrideEstimateSize(
  CategoryOverride object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  bytesCount += 3 + object.merchantName.length * 3;
  return bytesCount;
}

void _categoryOverrideSerialize(
  CategoryOverride object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeLong(offsets[0], object.categoryId);
  writer.writeString(offsets[1], object.merchantName);
}

CategoryOverride _categoryOverrideDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = CategoryOverride(
    categoryId: reader.readLong(offsets[0]),
    merchantName: reader.readString(offsets[1]),
  );
  object.id = id;
  return object;
}

P _categoryOverrideDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readLong(offset)) as P;
    case 1:
      return (reader.readString(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _categoryOverrideGetId(CategoryOverride object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _categoryOverrideGetLinks(CategoryOverride object) {
  return [];
}

void _categoryOverrideAttach(
    IsarCollection<dynamic> col, Id id, CategoryOverride object) {
  object.id = id;
}

extension CategoryOverrideByIndex on IsarCollection<CategoryOverride> {
  Future<CategoryOverride?> getByMerchantName(String merchantName) {
    return getByIndex(r'merchantName', [merchantName]);
  }

  CategoryOverride? getByMerchantNameSync(String merchantName) {
    return getByIndexSync(r'merchantName', [merchantName]);
  }

  Future<bool> deleteByMerchantName(String merchantName) {
    return deleteByIndex(r'merchantName', [merchantName]);
  }

  bool deleteByMerchantNameSync(String merchantName) {
    return deleteByIndexSync(r'merchantName', [merchantName]);
  }

  Future<List<CategoryOverride?>> getAllByMerchantName(
      List<String> merchantNameValues) {
    final values = merchantNameValues.map((e) => [e]).toList();
    return getAllByIndex(r'merchantName', values);
  }

  List<CategoryOverride?> getAllByMerchantNameSync(
      List<String> merchantNameValues) {
    final values = merchantNameValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'merchantName', values);
  }

  Future<int> deleteAllByMerchantName(List<String> merchantNameValues) {
    final values = merchantNameValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'merchantName', values);
  }

  int deleteAllByMerchantNameSync(List<String> merchantNameValues) {
    final values = merchantNameValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'merchantName', values);
  }

  Future<Id> putByMerchantName(CategoryOverride object) {
    return putByIndex(r'merchantName', object);
  }

  Id putByMerchantNameSync(CategoryOverride object, {bool saveLinks = true}) {
    return putByIndexSync(r'merchantName', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByMerchantName(List<CategoryOverride> objects) {
    return putAllByIndex(r'merchantName', objects);
  }

  List<Id> putAllByMerchantNameSync(List<CategoryOverride> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'merchantName', objects, saveLinks: saveLinks);
  }
}

extension CategoryOverrideQueryWhereSort
    on QueryBuilder<CategoryOverride, CategoryOverride, QWhere> {
  QueryBuilder<CategoryOverride, CategoryOverride, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }
}

extension CategoryOverrideQueryWhere
    on QueryBuilder<CategoryOverride, CategoryOverride, QWhereClause> {
  QueryBuilder<CategoryOverride, CategoryOverride, QAfterWhereClause> idEqualTo(
      Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterWhereClause>
      idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterWhereClause>
      idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterWhereClause>
      idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterWhereClause>
      merchantNameEqualTo(String merchantName) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'merchantName',
        value: [merchantName],
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterWhereClause>
      merchantNameNotEqualTo(String merchantName) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'merchantName',
              lower: [],
              upper: [merchantName],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'merchantName',
              lower: [merchantName],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'merchantName',
              lower: [merchantName],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'merchantName',
              lower: [],
              upper: [merchantName],
              includeUpper: false,
            ));
      }
    });
  }
}

extension CategoryOverrideQueryFilter
    on QueryBuilder<CategoryOverride, CategoryOverride, QFilterCondition> {
  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      categoryIdEqualTo(int value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'categoryId',
        value: value,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      categoryIdGreaterThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'categoryId',
        value: value,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      categoryIdLessThan(
    int value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'categoryId',
        value: value,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      categoryIdBetween(
    int lower,
    int upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'categoryId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameEqualTo(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'merchantName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameGreaterThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'merchantName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameLessThan(
    String value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'merchantName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameBetween(
    String lower,
    String upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'merchantName',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'merchantName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'merchantName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'merchantName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'merchantName',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'merchantName',
        value: '',
      ));
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterFilterCondition>
      merchantNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'merchantName',
        value: '',
      ));
    });
  }
}

extension CategoryOverrideQueryObject
    on QueryBuilder<CategoryOverride, CategoryOverride, QFilterCondition> {}

extension CategoryOverrideQueryLinks
    on QueryBuilder<CategoryOverride, CategoryOverride, QFilterCondition> {}

extension CategoryOverrideQuerySortBy
    on QueryBuilder<CategoryOverride, CategoryOverride, QSortBy> {
  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      sortByCategoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'categoryId', Sort.asc);
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      sortByCategoryIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'categoryId', Sort.desc);
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      sortByMerchantName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'merchantName', Sort.asc);
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      sortByMerchantNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'merchantName', Sort.desc);
    });
  }
}

extension CategoryOverrideQuerySortThenBy
    on QueryBuilder<CategoryOverride, CategoryOverride, QSortThenBy> {
  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      thenByCategoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'categoryId', Sort.asc);
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      thenByCategoryIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'categoryId', Sort.desc);
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      thenByMerchantName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'merchantName', Sort.asc);
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QAfterSortBy>
      thenByMerchantNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'merchantName', Sort.desc);
    });
  }
}

extension CategoryOverrideQueryWhereDistinct
    on QueryBuilder<CategoryOverride, CategoryOverride, QDistinct> {
  QueryBuilder<CategoryOverride, CategoryOverride, QDistinct>
      distinctByCategoryId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'categoryId');
    });
  }

  QueryBuilder<CategoryOverride, CategoryOverride, QDistinct>
      distinctByMerchantName({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'merchantName', caseSensitive: caseSensitive);
    });
  }
}

extension CategoryOverrideQueryProperty
    on QueryBuilder<CategoryOverride, CategoryOverride, QQueryProperty> {
  QueryBuilder<CategoryOverride, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<CategoryOverride, int, QQueryOperations> categoryIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'categoryId');
    });
  }

  QueryBuilder<CategoryOverride, String, QQueryOperations>
      merchantNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'merchantName');
    });
  }
}
