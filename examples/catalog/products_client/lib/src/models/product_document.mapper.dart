// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'product_document.dart';

class ProductDocumentMapper extends ClassMapperBase<ProductDocument> {
  ProductDocumentMapper._();

  static ProductDocumentMapper? _instance;
  static ProductDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ProductDocumentMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<ProductKind>(ProductKind.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'ProductDocument';

  static ProductId _$id(ProductDocument v) => v.id;
  static const Field<ProductDocument, ProductId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(ProductDocument v) => v.createdAt;
  static const Field<ProductDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(ProductDocument v) => v.updatedAt;
  static const Field<ProductDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$title(ProductDocument v) => v.title;
  static const Field<ProductDocument, String> _f$title = Field(
    'title',
    _$title,
  );
  static String _$sku(ProductDocument v) => v.sku;
  static const Field<ProductDocument, String> _f$sku = Field('sku', _$sku);
  static double _$price(ProductDocument v) => v.price;
  static const Field<ProductDocument, double> _f$price = Field(
    'price',
    _$price,
  );
  static int _$stock(ProductDocument v) => v.stock;
  static const Field<ProductDocument, int> _f$stock = Field(
    'stock',
    _$stock,
    opt: true,
    def: 0,
  );
  static EnumValue<ProductKind> _$kind(ProductDocument v) => v.kind;
  static const Field<ProductDocument, EnumValue<ProductKind>> _f$kind = Field(
    'kind',
    _$kind,
    opt: true,
    def: const KnownValue(ProductKind.physical),
  );
  static bool _$isActive(ProductDocument v) => v.isActive;
  static const Field<ProductDocument, bool> _f$isActive = Field(
    'isActive',
    _$isActive,
    key: r'is_active',
    opt: true,
    def: true,
  );
  static String _$currency(ProductDocument v) => v.currency;
  static const Field<ProductDocument, String> _f$currency = Field(
    'currency',
    _$currency,
    opt: true,
    def: 'RUB',
  );
  static Option<DateTime> _$releasedAt(ProductDocument v) => v.releasedAt;
  static const Field<ProductDocument, Option<DateTime>> _f$releasedAt = Field(
    'releasedAt',
    _$releasedAt,
    key: r'released_at',
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$siteUrl(ProductDocument v) => v.siteUrl;
  static const Field<ProductDocument, Option<String>> _f$siteUrl = Field(
    'siteUrl',
    _$siteUrl,
    key: r'site_url',
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<ProductDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #title: _f$title,
    #sku: _f$sku,
    #price: _f$price,
    #stock: _f$stock,
    #kind: _f$kind,
    #isActive: _f$isActive,
    #currency: _f$currency,
    #releasedAt: _f$releasedAt,
    #siteUrl: _f$siteUrl,
  };

  @override
  final MappingHook hook = const OptionHook();
  static ProductDocument _instantiate(DecodingData data) {
    return ProductDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      title: data.dec(_f$title),
      sku: data.dec(_f$sku),
      price: data.dec(_f$price),
      stock: data.dec(_f$stock),
      kind: data.dec(_f$kind),
      isActive: data.dec(_f$isActive),
      currency: data.dec(_f$currency),
      releasedAt: data.dec(_f$releasedAt),
      siteUrl: data.dec(_f$siteUrl),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ProductDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ProductDocument>(map);
  }

  static ProductDocument fromJson(String json) {
    return ensureInitialized().decodeJson<ProductDocument>(json);
  }
}

mixin ProductDocumentMappable {
  String toJson() {
    return ProductDocumentMapper.ensureInitialized()
        .encodeJson<ProductDocument>(this as ProductDocument);
  }

  Map<String, dynamic> toMap() {
    return ProductDocumentMapper.ensureInitialized().encodeMap<ProductDocument>(
      this as ProductDocument,
    );
  }

  ProductDocumentCopyWith<ProductDocument, ProductDocument, ProductDocument>
  get copyWith =>
      _ProductDocumentCopyWithImpl<ProductDocument, ProductDocument>(
        this as ProductDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ProductDocumentMapper.ensureInitialized().stringifyValue(
      this as ProductDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return ProductDocumentMapper.ensureInitialized().equalsValue(
      this as ProductDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return ProductDocumentMapper.ensureInitialized().hashValue(
      this as ProductDocument,
    );
  }
}

extension ProductDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ProductDocument, $Out> {
  ProductDocumentCopyWith<$R, ProductDocument, $Out> get $asProductDocument =>
      $base.as((v, t, t2) => _ProductDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ProductDocumentCopyWith<$R, $In extends ProductDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    ProductId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    String? sku,
    double? price,
    int? stock,
    EnumValue<ProductKind>? kind,
    bool? isActive,
    String? currency,
    Option<DateTime>? releasedAt,
    Option<String>? siteUrl,
  });
  ProductDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ProductDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ProductDocument, $Out>
    implements ProductDocumentCopyWith<$R, ProductDocument, $Out> {
  _ProductDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ProductDocument> $mapper =
      ProductDocumentMapper.ensureInitialized();
  @override
  $R call({
    ProductId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    String? sku,
    double? price,
    int? stock,
    EnumValue<ProductKind>? kind,
    bool? isActive,
    String? currency,
    Option<DateTime>? releasedAt,
    Option<String>? siteUrl,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (title != null) #title: title,
      if (sku != null) #sku: sku,
      if (price != null) #price: price,
      if (stock != null) #stock: stock,
      if (kind != null) #kind: kind,
      if (isActive != null) #isActive: isActive,
      if (currency != null) #currency: currency,
      if (releasedAt != null) #releasedAt: releasedAt,
      if (siteUrl != null) #siteUrl: siteUrl,
    }),
  );
  @override
  ProductDocument $make(CopyWithData data) => ProductDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    title: data.get(#title, or: $value.title),
    sku: data.get(#sku, or: $value.sku),
    price: data.get(#price, or: $value.price),
    stock: data.get(#stock, or: $value.stock),
    kind: data.get(#kind, or: $value.kind),
    isActive: data.get(#isActive, or: $value.isActive),
    currency: data.get(#currency, or: $value.currency),
    releasedAt: data.get(#releasedAt, or: $value.releasedAt),
    siteUrl: data.get(#siteUrl, or: $value.siteUrl),
  );

  @override
  ProductDocumentCopyWith<$R2, ProductDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ProductDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

