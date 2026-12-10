// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'product_hint.dart';

class ProductHintMapper extends ClassMapperBase<ProductHint> {
  ProductHintMapper._();

  static ProductHintMapper? _instance;
  static ProductHintMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ProductHintMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<ProductHintKind>(ProductHintKind.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'ProductHint';

  static String _$title(ProductHint v) => v.title;
  static const Field<ProductHint, String> _f$title = Field('title', _$title);
  static Option<EnumValue<ProductHintKind>> _$kind(ProductHint v) => v.kind;
  static const Field<ProductHint, Option<EnumValue<ProductHintKind>>> _f$kind =
      Field('kind', _$kind, opt: true, def: const Option.none());
  static Option<double> _$price(ProductHint v) => v.price;
  static const Field<ProductHint, Option<double>> _f$price = Field(
    'price',
    _$price,
    opt: true,
    def: const Option.none(),
  );
  static bool _$inStock(ProductHint v) => v.inStock;
  static const Field<ProductHint, bool> _f$inStock = Field(
    'inStock',
    _$inStock,
    key: r'in_stock',
    opt: true,
    def: true,
  );
  static List<String> _$tags(ProductHint v) => v.tags;
  static const Field<ProductHint, List<String>> _f$tags = Field(
    'tags',
    _$tags,
    opt: true,
    def: const [],
  );
  static Map<String, dynamic> _$unknownKeys(ProductHint v) => v.unknownKeys;
  static const Field<ProductHint, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<ProductHint> fields = const {
    #title: _f$title,
    #kind: _f$kind,
    #price: _f$price,
    #inStock: _f$inStock,
    #tags: _f$tags,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const ChainedHook([
    OptionHook(),
    UnmappedPropertiesHook('unknownKeys'),
  ]);
  static ProductHint _instantiate(DecodingData data) {
    return ProductHint(
      title: data.dec(_f$title),
      kind: data.dec(_f$kind),
      price: data.dec(_f$price),
      inStock: data.dec(_f$inStock),
      tags: data.dec(_f$tags),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ProductHint fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ProductHint>(map);
  }

  static ProductHint fromJson(String json) {
    return ensureInitialized().decodeJson<ProductHint>(json);
  }
}

mixin ProductHintMappable {
  String toJson() {
    return ProductHintMapper.ensureInitialized().encodeJson<ProductHint>(
      this as ProductHint,
    );
  }

  Map<String, dynamic> toMap() {
    return ProductHintMapper.ensureInitialized().encodeMap<ProductHint>(
      this as ProductHint,
    );
  }

  ProductHintCopyWith<ProductHint, ProductHint, ProductHint> get copyWith =>
      _ProductHintCopyWithImpl<ProductHint, ProductHint>(
        this as ProductHint,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ProductHintMapper.ensureInitialized().stringifyValue(
      this as ProductHint,
    );
  }

  @override
  bool operator ==(Object other) {
    return ProductHintMapper.ensureInitialized().equalsValue(
      this as ProductHint,
      other,
    );
  }

  @override
  int get hashCode {
    return ProductHintMapper.ensureInitialized().hashValue(this as ProductHint);
  }
}

extension ProductHintValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ProductHint, $Out> {
  ProductHintCopyWith<$R, ProductHint, $Out> get $asProductHint =>
      $base.as((v, t, t2) => _ProductHintCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ProductHintCopyWith<$R, $In extends ProductHint, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags;
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({
    String? title,
    Option<EnumValue<ProductHintKind>>? kind,
    Option<double>? price,
    bool? inStock,
    List<String>? tags,
    Map<String, dynamic>? unknownKeys,
  });
  ProductHintCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ProductHintCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ProductHint, $Out>
    implements ProductHintCopyWith<$R, ProductHint, $Out> {
  _ProductHintCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ProductHint> $mapper =
      ProductHintMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags =>
      ListCopyWith(
        $value.tags,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(tags: v),
      );
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({
    String? title,
    Option<EnumValue<ProductHintKind>>? kind,
    Option<double>? price,
    bool? inStock,
    List<String>? tags,
    Map<String, dynamic>? unknownKeys,
  }) => $apply(
    FieldCopyWithData({
      if (title != null) #title: title,
      if (kind != null) #kind: kind,
      if (price != null) #price: price,
      if (inStock != null) #inStock: inStock,
      if (tags != null) #tags: tags,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  ProductHint $make(CopyWithData data) => ProductHint(
    title: data.get(#title, or: $value.title),
    kind: data.get(#kind, or: $value.kind),
    price: data.get(#price, or: $value.price),
    inStock: data.get(#inStock, or: $value.inStock),
    tags: data.get(#tags, or: $value.tags),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  ProductHintCopyWith<$R2, ProductHint, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ProductHintCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

