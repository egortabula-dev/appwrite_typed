import 'dart:convert';

import 'package:dart_mappable/dart_mappable.dart';

/// Reads and writes a text column that holds JSON.
///
/// The server keeps such a column as text and knows nothing of what is in
/// it. On the way in this hook turns the text into the list or the object it
/// spells, so the field decodes as if the server had sent them; on the way
/// out it turns the encoded list or object back into text.
///
/// Text that is not JSON, the empty text included, throws: the row is then
/// reported as one that did not decode. Whatever is not text on the way in,
/// or not a list or an object on the way out, passes as it is: no value, and
/// the mark of a field that is left out.
class JsonTextHook extends MappingHook {
  /// Creates a [JsonTextHook].
  const JsonTextHook();

  @override
  Object? beforeDecode(Object? value) => switch (value) {
    final String text => jsonDecode(text),
    _ => value,
  };

  @override
  Object? afterEncode(Object? value) => switch (value) {
    List<dynamic>() || Map<dynamic, dynamic>() => jsonEncode(value),
    _ => value,
  };
}
