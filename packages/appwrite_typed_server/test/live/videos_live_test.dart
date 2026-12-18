// Takes a file through the whole life of a video with a key, as a function
// would: the video, a rendition by a video profile, the HLS manifest and the
// timeline, a caption track, and deleting it all (Appwrite 2.8 or later).
//
// Skipped unless APPWRITE_API_KEY is set; the key needs the scopes of videos,
// files and the project. The test uploads `fixtures/clip.mp4` (160×120,
// 3 s) and a WebVTT file to the bucket `images`, makes a video profile
// `live<run>`, and deletes the video, the files and the profile at the end.
@Timeout(Duration(minutes: 4))
library;

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

const _bucket = 'images';

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

/// Reads [read] until [done] holds, for at most two minutes.
Future<T> _until<T>(Future<T> Function() read, bool Function(T) done) async {
  final deadline = DateTime.now().add(const Duration(minutes: 2));
  while (true) {
    final value = await read();
    if (done(value) || DateTime.now().isAfter(deadline)) return value;
    await Future<void>.delayed(const Duration(seconds: 2));
  }
}

void main() {
  final run = DateTime.now().millisecondsSinceEpoch;
  final videoId = VideoId('srv-$run');
  final clipId = 'srvclip-$run';
  final subtitlesId = 'srvsubs-$run';
  final profileId = 'live$run';
  late Storage storage;
  late Project project;
  late VideosClient videos;

  setUpAll(() async {
    if (_key == null) return;
    final client = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    ).client;
    storage = Storage(client);
    project = Project(client);
    videos = VideosClient(videos: Videos(client));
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
        bytes: utf8.encode('WEBVTT\n\n00:00:00.000 --> 00:00:03.000\nHello\n'),
        filename: 'subs.vtt',
      ),
    );
    await project.createVideoProfile(
      profileId: profileId,
      name: 'Live test 120p',
      videoBitRate: 200000,
      audioBitRate: 64000,
      width: 160,
      height: 120,
    );
  });

  tearDownAll(() async {
    if (_key == null) return;
    await videos.delete(videoId).run();
    for (final file in [clipId, subtitlesId]) {
      try {
        await storage.deleteFile(bucketId: _bucket, fileId: file);
      } on AppwriteException catch (_) {}
    }
    try {
      await project.deleteVideoProfile(profileId: profileId);
    } on AppwriteException catch (_) {}
  });

  group('videos with a key', skip: _key == null ? 'no key' : null, () {
    test('a video made with a key has no permissions of its own', () async {
      final made = _right(
        await videos
            .create(
              source: VideoSource(bucketId: _bucket, fileId: clipId),
              videoId: Some(videoId),
            )
            .run(),
      );
      expect(made.permissions, isEmpty);

      final video = await _until(
        () async => _right(await videos.get(videoId).run()),
        (video) => video.timelineStatus == VideoTimelineStatus.ready,
      );
      expect(video.timelineStatus, VideoTimelineStatus.ready);
      expect((video.width, video.height), (160, 120));
      expect(
        _right(await videos.list(limit: 100).run()).items.map((v) => v.id),
        contains(videoId),
      );
    });

    test('a rendition is ordered, encoded, played and deleted', () async {
      final ordered = _right(
        await videos.createRendition(videoId, profileId: profileId).run(),
      );
      expect(ordered.profileId, profileId);
      expect(ordered.output, VideoOutput.hls);

      expect(
        _left(
          await videos.createRendition(videoId, profileId: profileId).run(),
        ),
        isA<CreateVideoRenditionAlreadyExists>(),
      );
      expect(
        _left(await videos.createRendition(videoId, profileId: 'nope').run()),
        isA<CreateVideoRenditionProfileNotFound>(),
      );
      expect(
        _left(
          await videos
              .createRendition(const VideoId('nope'), profileId: profileId)
              .run(),
        ),
        isA<CreateVideoRenditionVideoNotFound>(),
      );

      final rendition = await _until(
        () async =>
            _right(await videos.getRendition(videoId, ordered.id).run()),
        (rendition) => switch (rendition.status) {
          VideoRenditionStatus.ready ||
          VideoRenditionStatus.error ||
          VideoRenditionStatus.aborted => true,
          _ => false,
        },
      );
      expect(rendition.status, VideoRenditionStatus.ready);
      expect(rendition.size, greaterThan(0));

      final manifest = utf8.decode(
        _right(
          await videos
              .read(videoId, const VideoManifestLink(VideoManifest.hls))
              .run(),
        ),
      );
      expect(manifest, startsWith('#EXTM3U'));
      final timeline = utf8.decode(
        _right(await videos.read(videoId, const VideoTimelineLink()).run()),
      );
      expect(thumbnailIdsOf(timeline), isNotEmpty);

      _right(await videos.deleteRendition(videoId, ordered.id).run());
      expect(_right(await videos.getRenditions(videoId).run()).items, isEmpty);
    });

    test('a caption track is added and deleted with the key', () async {
      final added = _right(
        await videos
            .addCaption(
              videoId,
              source: VideoSource(bucketId: _bucket, fileId: subtitlesId),
              name: 'English',
              language: 'eng',
            )
            .run(),
      );
      final ready = await _until(
        () async => _right(await videos.getCaptions(videoId).run()).items,
        (captions) => captions.any(
          (caption) =>
              caption.id == added.id &&
              caption.status != VideoCaptionStatus.pending &&
              caption.status != VideoCaptionStatus.started,
        ),
      );
      expect(
        ready.singleWhere((caption) => caption.id == added.id).status,
        VideoCaptionStatus.ready,
      );
      _right(await videos.deleteCaption(videoId, added.id).run());
    });

    test('the video is deleted', () async {
      _right(await videos.delete(videoId).run());
      expect(_left(await videos.get(videoId).run()), isA<GetVideoNotFound>());
    });
  });
}
