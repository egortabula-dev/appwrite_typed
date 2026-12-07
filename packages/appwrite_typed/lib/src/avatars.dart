import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite_typed/src/call_retry.dart';
import 'package:appwrite_typed/src/call_timeout.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed/src/country_code.dart';
import 'package:appwrite_typed/src/failures.dart';
import 'package:appwrite_typed/src/observer.dart';
import 'package:fpdart/fpdart.dart';

/// The widest image the server renders, for the sides of every image but a
/// QR code and a screenshot's viewport.
const maximumAvatarSize = 2000;

/// An image the server makes: a flag, an icon, initials, a QR code, a
/// favicon, another site's image, a screenshot.
///
/// [AvatarsClient.url] gives its direct link, [AvatarsClient.get] its bytes.
/// Sizes left unset keep what the server does by itself.
sealed class AvatarImage {
  const AvatarImage();

  /// The part of the path after `avatars`.
  List<String> get _path;

  /// What is said of the image to an observer: not the text of a QR code,
  /// a name or an address, which may be personal.
  ({String target, Option<String> itemId}) get _described;

  /// The query parameters of the image: strings, and lists of them.
  Map<String, Object> get _parameters;

  Future<Uint8List> _read(Avatars avatars);
}

Map<String, Object> _sized(
  Option<int> width,
  Option<int> height, [
  Option<int> quality = const Option.none(),
]) => {
  if (width case Some(:final value)) 'width': '$value',
  if (height case Some(:final value)) 'height': '$value',
  if (quality case Some(:final value)) 'quality': '$value',
};

/// The flag of a country, a PNG of 100 by 100 pixels unless sized.
///
/// A side left unset stays 100 pixels; one set to 0 keeps the proportions
/// of the flag: a width of 40 and a height of 0 give 40 by 30 for most.
final class FlagImage extends AvatarImage {
  const FlagImage._(
    this.flag, {
    required this.width,
    required this.height,
    required this.quality,
  });

  /// The flag of [country], or none when the server has no flag for it.
  ///
  /// The server has flags for 195 countries. The lists of `LocaleClient`
  /// have three more, which get none: Hong Kong, Palestine and Taiwan.
  static Option<FlagImage> of(
    CountryCode country, {
    Option<int> width = const Option.none(),
    Option<int> height = const Option.none(),
    Option<int> quality = const Option.none(),
  }) => Flag.values
      .where((flag) => flag.value == country.value.toLowerCase())
      .firstOption
      .map(
        (flag) => FlagImage._(
          flag,
          width: width,
          height: height,
          quality: quality,
        ),
      );

  /// The flag as the SDK names it.
  final Flag flag;

  /// The width in pixels, 0 to [maximumAvatarSize].
  final Option<int> width;

  /// The height in pixels, 0 to [maximumAvatarSize].
  final Option<int> height;

  /// The quality of the result, 0 to 100.
  final Option<int> quality;

  @override
  List<String> get _path => ['flags', flag.value];

  @override
  ({String target, Option<String> itemId}) get _described =>
      (target: 'flag', itemId: Some(flag.value));

  @override
  Map<String, Object> get _parameters => _sized(width, height, quality);

  @override
  Future<Uint8List> _read(Avatars avatars) => avatars.getFlag(
    code: flag,
    width: width.toNullable(),
    height: height.toNullable(),
    quality: quality.toNullable(),
  );
}

/// The icon of a browser, a PNG of 100 by 100 pixels unless sized. A
/// session of an account names its browser in `AuthSession.browser`.
final class BrowserImage extends AvatarImage {
  /// Creates a [BrowserImage].
  const BrowserImage(
    this.browser, {
    this.width = const Option.none(),
    this.height = const Option.none(),
    this.quality = const Option.none(),
  });

  /// The browser.
  final Browser browser;

  /// The width in pixels, 0 to [maximumAvatarSize].
  final Option<int> width;

  /// The height in pixels, 0 to [maximumAvatarSize].
  final Option<int> height;

  /// The quality of the result, 0 to 100.
  final Option<int> quality;

  @override
  List<String> get _path => ['browsers', browser.value];

  @override
  ({String target, Option<String> itemId}) get _described =>
      (target: 'browser', itemId: Some(browser.value));

  @override
  Map<String, Object> get _parameters => _sized(width, height, quality);

  @override
  Future<Uint8List> _read(Avatars avatars) => avatars.getBrowser(
    code: browser,
    width: width.toNullable(),
    height: height.toNullable(),
    quality: quality.toNullable(),
  );
}

/// The logo of a kind of payment card, a PNG of 100 by 100 pixels unless
/// sized.
final class CreditCardImage extends AvatarImage {
  /// Creates a [CreditCardImage].
  const CreditCardImage(
    this.card, {
    this.width = const Option.none(),
    this.height = const Option.none(),
    this.quality = const Option.none(),
  });

  /// The kind of card.
  final CreditCard card;

  /// The width in pixels, 0 to [maximumAvatarSize].
  final Option<int> width;

  /// The height in pixels, 0 to [maximumAvatarSize].
  final Option<int> height;

  /// The quality of the result, 0 to 100.
  final Option<int> quality;

  @override
  List<String> get _path => ['credit-cards', card.value];

  @override
  ({String target, Option<String> itemId}) get _described =>
      (target: 'creditCard', itemId: Some(card.value));

  @override
  Map<String, Object> get _parameters => _sized(width, height, quality);

  @override
  Future<Uint8List> _read(Avatars avatars) => avatars.getCreditCard(
    code: card,
    width: width.toNullable(),
    height: height.toNullable(),
    quality: quality.toNullable(),
  );
}

/// The initials of a name on a coloured square, a PNG of 500 by 500 pixels
/// unless sized. A side left unset or 0 stays 500 pixels.
///
/// The colour comes from the name: the same name always gets the same one.
final class InitialsImage extends AvatarImage {
  /// Creates an [InitialsImage].
  const InitialsImage(
    this.name, {
    this.width = const Option.none(),
    this.height = const Option.none(),
    this.background = const Option.none(),
  });

  /// The name, `Anna Petrova` for `AP`. An empty one is refused.
  final String name;

  /// The width in pixels, 0 to [maximumAvatarSize].
  final Option<int> width;

  /// The height in pixels, 0 to [maximumAvatarSize].
  final Option<int> height;

  /// The background as a hex code without `#`, such as `ff8800`.
  final Option<String> background;

  @override
  List<String> get _path => ['initials'];

  @override
  ({String target, Option<String> itemId}) get _described =>
      (target: 'initials', itemId: const Option.none());

  @override
  Map<String, Object> get _parameters => {
    'name': name,
    ..._sized(width, height),
    if (background case Some(:final value)) 'background': value,
  };

  @override
  Future<Uint8List> _read(Avatars avatars) => avatars.getInitials(
    name: name,
    width: width.toNullable(),
    height: height.toNullable(),
    background: background.toNullable(),
  );
}

/// A QR code of a text, such as a link: a PNG of 400 by 400 pixels unless
/// sized.
final class QrImage extends AvatarImage {
  /// Creates a [QrImage].
  const QrImage(
    this.text, {
    this.size = const Option.none(),
    this.margin = const Option.none(),
    this.isDownload = false,
  });

  /// The largest side of a QR code.
  static const maximumSize = 1000;

  /// What the code holds.
  final String text;

  /// The side in pixels, 1 to [maximumSize].
  final Option<int> size;

  /// The empty border around the code, in modules, 0 to 10.
  final Option<int> margin;

  /// Whether a browser that opens the link saves the image instead of
  /// showing it.
  final bool isDownload;

  @override
  List<String> get _path => ['qr'];

  @override
  ({String target, Option<String> itemId}) get _described =>
      (target: 'qr', itemId: const Option.none());

  @override
  Map<String, Object> get _parameters => {
    'text': text,
    if (size case Some(:final value)) 'size': '$value',
    if (margin case Some(:final value)) 'margin': '$value',
    if (isDownload) 'download': 'true',
  };

  @override
  Future<Uint8List> _read(Avatars avatars) => avatars.getQR(
    text: text,
    size: size.toNullable(),
    margin: margin.toNullable(),
    download: isDownload ? true : null,
  );
}

/// The icon of a site, as the site gives it.
///
/// The server fetches it, and only from a public address: not from
/// `localhost` or a host it does not know. It does not follow redirects.
final class FaviconImage extends AvatarImage {
  /// Creates a [FaviconImage].
  const FaviconImage(this.site);

  /// The address of the site, such as `https://flutter.dev`.
  final Uri site;

  @override
  List<String> get _path => ['favicon'];

  @override
  ({String target, Option<String> itemId}) get _described =>
      (target: 'favicon', itemId: const Option.none());

  @override
  Map<String, Object> get _parameters => {'url': '$site'};

  @override
  Future<Uint8List> _read(Avatars avatars) => avatars.getFavicon(url: '$site');
}

/// An image from another site, fetched and resized by the server: 400 by
/// 400 pixels unless sized.
///
/// So an image of a site without TLS is shown over the server's TLS. The
/// server fetches it only from a public address and does not follow
/// redirects.
final class RemoteImage extends AvatarImage {
  /// Creates a [RemoteImage].
  const RemoteImage(
    this.address, {
    this.width = const Option.none(),
    this.height = const Option.none(),
  });

  /// The address of the image.
  final Uri address;

  /// The width in pixels, 0 to [maximumAvatarSize].
  final Option<int> width;

  /// The height in pixels, 0 to [maximumAvatarSize].
  final Option<int> height;

  @override
  List<String> get _path => ['image'];

  @override
  ({String target, Option<String> itemId}) get _described =>
      (target: 'image', itemId: const Option.none());

  @override
  Map<String, Object> get _parameters => {
    'url': '$address',
    ..._sized(width, height),
  };

  @override
  Future<Uint8List> _read(Avatars avatars) => avatars.getImage(
    url: '$address',
    width: width.toNullable(),
    height: height.toNullable(),
  );
}

/// A screenshot of a page, made by a browser on the server: of a viewport of
/// 1280 by 720 pixels unless set otherwise.
///
/// The server opens the page as a guest, only at a public address.
///
/// Two settings of the SDK are not offered here. The time zone: the SDK
/// writes its name in lower case, and server 2.7 takes only the name as IANA
/// writes it, so such a screenshot fails. The headers the browser sends: the
/// SDK puts them into the query of a GET request as a map, which it cannot
/// encode.
final class ScreenshotImage extends AvatarImage {
  /// Creates a [ScreenshotImage].
  const ScreenshotImage(
    this.page, {
    this.viewportWidth = const Option.none(),
    this.viewportHeight = const Option.none(),
    this.scale = const Option.none(),
    this.theme = const Option.none(),
    this.userAgent = const Option.none(),
    this.isFullPage = false,
    this.locale = const Option.none(),
    this.latitude = const Option.none(),
    this.longitude = const Option.none(),
    this.accuracy = const Option.none(),
    this.isTouch = false,
    this.permissions = const {},
    this.sleep = const Option.none(),
    this.width = const Option.none(),
    this.height = const Option.none(),
    this.quality = const Option.none(),
    this.output = const Option.none(),
  });

  /// The address of the page.
  final Uri page;

  /// The width of the browser window in pixels.
  final Option<int> viewportWidth;

  /// The height of the browser window in pixels.
  final Option<int> viewportHeight;

  /// The pixel ratio of the browser, such as 2 for a retina screen.
  final Option<double> scale;

  /// Whether the page is asked for its light or dark look.
  final Option<BrowserTheme> theme;

  /// The user agent the browser names itself with.
  final Option<String> userAgent;

  /// Whether the whole page is shot, not only what fits the window.
  final bool isFullPage;

  /// The language of the browser, such as `ru-RU`.
  final Option<String> locale;

  /// The latitude the browser says it is at.
  final Option<double> latitude;

  /// The longitude the browser says it is at.
  final Option<double> longitude;

  /// How sure the browser is of where it is, in metres.
  final Option<double> accuracy;

  /// Whether the browser has a touch screen.
  final bool isTouch;

  /// What the browser lets the page do, such as know where it is.
  final Set<BrowserPermission> permissions;

  /// How long to wait after the page loads, in seconds.
  final Option<int> sleep;

  /// The width of the result in pixels, 0 to [maximumAvatarSize].
  final Option<int> width;

  /// The height of the result in pixels, 0 to [maximumAvatarSize].
  final Option<int> height;

  /// The quality of the result, 0 to 100.
  final Option<int> quality;

  /// The format of the result.
  final Option<ImageFormat> output;

  @override
  List<String> get _path => ['screenshots'];

  @override
  ({String target, Option<String> itemId}) get _described =>
      (target: 'screenshot', itemId: const Option.none());

  @override
  Map<String, Object> get _parameters => {
    'url': '$page',
    if (viewportWidth case Some(:final value)) 'viewportWidth': '$value',
    if (viewportHeight case Some(:final value)) 'viewportHeight': '$value',
    if (scale case Some(:final value)) 'scale': '$value',
    if (theme case Some(:final value)) 'theme': value.value,
    if (userAgent case Some(:final value)) 'userAgent': value,
    if (isFullPage) 'fullpage': 'true',
    if (locale case Some(:final value)) 'locale': value,
    if (latitude case Some(:final value)) 'latitude': '$value',
    if (longitude case Some(:final value)) 'longitude': '$value',
    if (accuracy case Some(:final value)) 'accuracy': '$value',
    if (isTouch) 'touch': 'true',
    if (permissions.isNotEmpty)
      'permissions': [for (final permission in permissions) permission.value],
    if (sleep case Some(:final value)) 'sleep': '$value',
    ..._sized(width, height, quality),
    if (output case Some(:final value)) 'output': value.value,
  };

  @override
  Future<Uint8List> _read(Avatars avatars) => avatars.getScreenshot(
    url: '$page',
    viewportWidth: viewportWidth.toNullable(),
    viewportHeight: viewportHeight.toNullable(),
    scale: scale.toNullable(),
    theme: theme.toNullable(),
    userAgent: userAgent.toNullable(),
    fullpage: isFullPage ? true : null,
    locale: locale.toNullable(),
    latitude: latitude.toNullable(),
    longitude: longitude.toNullable(),
    accuracy: accuracy.toNullable(),
    touch: isTouch ? true : null,
    permissions: permissions.isEmpty ? null : permissions.toList(),
    sleep: sleep.toNullable(),
    width: width.toNullable(),
    height: height.toNullable(),
    quality: quality.toNullable(),
    output: output.toNullable(),
  );
}

/// Builds the direct link to [image]: an address that can be handed to
/// `Image.network`.
///
/// Nothing is requested: the link is put together from the endpoint and the
/// project of [client]. It carries no session, and needs none: the server
/// makes these images for anyone.
Uri avatarUrl({required Client client, required AvatarImage image}) =>
    switch (Uri.parse(client.endPoint)) {
      final endpoint => endpoint.replace(
        pathSegments: [
          ...endpoint.pathSegments.where((segment) => segment.isNotEmpty),
          'avatars',
          ...image._path,
        ],
        queryParameters: {
          'project': client.config['project'] ?? '',
          for (final MapEntry(:key, :value) in image._parameters.entries)
            value is List ? '$key[]' : key: value,
        },
      ),
    };

/// The images the server makes: flags, icons of browsers and cards,
/// initials, QR codes, favicons, images of other sites, screenshots.
///
/// The photo of a user is read through the client of the account.
class AvatarsClient {
  /// Creates an [AvatarsClient].
  ///
  /// The time limit bounds each read, the retry policy repeats one that
  /// failed for a passing reason, and the observer hears about every read.
  AvatarsClient({
    required this._avatars,
    this._observer = const Option.none(),
    this._timeout = const Some(defaultCallTimeout),
    this._retry = const Option.none(),
  });

  final Avatars _avatars;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  /// The direct link to [image], see [avatarUrl].
  Uri url(AvatarImage image) =>
      avatarUrl(client: _avatars.client, image: image);

  /// Reads [image] as the bytes of a picture.
  TaskEither<GetAvatarException, Uint8List> get(AvatarImage image) {
    final call = ClientCall(
      client: 'AvatarsClient',
      method: 'get',
      targetKind: CallTargetKind.avatars,
      target: image._described.target,
      itemId: image._described.itemId,
    );
    return TaskEither.tryCatch(
          () => image._read(_avatars),
          GetAvatarException.fromError,
        )
        .retried(_retry, _observer, call, within: _timeout)
        .timedOut(_timeout, GetAvatarTimedOut.new)
        .observed(_observer, call);
  }
}

/// The ways reading an image of [AvatarsClient] can fail.
sealed class GetAvatarException implements Exception {
  const GetAvatarException();

  /// Classifies an error thrown by the SDK call.
  static GetAvatarException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetAvatarNoConnection(),
        AppwriteException(code: 404) => const GetAvatarNotFound(),
        AppwriteException(code: 429) => const GetAvatarRateLimited(),
        AppwriteException(code: 400, :final message) => GetAvatarRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) => GetAvatarServerError(
          code,
        ),
        _ => GetAvatarUnexpected(error, stackTrace),
      };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time.
final class GetAvatarNoConnection extends GetAvatarException
    implements NoConnectionFailure {
  /// Creates a [GetAvatarNoConnection].
  const GetAvatarNoConnection();

  @override
  String toString() => 'GetAvatarNoConnection()';
}

/// No answer came within the time limit of the client.
final class GetAvatarTimedOut extends GetAvatarException
    implements TimedOutFailure {
  /// Creates a [GetAvatarTimedOut].
  const GetAvatarTimedOut();

  @override
  String toString() => 'GetAvatarTimedOut()';
}

/// The site has no such image, or no icon.
final class GetAvatarNotFound extends GetAvatarException {
  /// Creates a [GetAvatarNotFound].
  const GetAvatarNotFound();

  @override
  String toString() => 'GetAvatarNotFound()';
}

/// Too many requests: try again later.
final class GetAvatarRateLimited extends GetAvatarException
    implements RateLimitedFailure {
  /// Creates a [GetAvatarRateLimited].
  const GetAvatarRateLimited();

  @override
  String toString() => 'GetAvatarRateLimited()';
}

/// The server refused the request as invalid: a size out of range, or an
/// address that is not public.
final class GetAvatarRejected extends GetAvatarException {
  /// Creates a [GetAvatarRejected].
  const GetAvatarRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'GetAvatarRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetAvatarServerError extends GetAvatarException
    implements ServerErrorFailure {
  /// Creates a [GetAvatarServerError].
  const GetAvatarServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetAvatarServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetAvatarUnexpected extends GetAvatarException
    implements UnexpectedFailure {
  /// Creates a [GetAvatarUnexpected].
  const GetAvatarUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetAvatarUnexpected($error)';
}
