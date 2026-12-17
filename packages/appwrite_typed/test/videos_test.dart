import 'dart:convert';
import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart' as enums;
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockVideos extends Mock implements Videos {}

class _MockClient extends Mock implements Client {}

models.Video _video({
  String id = 'v1',
  enums.VideoTimelineStatus timeline = enums.VideoTimelineStatus.ready,
  String timelineError = '',
}) => models.Video(
  $id: id,
  $createdAt: '2026-12-17T23:39:49.453+00:00',
  $updatedAt: '2026-12-17T23:39:50.895+00:00',
  $permissions: const ['read("user:u1")'],
  bucketId: 'images',
  fileId: 'f1',
  name: 'test.mp4',
  size: 58994,
  format: 'mov,mp4,m4a,3gp,3g2,mj2',
  duration: 4000,
  width: 320,
  height: 240,
  aspectRatio: '4:3',
  videoCodec: 'h264',
  videoFormat: 'H.264',
  videoFormatProfile: 'High',
  videoBitRate: 38712,
  videoFrameRate: 25,
  videoFrameRateMode: 'Constant',
  audioCodec: 'aac',
  audioFormat: 'AAC',
  audioBitRate: 69417,
  audioSampleRate: 44100,
  timelineStatus: timeline,
  timelineError: timelineError,
);

models.VideoCaption _caption({bool embedded = false}) => models.VideoCaption(
  $id: 'c1',
  $createdAt: '2026-12-17T23:40:00.000+00:00',
  $updatedAt: '2026-12-17T23:40:01.000+00:00',
  videoId: 'v1',
  bucketId: embedded ? '' : 'images',
  fileId: embedded ? '' : 'subs',
  name: 'English',
  language: 'eng',
  xdefault: true,
  embedded: embedded,
  targetDuration: 6,
  status: enums.VideoCaptionStatus.ready,
  error: '',
  size: 120,
);

models.VideoRendition _rendition() => models.VideoRendition(
  $id: 'r1',
  $createdAt: '2026-12-17T23:40:00.000+00:00',
  $updatedAt: '2026-12-17T23:41:00.000+00:00',
  videoId: 'v1',
  profileId: 'p720',
  name: '1280x720-2500k',
  startedAt: '2026-12-17T23:40:10.000+00:00',
  endedAt: '',
  width: 1280,
  height: 720,
  videoBitRate: 2500000,
  audioBitRate: 128000,
  targetDuration: 6,
  status: enums.VideoRenditionStatus.started,
  error: '',
  progress: 40,
  output: enums.VideoOutput.hls,
  codec: enums.VideoCodecId.h264,
  size: 0,
);

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

AppwriteException _error(int code, String type) =>
    AppwriteException('', code, type, '{}');

void main() {
  late _MockVideos sdk;
  late VideosClient videos;

  setUp(() {
    sdk = _MockVideos();
    videos = VideosClient(videos: sdk);
  });

  group('a video', () {
    test('is made from a file, with a new id unless one is given', () async {
      when(
        () => sdk.create(
          videoId: any(named: 'videoId'),
          bucketId: 'images',
          fileId: 'f1',
          name: any(named: 'name'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer((_) async => _video());

      final video = _right(
        await videos
            .create(
              source: const VideoSource(bucketId: 'images', fileId: 'f1'),
              videoId: const Some(VideoId('v1')),
            )
            .run(),
      );

      expect(video.id, const VideoId('v1'));
      expect(video.source, const VideoSource(bucketId: 'images', fileId: 'f1'));
      expect(video.duration, const Duration(seconds: 4));
      expect((video.width, video.height), (320, 240));
      expect(video.frameRate, 25);
      expect(video.timelineStatus, VideoTimelineStatus.ready);
      expect(video.timelineError, const Option<String>.none());
      verify(
        () => sdk.create(
          videoId: 'v1',
          bucketId: 'images',
          fileId: 'f1',
        ),
      ).called(1);
    });

    test('tells apart why it is not made', () async {
      Future<CreateVideoException> failure(AppwriteException error) async {
        when(
          () => sdk.create(
            videoId: any(named: 'videoId'),
            bucketId: any(named: 'bucketId'),
            fileId: any(named: 'fileId'),
            name: any(named: 'name'),
            permissions: any(named: 'permissions'),
          ),
        ).thenThrow(error);
        return _left(
          await videos
              .create(
                source: const VideoSource(bucketId: 'b', fileId: 'f'),
              )
              .run(),
        );
      }

      expect(
        await failure(_error(409, 'video_already_exists')),
        isA<CreateVideoAlreadyExists>(),
      );
      expect(
        await failure(_error(404, 'storage_file_not_found')),
        isA<CreateVideoSourceNotFound>(),
      );
      expect(
        await failure(_error(404, 'storage_bucket_not_found')),
        isA<CreateVideoSourceNotFound>(),
      );
      expect(
        await failure(_error(400, 'video_not_valid')),
        isA<CreateVideoNotAVideo>(),
      );
      expect(
        await failure(_error(401, 'user_unauthorized')),
        isA<CreateVideoForbidden>(),
      );
      expect(
        await failure(_error(400, 'general_argument_invalid')),
        isA<CreateVideoRejected>(),
      );
    });

    test('says why its timeline failed', () async {
      when(() => sdk.get(videoId: 'v1')).thenAnswer(
        (_) async => _video(
          timeline: enums.VideoTimelineStatus.error,
          timelineError: 'no frames',
        ),
      );

      final video = _right(await videos.get(const VideoId('v1')).run());

      expect(video.timelineStatus, VideoTimelineStatus.error);
      expect(video.timelineError, const Some('no frames'));
    });

    test('that is not there is not found', () async {
      when(
        () => sdk.get(videoId: 'v0'),
      ).thenThrow(_error(404, 'video_not_found'));

      expect(
        _left(await videos.get(const VideoId('v0')).run()),
        isA<GetVideoNotFound>(),
      );
    });

    test('is listed by pages', () async {
      when(
        () => sdk.list(
          queries: any(named: 'queries'),
          total: any(named: 'total'),
        ),
      ).thenAnswer(
        (_) async => models.VideoList(
          total: 3,
          videos: [
            _video(),
            _video(id: 'v2'),
          ],
        ),
      );

      final page = _right(
        await videos
            .list(limit: 2, cursorAfter: const Some(VideoId('v0')))
            .run(),
      );

      expect(page.items.map((video) => video.id), [
        const VideoId('v1'),
        const VideoId('v2'),
      ]);
      expect(page.total, const Some(3));
      expect(page.nextRowId, const Some('v2'));
      final queries =
          verify(
                () => sdk.list(
                  queries: captureAny(named: 'queries'),
                  total: true,
                ),
              ).captured.single
              as List<String>;
      expect(queries, [Query.limit(2), Query.cursorAfter('v0')]);
    });

    test('with nothing to change sends nothing', () async {
      expect(
        _left(await videos.update(const VideoId('v1')).run()),
        isA<UpdateVideoNothingToUpdate>(),
      );
      verifyNever(
        () => sdk.update(
          videoId: any(named: 'videoId'),
          name: any(named: 'name'),
          permissions: any(named: 'permissions'),
        ),
      );
    });

    test('is not deleted while something of it is being made', () async {
      for (final type in [
        'video_rendition_in_progress',
        'video_timeline_in_progress',
      ]) {
        when(() => sdk.delete(videoId: 'v1')).thenThrow(_error(409, type));
        expect(
          _left(await videos.delete(const VideoId('v1')).run()),
          isA<DeleteVideoInProgress>(),
        );
      }
    });
  });

  group('a caption track', () {
    test('is added from a file and read back', () async {
      when(
        () => sdk.createCaption(
          videoId: 'v1',
          bucketId: 'images',
          fileId: 'subs',
          name: 'English',
          language: 'eng',
          xdefault: true,
        ),
      ).thenAnswer((_) async => _caption());

      final caption = _right(
        await videos
            .addCaption(
              const VideoId('v1'),
              source: const VideoSource(bucketId: 'images', fileId: 'subs'),
              name: 'English',
              language: 'eng',
              isDefault: const Some(true),
            )
            .run(),
      );

      expect(caption.id, const VideoCaptionId('c1'));
      expect(
        caption.source,
        const Some(VideoSource(bucketId: 'images', fileId: 'subs')),
      );
      expect(caption.isDefault, isTrue);
      expect(caption.status, VideoCaptionStatus.ready);
    });

    test('found in the source of the video has no file', () async {
      when(
        () => sdk.listCaptions(
          videoId: 'v1',
          queries: any(named: 'queries'),
          total: any(named: 'total'),
        ),
      ).thenAnswer(
        (_) async => models.VideoCaptionList(
          total: 1,
          captions: [_caption(embedded: true)],
        ),
      );

      final page = _right(
        await videos.getCaptions(const VideoId('v1')).run(),
      );

      expect(page.items.single.isEmbedded, isTrue);
      expect(page.items.single.source, const Option<VideoSource>.none());
    });

    test('that is not a caption file is told apart', () async {
      when(
        () => sdk.createCaption(
          videoId: any(named: 'videoId'),
          bucketId: any(named: 'bucketId'),
          fileId: any(named: 'fileId'),
          name: any(named: 'name'),
          language: any(named: 'language'),
          xdefault: any(named: 'xdefault'),
        ),
      ).thenThrow(_error(400, 'video_caption_not_valid'));

      expect(
        _left(
          await videos
              .addCaption(
                const VideoId('v1'),
                source: const VideoSource(bucketId: 'b', fileId: 'f'),
                name: 'x',
                language: 'eng',
              )
              .run(),
        ),
        isA<CreateVideoCaptionNotACaption>(),
      );
    });

    test('with nothing to change sends nothing', () async {
      expect(
        _left(
          await videos
              .updateCaption(const VideoId('v1'), const VideoCaptionId('c1'))
              .run(),
        ),
        isA<UpdateVideoCaptionNothingToUpdate>(),
      );
    });

    test('is not deleted while it is being made', () async {
      when(
        () => sdk.deleteCaption(videoId: 'v1', captionId: 'c1'),
      ).thenThrow(_error(409, 'video_caption_in_progress'));

      expect(
        _left(
          await videos
              .deleteCaption(const VideoId('v1'), const VideoCaptionId('c1'))
              .run(),
        ),
        isA<DeleteVideoCaptionInProgress>(),
      );
    });
  });

  group('a rendition', () {
    test('is read with its progress', () async {
      when(
        () => sdk.getRendition(videoId: 'v1', renditionId: 'r1'),
      ).thenAnswer((_) async => _rendition());

      final rendition = _right(
        await videos
            .getRendition(const VideoId('v1'), const VideoRenditionId('r1'))
            .run(),
      );

      expect(rendition.status, VideoRenditionStatus.started);
      expect(rendition.progress, 40);
      expect(rendition.output, VideoOutput.hls);
      expect(rendition.codec, VideoCodecId.h264);
      expect(rendition.startedAt, isA<Some<DateTime>>());
      expect(rendition.endedAt, const Option<DateTime>.none());
    });

    test('that is not there is not found', () async {
      when(
        () => sdk.getRendition(videoId: 'v1', renditionId: 'r0'),
      ).thenThrow(_error(404, 'video_rendition_not_found'));

      expect(
        _left(
          await videos
              .getRendition(const VideoId('v1'), const VideoRenditionId('r0'))
              .run(),
        ),
        isA<GetVideoRenditionNotFound>(),
      );
    });
  });

  test('the codecs of the server are read', () async {
    when(sdk.listCodecs).thenAnswer(
      (_) async => models.VideoCodecList(
        total: 1,
        codecs: [
          models.VideoCodec(
            $id: 'h264',
            name: 'H.264',
            outputs: const [
              enums.VideoOutput.hls,
              enums.VideoOutput.dash,
              enums.VideoOutput.cmaf,
            ],
          ),
        ],
      ),
    );

    expect(_right(await videos.getCodecs().run()), const [
      VideoCodec(
        id: VideoCodecId.h264,
        name: 'H.264',
        outputs: [VideoOutput.hls, VideoOutput.dash, VideoOutput.cmaf],
      ),
    ]);
  });

  group('reading', () {
    test('the timeline gives the thumbnails it names', () async {
      const timeline =
          'WEBVTT\n\n00:00:00.000 --> 00:00:02.000\n'
          'thumbnails/t1?project=p#xywh=0,0,480,360\n\n'
          '00:00:02.000 --> 00:00:04.000\n'
          'thumbnails/t1?project=p#xywh=480,0,480,360\n\n'
          '00:00:04.000 --> 00:00:06.000\n'
          'thumbnails/t2?project=p#xywh=0,0,480,360\n';
      when(
        () => sdk.getTimeline(videoId: 'v1'),
      ).thenAnswer((_) async => Uint8List.fromList(utf8.encode(timeline)));

      final bytes = _right(
        await videos.read(const VideoId('v1'), const VideoTimelineLink()).run(),
      );

      expect(thumbnailIdsOf(utf8.decode(bytes)), ['t1', 't2']);
    });

    test('a manifest with no rendition is not found', () async {
      when(
        () => sdk.getHlsManifest(videoId: 'v1'),
      ).thenThrow(_error(404, 'video_rendition_not_found'));

      expect(
        _left(
          await videos
              .read(
                const VideoId('v1'),
                const VideoManifestLink(VideoManifest.hls),
              )
              .run(),
        ),
        isA<ReadVideoNotFound>(),
      );
    });

    test('a thumbnail asks for its size', () async {
      when(
        () => sdk.getThumbnail(
          videoId: 'v1',
          thumbnailId: 't1',
          width: 120,
        ),
      ).thenAnswer((_) async => Uint8List.fromList([1, 2]));

      expect(
        _right(
          await videos
              .read(
                const VideoId('v1'),
                const VideoThumbnailLink('t1', width: Some(120)),
              )
              .run(),
        ),
        [1, 2],
      );
    });
  });

  test('links are those of the project, for a player', () {
    final client = _MockClient();
    when(() => client.endPoint).thenReturn('https://example.com/v1');
    when(() => client.config).thenReturn({'project': 'p'});
    when(() => sdk.client).thenReturn(client);

    expect(
      videos.url(
        const VideoId('v1'),
        const VideoManifestLink(VideoManifest.cmafDash),
      ),
      Uri.parse(
        'https://example.com/v1/videos/v1/outputs/cmaf/master.mpd?project=p',
      ),
    );
    expect(
      videos.url(
        const VideoId('v1'),
        const VideoCaptionLink(VideoCaptionId('c1')),
      ),
      Uri.parse(
        'https://example.com/v1/videos/v1/outputs/hls/captions/c1/manifest?project=p',
      ),
    );
    expect(
      videos.url(
        const VideoId('v1'),
        const VideoThumbnailLink('t1', width: Some(120), height: Some(90)),
      ),
      Uri.parse(
        'https://example.com/v1/videos/v1/thumbnails/t1?project=p&width=120&height=90',
      ),
    );
  });
}
