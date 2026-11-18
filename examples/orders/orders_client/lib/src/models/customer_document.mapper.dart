// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'customer_document.dart';

class CustomerDocumentMapper extends ClassMapperBase<CustomerDocument> {
  CustomerDocumentMapper._();

  static CustomerDocumentMapper? _instance;
  static CustomerDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CustomerDocumentMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'CustomerDocument';

  static CustomerId _$id(CustomerDocument v) => v.id;
  static const Field<CustomerDocument, CustomerId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(CustomerDocument v) => v.createdAt;
  static const Field<CustomerDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(CustomerDocument v) => v.updatedAt;
  static const Field<CustomerDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$name(CustomerDocument v) => v.name;
  static const Field<CustomerDocument, String> _f$name = Field('name', _$name);
  static Option<String> _$email(CustomerDocument v) => v.email;
  static const Field<CustomerDocument, Option<String>> _f$email = Field(
    'email',
    _$email,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<CustomerDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #name: _f$name,
    #email: _f$email,
  };

  @override
  final MappingHook hook = const OptionHook();
  static CustomerDocument _instantiate(DecodingData data) {
    return CustomerDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      name: data.dec(_f$name),
      email: data.dec(_f$email),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static CustomerDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CustomerDocument>(map);
  }

  static CustomerDocument fromJson(String json) {
    return ensureInitialized().decodeJson<CustomerDocument>(json);
  }
}

mixin CustomerDocumentMappable {
  String toJson() {
    return CustomerDocumentMapper.ensureInitialized()
        .encodeJson<CustomerDocument>(this as CustomerDocument);
  }

  Map<String, dynamic> toMap() {
    return CustomerDocumentMapper.ensureInitialized()
        .encodeMap<CustomerDocument>(this as CustomerDocument);
  }

  CustomerDocumentCopyWith<CustomerDocument, CustomerDocument, CustomerDocument>
  get copyWith =>
      _CustomerDocumentCopyWithImpl<CustomerDocument, CustomerDocument>(
        this as CustomerDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return CustomerDocumentMapper.ensureInitialized().stringifyValue(
      this as CustomerDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return CustomerDocumentMapper.ensureInitialized().equalsValue(
      this as CustomerDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return CustomerDocumentMapper.ensureInitialized().hashValue(
      this as CustomerDocument,
    );
  }
}

extension CustomerDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CustomerDocument, $Out> {
  CustomerDocumentCopyWith<$R, CustomerDocument, $Out>
  get $asCustomerDocument =>
      $base.as((v, t, t2) => _CustomerDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class CustomerDocumentCopyWith<$R, $In extends CustomerDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    CustomerId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    Option<String>? email,
  });
  CustomerDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _CustomerDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CustomerDocument, $Out>
    implements CustomerDocumentCopyWith<$R, CustomerDocument, $Out> {
  _CustomerDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CustomerDocument> $mapper =
      CustomerDocumentMapper.ensureInitialized();
  @override
  $R call({
    CustomerId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    Option<String>? email,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (name != null) #name: name,
      if (email != null) #email: email,
    }),
  );
  @override
  CustomerDocument $make(CopyWithData data) => CustomerDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    name: data.get(#name, or: $value.name),
    email: data.get(#email, or: $value.email),
  );

  @override
  CustomerDocumentCopyWith<$R2, CustomerDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _CustomerDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

