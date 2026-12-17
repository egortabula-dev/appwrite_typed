// Checks the client of videos against a real Appwrite server (2.8 or
// later): a video made from a file of the bucket `images`, its timeline and
// thumbnails, a caption track, links for a player.
//
// Skipped unless APPWRITE_API_KEY is set. The key makes the account the test
// signs in with, and deletes it afterwards; the video and the files are made
// by that account and deleted by the test. A rendition can only be made with
// a key: the key makes a temporary video profile, encodes one rendition of the
// video against it, and deletes the profile afterwards.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

const _endpoint = 'https://appwrite.egortabula.dev/v1';
const _bucket = 'images';

Future<int> _asServer(
  String method,
  String path,
  String apiKey, {
  Map<String, dynamic>? body,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}

/// The JSON answer to [method] of [path] with the key, expecting [status].
Future<Map<String, dynamic>> _jsonAsServer(
  String method,
  String path,
  String apiKey, {
  required int status,
  Map<String, dynamic>? body,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    expect(response.statusCode, status, reason: text);
    return jsonDecode(text) as Map<String, dynamic>;
  } finally {
    client.close();
  }
}

/// The status code of opening [url] with no session, as a player would.
Future<int> _openAsGuest(Uri url) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(url)).close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

/// Reads [read] until [done] holds, for at most a minute.
Future<T> _until<T>(Future<T> Function() read, bool Function(T) done) async {
  final deadline = DateTime.now().add(const Duration(minutes: 1));
  while (true) {
    final value = await read();
    if (done(value) || DateTime.now().isAfter(deadline)) return value;
    await Future<void>.delayed(const Duration(seconds: 2));
  }
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  final skip = apiKey == null ? 'APPWRITE_API_KEY is not set' : null;

  group('videos', skip: skip, () {
    final run = DateTime.now().millisecondsSinceEpoch;
    final userId = AuthUserId('videos-$run');
    final email = 'videos-$run@example.com';
    const password = 'videos-Passw0rd';
    final videoId = VideoId('clip-$run');
    final clipId = 'clip-$run';
    final subtitlesId = 'subs-$run';
    final profileId = 'live$run';
    final client = Client().setEndpoint(_endpoint).setProject('testproject');
    late AuthClient auth;
    late Storage storage;
    late VideosClient videos;

    setUpAll(() async {
      _useRealServer();
      auth = AuthClient(
        realtime: Realtime(client),
        teams: Teams(client),
        account: Account(client),
      );
      storage = Storage(client);
      videos = VideosClient(videos: Videos(client));
      expect(
        await _asServer(
          'POST',
          '/users',
          apiKey!,
          body: {'userId': userId.value, 'email': email, 'password': password},
        ),
        201,
      );
      _right(
        await auth
            .signInWithEmailPassword(email: email, password: password)
            .run(),
      );
      await storage.createFile(
        bucketId: _bucket,
        fileId: clipId,
        file: InputFile.fromPath(
          path: 'test/live/fixtures/clip.mp4',
          filename: 'clip.mp4',
        ),
      );
      await storage.createFile(
        bucketId: _bucket,
        fileId: subtitlesId,
        file: InputFile.fromBytes(
          bytes: utf8.encode(
            'WEBVTT\n\n00:00:00.000 --> 00:00:02.000\nHello\n\n'
            '00:00:02.000 --> 00:00:03.000\nBye\n',
          ),
          filename: 'subs.vtt',
        ),
      );
    });

    tearDownAll(() async {
      await videos.delete(videoId).run();
      await _asServer('DELETE', '/project/videos/profiles/$profileId', apiKey!);
      for (final file in [clipId, subtitlesId]) {
        await _asServer(
          'DELETE',
          '/storage/buckets/$_bucket/files/$file',
          apiKey,
        );
      }
      await _asServer('DELETE', '/users/${userId.value}', apiKey);
      await auth.close();
    });

    test(
      'a video is made from a file, then the server looks into it',
      () async {
        final made = _right(
          await videos
              .create(
                source: VideoSource(bucketId: _bucket, fileId: clipId),
                videoId: Some(videoId),
              )
              .run(),
        );
        expect(made.name, 'clip.mp4');
        expect(made.permissions, contains('read("user:${userId.value}")'));

        final video = await _until(
          () async => _right(await videos.get(videoId).run()),
          (video) => video.timelineStatus == VideoTimelineStatus.ready,
        );

        expect(video.timelineStatus, VideoTimelineStatus.ready);
        expect((video.width, video.height), (160, 120));
        expect(video.duration.inSeconds, 3);
        expect(video.videoCodec, 'h264');
        expect(video.audioCodec, 'aac');

        final again = _left(
          await videos
              .create(
                source: VideoSource(bucketId: _bucket, fileId: clipId),
                videoId: Some(videoId),
              )
              .run(),
        );
        expect(again, isA<CreateVideoAlreadyExists>());
      },
    );

    test('a file that is not there, or not a video, is told apart', () async {
      expect(
        _left(
          await videos
              .create(
                source: const VideoSource(bucketId: _bucket, fileId: 'nope'),
              )
              .run(),
        ),
        isA<CreateVideoSourceNotFound>(),
      );
      expect(
        _left(
          await videos
              .create(
                source: VideoSource(bucketId: _bucket, fileId: subtitlesId),
              )
              .run(),
        ),
        isA<CreateVideoNotAVideo>(),
      );
    });

    test('the video is listed, renamed, and the codecs are read', () async {
      final page = _right(await videos.list(limit: 100).run());
      expect(page.items.map((video) => video.id), contains(videoId));
      expect(page.failures, isEmpty);

      final renamed = _right(
        await videos.update(videoId, name: const Some('Test clip')).run(),
      );
      expect(renamed.name, 'Test clip');

      final codecs = _right(await videos.getCodecs().run());
      expect(codecs.map((codec) => codec.id), contains(VideoCodecId.h264));
    });

    test('the timeline names thumbnails that can be read', () async {
      final timeline = utf8.decode(
        _right(await videos.read(videoId, const VideoTimelineLink()).run()),
      );
      expect(timeline, startsWith('WEBVTT'));
      final thumbnails = thumbnailIdsOf(timeline);
      expect(thumbnails, isNotEmpty);

      final picture = _right(
        await videos
            .read(
              videoId,
              VideoThumbnailLink(thumbnails.first, width: const Some(120)),
            )
            .run(),
      );
      expect(picture, isNotEmpty);
    });

    test('with no rendition there is no manifest', () async {
      expect(
        _right(await videos.getRenditions(videoId).run()).items,
        isEmpty,
      );
      expect(
        _left(
          await videos
              .read(videoId, const VideoManifestLink(VideoManifest.hls))
              .run(),
        ),
        isA<ReadVideoNotFound>(),
      );
    });

    test('a rendition made with the key is read, played and deleted by the '
        'client', () async {
      await _jsonAsServer(
        'POST',
        '/project/videos/profiles',
        apiKey!,
        status: 201,
        body: {
          'profileId': profileId,
          'name': 'Live test 120p',
          'videoBitRate': 200000,
          'audioBitRate': 64000,
          'width': 160,
          'height': 120,
        },
      );
      final made = await _jsonAsServer(
        'POST',
        '/videos/${videoId.value}/renditions',
        apiKey,
        status: 202,
        body: {'profileId': profileId, 'output': 'hls'},
      );
      final renditionId = VideoRenditionId(made[r'$id'] as String);

      final rendition = await _until(
        () async =>
            _right(await videos.getRendition(videoId, renditionId).run()),
        (rendition) => switch (rendition.status) {
          VideoRenditionStatus.ready ||
          VideoRenditionStatus.error ||
          VideoRenditionStatus.aborted => true,
          _ => false,
        },
      );
      expect(rendition.status, VideoRenditionStatus.ready);
      expect(rendition.profileId, profileId);
      expect(rendition.output, VideoOutput.hls);
      expect(rendition.codec, VideoCodecId.h264);
      expect((rendition.width, rendition.height), (160, 120));
      expect(rendition.endedAt.isSome(), isTrue);
      expect(
        _right(
          await videos.getRenditions(videoId).run(),
        ).items.map((rendition) => rendition.id),
        [renditionId],
      );

      final manifest = utf8.decode(
        _right(
          await videos
              .read(videoId, const VideoManifestLink(VideoManifest.hls))
              .run(),
        ),
      );
      expect(manifest, startsWith('#EXTM3U'));

      _right(await videos.deleteRendition(videoId, renditionId).run());
      expect(
        _left(await videos.getRendition(videoId, renditionId).run()),
        isA<GetVideoRenditionNotFound>(),
      );
      expect(
        _left(await videos.deleteRendition(videoId, renditionId).run()),
        isA<DeleteVideoRenditionNotFound>(),
      );
    });

    test('a caption track is added from a file, made, and deleted', () async {
      final added = _right(
        await videos
            .addCaption(
              videoId,
              source: VideoSource(bucketId: _bucket, fileId: subtitlesId),
              name: 'English',
              language: 'eng',
              isDefault: const Some(true),
            )
            .run(),
      );
      expect(added.isEmbedded, isFalse);

      final ready = await _until(
        () async => _right(await videos.getCaptions(videoId).run()).items,
        (captions) => captions.any(
          (caption) =>
              caption.status != VideoCaptionStatus.pending &&
              caption.status != VideoCaptionStatus.started,
        ),
      );
      final caption = ready.singleWhere((caption) => caption.id == added.id);
      expect(caption.status, VideoCaptionStatus.ready);
      expect(caption.language, 'eng');

      final renamed = _right(
        await videos
            .updateCaption(videoId, added.id, name: const Some('English (CC)'))
            .run(),
      );
      expect(renamed.name, 'English (CC)');

      _right(await videos.deleteCaption(videoId, added.id).run());
      expect(
        _left(await videos.deleteCaption(videoId, added.id).run()),
        isA<DeleteVideoCaptionNotFound>(),
      );
    });

    test('a link carries no session: a private video is not shown to a '
        'guest', () async {
      expect(
        await _openAsGuest(videos.url(videoId, const VideoTimelineLink())),
        anyOf(401, 404),
      );
    });

    test('the video is deleted, and then it is not found', () async {
      _right(await videos.delete(videoId).run());

      expect(_left(await videos.get(videoId).run()), isA<GetVideoNotFound>());
      expect(
        _left(await videos.delete(videoId).run()),
        isA<DeleteVideoNotFound>(),
      );
    });
  });
}
