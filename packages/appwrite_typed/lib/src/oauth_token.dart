import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/oauth_port_stub.dart'
    if (dart.library.io) 'package:appwrite_typed/src/oauth_port_io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

/// A one-time token for the account with [userId], which the server gave
/// after the user signed in at an OAuth provider, instead of a session.
///
/// Trade [tokenId] and [secret] for a session, here with
/// `signInWithCustomToken` or on a server of the application with
/// `createSession` of the server SDK, within a minute: the server takes the
/// secret for 60 seconds.
final class OAuthToken<I> {
  /// Creates an [OAuthToken].
  const OAuthToken({
    required this.userId,
    required this.tokenId,
    required this.secret,
  });

  /// The account the user signed in to.
  final I userId;

  /// The id of the token. A server older than 2.8 does not send it: then it
  /// is the id of the account, which the server takes in its place.
  final String tokenId;

  /// The secret to trade for a session.
  final String secret;

  @override
  String toString() => 'OAuthToken(userId: $userId)';
}

/// Opens [url] in the browser of the system and gives the address the
/// browser was sent back to, once it starts with [callbackUrlScheme].
///
/// Part of the machinery of the auth client; not exported from the package.
typedef BrowserSignIn =
    Future<String> Function({
      required String url,
      required String callbackUrlScheme,
    });

/// The [BrowserSignIn] of `flutter_web_auth_2`, which the SDK uses too.
Future<String> signInInBrowser({
  required String url,
  required String callbackUrlScheme,
}) => FlutterWebAuth2.authenticate(
  url: url,
  callbackUrlScheme: callbackUrlScheme,
  options: const FlutterWebAuth2Options(useWebview: false),
);

/// Where the server sends the browser back to, and what the browser
/// watches for: the address of the application on this platform.
///
/// Part of the machinery of the auth client; not exported from the package.
typedef OAuthReturn = ({String address, String callbackUrlScheme});

/// The [OAuthReturn] of the project [project] on this platform, as the SDK
/// picks it: the page `auth.html` of the application on the web, a free
/// port of the loopback address on Windows and Linux, and the scheme
/// `appwrite-callback-<project id>` elsewhere.
Future<OAuthReturn> oauthReturnOf(String project) async {
  if (kIsWeb) {
    final page = Uri.base.resolve('/auth.html').toString();
    return (address: page, callbackUrlScheme: 'appwrite-callback-$project');
  }
  if (defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux) {
    final loopback = 'http://localhost:${await freeLoopbackPort()}/';
    return (address: loopback, callbackUrlScheme: loopback);
  }
  final scheme = 'appwrite-callback-$project';
  return (address: '$scheme://oauth', callbackUrlScheme: scheme);
}

/// Reads the user id, the token id and the secret out of the address the
/// server sent the browser back to. Throws what the server said went wrong,
/// as the SDK does, when it sent an error instead.
///
/// A server older than 2.8 sends no token id: the user id stands in for it.
({String userId, String tokenId, String secret}) oauthTokenIn(Uri back) {
  final query = back.queryParameters;
  if (query case {
    'userId': final userId,
    'secret': final secret,
  } when userId.isNotEmpty && secret.isNotEmpty) {
    return (
      userId: userId,
      tokenId: switch (query['tokenId']) {
        final String tokenId when tokenId.isNotEmpty => tokenId,
        _ => userId,
      },
      secret: secret,
    );
  }
  final error = query['error'];
  if (error != null && error.isNotEmpty) {
    final parsed = switch (_json(error)) {
      final Map<String, dynamic> map => map,
      _ => throw AppwriteException(error),
    };
    throw AppwriteException(
      '${parsed['message'] ?? error}',
      switch (parsed['code']) {
        final int code => code,
        final Object code => int.tryParse('$code'),
        null => null,
      },
      parsed['type']?.toString(),
      error,
    );
  }
  throw AppwriteException(
    'The server sent the browser back without a token: $back',
  );
}

Object? _json(String text) {
  try {
    return jsonDecode(text);
  } on FormatException {
    return null;
  }
}
