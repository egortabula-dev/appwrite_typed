import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

/// The rendition the server describes for an order.
models.VideoRendition _rendition() => models.VideoRendition(
  $id: 'r1',
  $createdAt: '2026-12-17T23:40:00.000+00:00',
  $updatedAt: '2026-12-17T23:40:00.000+00:00',
  videoId: 'v1',
  profileId: 'p720',
  name: '1280x720-2500k',
  startedAt: '',
  endedAt: '',
  width: 1280,
  height: 720,
  videoBitRate: 2500000,
  audioBitRate: 128000,
  targetDuration: 6,
  status: enums.VideoRenditionStatus.pending,
  error: '',
  progress: 0,
  output: enums.VideoOutput.dash,
  codec: enums.VideoCodecId.h264,
  size: 0,
);

/// Videos that answer an order of a rendition with [_rendition], or throw
/// [error].
class _FakeVideos implements Videos {
  _FakeVideos({this.error});

  final Object? error;

  final orders = <String>[];

  @override
  final Client client = Client()
      .setEndpoint('https://example.com/v1')
      .setProject('p1');

  @override
  Future<models.VideoRendition> createRendition({
    required String videoId,
    required String profileId,
    required enums.VideoOutput output,
  }) async {
    orders.add('$videoId $profileId ${output.value}');
    if (error case final error?) throw error;
    return _rendition();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

void main() {
  group('createRendition', () {
    test('orders the rendition of a profile in an output', () async {
      // Arrange
      final sdk = _FakeVideos();
      final videos = VideosClient(videos: sdk);

      // Act
      final rendition = _right(
        await videos
            .createRendition(
              const VideoId('v1'),
              profileId: 'p720',
              output: VideoOutput.dash,
            )
            .run(),
      );

      // Assert
      expect(sdk.orders, ['v1 p720 dash']);
      expect(rendition.id, const VideoRenditionId('r1'));
      expect(rendition.status, VideoRenditionStatus.pending);
      expect(rendition.output, VideoOutput.dash);
      expect(rendition.startedAt, const None());
    });

    test('orders HLS by default', () async {
      // Arrange
      final sdk = _FakeVideos();

      // Act
      await VideosClient(
        videos: sdk,
      ).createRendition(const VideoId('v1'), profileId: 'p720').run();

      // Assert
      expect(sdk.orders, ['v1 p720 hls']);
    });

    for (final (code, type, expected) in [
      (404, 'video_not_found', isA<CreateVideoRenditionVideoNotFound>()),
      (
        404,
        'video_profile_not_found',
        isA<CreateVideoRenditionProfileNotFound>(),
      ),
      (
        409,
        'video_rendition_already_exists',
        isA<CreateVideoRenditionAlreadyExists>(),
      ),
      (400, 'video_codec_disabled', isA<CreateVideoRenditionUnsupported>()),
      (
        400,
        'video_codec_output_unsupported',
        isA<CreateVideoRenditionUnsupported>(),
      ),
      (401, 'general_unauthorized_scope', isA<CreateVideoRenditionForbidden>()),
      (
        429,
        'general_rate_limit_exceeded',
        isA<CreateVideoRenditionRateLimited>(),
      ),
      (400, 'general_argument_invalid', isA<CreateVideoRenditionRejected>()),
      (503, 'general_server_error', isA<CreateVideoRenditionServerError>()),
    ]) {
      test('answered with `$type` is ${expected.toString()}', () async {
        // Arrange
        final videos = VideosClient(
          videos: _FakeVideos(error: AppwriteException('', code, type, '{}')),
        );

        // Act
        final failure = _left(
          await videos
              .createRendition(const VideoId('v1'), profileId: 'p720')
              .run(),
        );

        // Assert
        expect(failure, expected);
      });
    }
  });

  test('a link for a player is made from the endpoint and the project', () {
    // Act
    final url = VideosClient(
      videos: _FakeVideos(),
    ).url(const VideoId('v1'), const VideoManifestLink(VideoManifest.hls));

    // Assert
    expect(
      '$url',
      'https://example.com/v1/videos/v1/outputs/hls/master.m3u8?project=p1',
    );
  });
}
