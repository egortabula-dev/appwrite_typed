import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// How the server renders the preview of an image file.
///
/// Everything left unset keeps the file as it is.
final class ImagePreview {
  /// Creates an [ImagePreview].
  const ImagePreview({
    this.width = const Option.none(),
    this.height = const Option.none(),
    this.gravity = const Option.none(),
    this.quality = const Option.none(),
    this.borderWidth = const Option.none(),
    this.borderColor = const Option.none(),
    this.borderRadius = const Option.none(),
    this.opacity = const Option.none(),
    this.rotation = const Option.none(),
    this.background = const Option.none(),
    this.output = const Option.none(),
  });

  /// The width in pixels, 0 to 4000.
  final Option<int> width;

  /// The height in pixels, 0 to 4000.
  final Option<int> height;

  /// Which part of the image survives cropping to [width] and [height].
  final Option<ImageGravity> gravity;

  /// The quality of the result, 0 to 100.
  final Option<int> quality;

  /// The width of the border in pixels, 0 to 100.
  final Option<int> borderWidth;

  /// The colour of the border as a hex code without `#`.
  final Option<String> borderColor;

  /// The radius of the corners in pixels, 0 to 4000.
  final Option<int> borderRadius;

  /// The opacity, 0 to 1. Only for formats that support transparency.
  final Option<double> opacity;

  /// The rotation in degrees, -360 to 360.
  final Option<int> rotation;

  /// The background colour as a hex code without `#`. Only for formats that
  /// support transparency.
  final Option<String> background;

  /// The format of the result.
  final Option<ImageFormat> output;

  /// The settings as the query parameters of a preview request.
  Map<String, String> toParameters() => {
    if (width case Some(:final value)) 'width': '$value',
    if (height case Some(:final value)) 'height': '$value',
    if (gravity case Some(:final value)) 'gravity': value.value,
    if (quality case Some(:final value)) 'quality': '$value',
    if (borderWidth case Some(:final value)) 'borderWidth': '$value',
    if (borderColor case Some(:final value)) 'borderColor': value,
    if (borderRadius case Some(:final value)) 'borderRadius': '$value',
    if (opacity case Some(:final value)) 'opacity': '$value',
    if (rotation case Some(:final value)) 'rotation': '$value',
    if (background case Some(:final value)) 'background': value,
    if (output case Some(:final value)) 'output': value.value,
  };
}

/// Builds the direct link to a file: an address that can be handed to
/// `Image.network`, a video player, a browser or a share sheet.
///
/// Nothing is requested: the link is put together from the endpoint and the
/// project of [client].
///
/// The link carries no session. Whoever opens it reads the file as a guest,
/// so it works when the file is readable by anyone, or when [token] holds a
/// file token that grants access.
Uri fileUrl({
  required Client client,
  required String bucketId,
  required String fileId,
  required FileLink link,
  ImagePreview preview = const ImagePreview(),
  Option<String> token = const Option.none(),
}) => fileUrlOf(
  endpoint: client.endPoint,
  project: client.config['project'] ?? '',
  bucketId: bucketId,
  fileId: fileId,
  link: link,
  preview: preview.toParameters(),
  token: token,
);
