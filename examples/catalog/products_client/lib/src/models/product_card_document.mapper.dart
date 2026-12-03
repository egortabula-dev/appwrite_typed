// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'product_card_document.dart';

class ProductCardDocumentMapper extends ClassMapperBase<ProductCardDocument> {
  ProductCardDocumentMapper._();

  static ProductCardDocumentMapper? _instance;
  static ProductCardDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ProductCardDocumentMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ProductCardDocument';

  static ProductId _$id(ProductCardDocument v) => v.id;
  static const Field<ProductCardDocument, ProductId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(ProductCardDocument v) => v.createdAt;
  static const Field<ProductCardDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(ProductCardDocument v) => v.updatedAt;
  static const Field<ProductCardDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$title(ProductCardDocument v) => v.title;
  static const Field<ProductCardDocument, String> _f$title = Field(
    'title',
    _$title,
  );
  static double _$price(ProductCardDocument v) => v.price;
  static const Field<ProductCardDocument, double> _f$price = Field(
    'price',
    _$price,
  );

  @override
  final MappableFields<ProductCardDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #title: _f$title,
    #price: _f$price,
  };

  static ProductCardDocument _instantiate(DecodingData data) {
    return ProductCardDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      title: data.dec(_f$title),
      price: data.dec(_f$price),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ProductCardDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ProductCardDocument>(map);
  }

  static ProductCardDocument fromJson(String json) {
    return ensureInitialized().decodeJson<ProductCardDocument>(json);
  }
}

mixin ProductCardDocumentMappable {
  String toJson() {
    return ProductCardDocumentMapper.ensureInitialized()
        .encodeJson<ProductCardDocument>(this as ProductCardDocument);
  }

  Map<String, dynamic> toMap() {
    return ProductCardDocumentMapper.ensureInitialized()
        .encodeMap<ProductCardDocument>(this as ProductCardDocument);
  }

  ProductCardDocumentCopyWith<
    ProductCardDocument,
    ProductCardDocument,
    ProductCardDocument
  >
  get copyWith =>
      _ProductCardDocumentCopyWithImpl<
        ProductCardDocument,
        ProductCardDocument
      >(this as ProductCardDocument, $identity, $identity);
  @override
  String toString() {
    return ProductCardDocumentMapper.ensureInitialized().stringifyValue(
      this as ProductCardDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return ProductCardDocumentMapper.ensureInitialized().equalsValue(
      this as ProductCardDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return ProductCardDocumentMapper.ensureInitialized().hashValue(
      this as ProductCardDocument,
    );
  }
}

extension ProductCardDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ProductCardDocument, $Out> {
  ProductCardDocumentCopyWith<$R, ProductCardDocument, $Out>
  get $asProductCardDocument => $base.as(
    (v, t, t2) => _ProductCardDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class ProductCardDocumentCopyWith<
  $R,
  $In extends ProductCardDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    ProductId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    double? price,
  });
  ProductCardDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ProductCardDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ProductCardDocument, $Out>
    implements ProductCardDocumentCopyWith<$R, ProductCardDocument, $Out> {
  _ProductCardDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ProductCardDocument> $mapper =
      ProductCardDocumentMapper.ensureInitialized();
  @override
  $R call({
    ProductId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    double? price,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (title != null) #title: title,
      if (price != null) #price: price,
    }),
  );
  @override
  ProductCardDocument $make(CopyWithData data) => ProductCardDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    title: data.get(#title, or: $value.title),
    price: data.get(#price, or: $value.price),
  );

  @override
  ProductCardDocumentCopyWith<$R2, ProductCardDocument, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _ProductCardDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

