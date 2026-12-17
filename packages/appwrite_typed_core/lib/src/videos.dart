import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// The id of a video.
extension type const VideoId(String value) implements Object {}

/// The id of a caption track of a video.
extension type const VideoCaptionId(String value) implements Object {}

/// The id of a rendition of a video: one encoding of it in one output.
extension type const VideoRenditionId(String value) implements Object {}

/// The file a video or a caption track is made from: a file of a bucket.
@immutable
final class VideoSource {
  /// Creates a [VideoSource].
  const VideoSource({required this.bucketId, required this.fileId});

  /// The id of the bucket that holds the file.
  final String bucketId;

  /// The id of the file in the bucket.
  final String fileId;

  @override
  bool operator ==(Object other) =>
      other is VideoSource &&
      other.bucketId == bucketId &&
      other.fileId == fileId;

  @override
  int get hashCode => Object.hash(bucketId, fileId);

  @override
  String toString() => 'VideoSource($bucketId/$fileId)';
}

/// Where the server is with the thumbnail timeline of a video.
enum VideoTimelineStatus {
  /// Waiting for the worker.
  pending,

  /// Being made.
  started,

  /// Made: the timeline and its thumbnails can be read.
  ready,

  /// Not made: the source has no video track.
  skipped,

  /// Failed; [Video.timelineError] says why.
  error,
}

/// Where the server is with a rendition.
enum VideoRenditionStatus {
  /// Waiting for the worker.
  pending,

  /// Being encoded; [VideoRendition.progress] says how far.
  started,

  /// Encoded, being stored.
  ended,

  /// Ready to play.
  ready,

  /// Failed; [VideoRendition.error] says why.
  error,

  /// Stopped; [VideoRendition.error] says why.
  aborted,
}

/// Where the server is with a caption track.
enum VideoCaptionStatus {
  /// Waiting for the worker.
  pending,

  /// Being made.
  started,

  /// Ready to play.
  ready,

  /// Failed; [VideoCaption.error] says why.
  error,

  /// Stopped; [VideoCaption.error] says why.
  aborted,
}

/// A streaming format a rendition is packaged into.
enum VideoOutput {
  /// HTTP Live Streaming: `.m3u8` playlists and MPEG-TS segments.
  hls,

  /// MPEG-DASH: an `.mpd` manifest.
  dash,

  /// CMAF: fMP4 segments that both an HLS and a DASH manifest point at.
  cmaf,
}

/// A codec the server encodes video with.
enum VideoCodecId {
  /// H.264 / AVC.
  h264,

  /// H.265 / HEVC.
  hevc,

  /// VP9.
  vp9,
}

/// A video made from a file of a bucket, with what the server found in the
/// file.
///
/// Until the server has looked into the file the numbers are zero and the
/// strings empty: [timelineStatus] is `pending` then.
@immutable
final class Video {
  /// Creates a [Video].
  const Video({
    required this.id,
    required this.name,
    required this.source,
    required this.size,
    required this.createdAt,
    required this.updatedAt,
    required this.permissions,
    required this.duration,
    required this.width,
    required this.height,
    required this.aspectRatio,
    required this.format,
    required this.videoCodec,
    required this.videoBitRate,
    required this.frameRate,
    required this.audioCodec,
    required this.audioBitRate,
    required this.audioSampleRate,
    required this.timelineStatus,
    required this.timelineError,
  });

  /// Reads a video from the map the SDK gives, `Video.toMap()`. A failure
  /// when a value cannot be read.
  static Either<MappingFailure, Video> fromMap(Map<String, dynamic> map) =>
      Either.tryCatch(
        () => Video(
          id: VideoId(map[r'$id'] as String),
          name: map['name'] as String,
          source: VideoSource(
            bucketId: map['bucketId'] as String,
            fileId: map['fileId'] as String,
          ),
          size: (map['size'] as num).toInt(),
          createdAt: DateTime.parse(map[r'$createdAt'] as String),
          updatedAt: DateTime.parse(map[r'$updatedAt'] as String),
          permissions: _strings(map[r'$permissions']),
          duration: Duration(milliseconds: (map['duration'] as num).toInt()),
          width: (map['width'] as num).toInt(),
          height: (map['height'] as num).toInt(),
          aspectRatio: map['aspectRatio'] as String,
          format: map['format'] as String,
          videoCodec: map['videoCodec'] as String,
          videoBitRate: (map['videoBitRate'] as num).toInt(),
          frameRate: (map['videoFrameRate'] as num).toDouble(),
          audioCodec: map['audioCodec'] as String,
          audioBitRate: (map['audioBitRate'] as num).toInt(),
          audioSampleRate: (map['audioSampleRate'] as num).toInt(),
          timelineStatus: VideoTimelineStatus.values.byName(
            map['timelineStatus'] as String,
          ),
          timelineError: _message(map['timelineError']),
        ),
        (error, stackTrace) => MappingFailure(
          itemId: '${map[r'$id']}',
          error: error,
          stackTrace: stackTrace,
        ),
      );

  /// The video id.
  final VideoId id;

  /// The name; by default the name of the source file.
  final String name;

  /// The file the video was made from.
  final VideoSource source;

  /// The size of the source file, in bytes.
  final int size;

  /// When the video was made.
  final DateTime createdAt;

  /// When the video was last changed.
  final DateTime updatedAt;

  /// The permissions of the video. Reading it is also what lets one play it.
  final List<String> permissions;

  /// How long it plays.
  final Duration duration;

  /// The width of the picture, in pixels; zero for audio.
  final int width;

  /// The height of the picture, in pixels; zero for audio.
  final int height;

  /// The aspect ratio, such as `16:9`; empty for audio.
  final String aspectRatio;

  /// The container format, such as `mov,mp4,m4a,3gp,3g2,mj2`.
  final String format;

  /// The codec of the picture in the source, such as `h264`.
  final String videoCodec;

  /// The bit rate of the picture, in bits per second.
  final int videoBitRate;

  /// Frames per second.
  final double frameRate;

  /// The codec of the sound in the source, such as `aac`.
  final String audioCodec;

  /// The bit rate of the sound, in bits per second.
  final int audioBitRate;

  /// The sample rate of the sound, in hertz.
  final int audioSampleRate;

  /// Where the server is with the thumbnail timeline.
  final VideoTimelineStatus timelineStatus;

  /// Why the timeline failed, when [timelineStatus] is `error`.
  final Option<String> timelineError;

  @override
  bool operator ==(Object other) =>
      other is Video &&
      other.id == id &&
      other.name == name &&
      other.source == source &&
      other.size == size &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      _sameStrings(other.permissions, permissions) &&
      other.duration == duration &&
      other.width == width &&
      other.height == height &&
      other.aspectRatio == aspectRatio &&
      other.format == format &&
      other.videoCodec == videoCodec &&
      other.videoBitRate == videoBitRate &&
      other.frameRate == frameRate &&
      other.audioCodec == audioCodec &&
      other.audioBitRate == audioBitRate &&
      other.audioSampleRate == audioSampleRate &&
      other.timelineStatus == timelineStatus &&
      other.timelineError == timelineError;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    source,
    updatedAt,
    duration,
    width,
    height,
    timelineStatus,
  );

  @override
  String toString() =>
      'Video(id: ${id.value}, name: $name, ${width}x$height, '
      '$duration, timeline: ${timelineStatus.name})';
}

/// One encoding of a video in one streaming output.
///
/// Renditions are made with a key or in the console, by a video profile of
/// the project; an app reads and deletes them.
@immutable
final class VideoRendition {
  /// Creates a [VideoRendition].
  const VideoRendition({
    required this.id,
    required this.videoId,
    required this.profileId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.startedAt,
    required this.endedAt,
    required this.width,
    required this.height,
    required this.videoBitRate,
    required this.audioBitRate,
    required this.output,
    required this.codec,
    required this.status,
    required this.error,
    required this.progress,
    required this.size,
  });

  /// Reads a rendition from the map the SDK gives, `VideoRendition.toMap()`.
  static Either<MappingFailure, VideoRendition> fromMap(
    Map<String, dynamic> map,
  ) => Either.tryCatch(
    () => VideoRendition(
      id: VideoRenditionId(map[r'$id'] as String),
      videoId: VideoId(map['videoId'] as String),
      profileId: map['profileId'] as String,
      name: map['name'] as String,
      createdAt: DateTime.parse(map[r'$createdAt'] as String),
      updatedAt: DateTime.parse(map[r'$updatedAt'] as String),
      startedAt: _time(map['startedAt']),
      endedAt: _time(map['endedAt']),
      width: (map['width'] as num).toInt(),
      height: (map['height'] as num).toInt(),
      videoBitRate: (map['videoBitRate'] as num).toInt(),
      audioBitRate: (map['audioBitRate'] as num).toInt(),
      output: VideoOutput.values.byName(map['output'] as String),
      codec: VideoCodecId.values.byName(map['codec'] as String),
      status: VideoRenditionStatus.values.byName(map['status'] as String),
      error: _message(map['error']),
      progress: (map['progress'] as num).toInt(),
      size: (map['size'] as num).toInt(),
    ),
    (error, stackTrace) => MappingFailure(
      itemId: '${map[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The rendition id.
  final VideoRenditionId id;

  /// The video it is a rendition of.
  final VideoId videoId;

  /// The video profile of the project it was encoded by.
  final String profileId;

  /// A name made of its size and bit rate.
  final String name;

  /// When it was asked for.
  final DateTime createdAt;

  /// When it last changed.
  final DateTime updatedAt;

  /// When encoding began, once it has.
  final Option<DateTime> startedAt;

  /// When encoding ended, once it has.
  final Option<DateTime> endedAt;

  /// The width of the picture, in pixels.
  final int width;

  /// The height of the picture, in pixels.
  final int height;

  /// The bit rate of the picture, in bits per second.
  final int videoBitRate;

  /// The bit rate of the sound, in bits per second.
  final int audioBitRate;

  /// The streaming output it is packaged into.
  final VideoOutput output;

  /// The codec it is encoded with.
  final VideoCodecId codec;

  /// Where the server is with it.
  final VideoRenditionStatus status;

  /// Why it failed or was stopped.
  final Option<String> error;

  /// How far encoding is, from 0 to 100.
  final int progress;

  /// The size it takes on the server, in bytes.
  final int size;

  @override
  bool operator ==(Object other) =>
      other is VideoRendition &&
      other.id == id &&
      other.videoId == videoId &&
      other.updatedAt == updatedAt &&
      other.status == status &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(id, videoId, updatedAt, status, progress);

  @override
  String toString() =>
      'VideoRendition(id: ${id.value}, ${output.name} ${codec.name} '
      '${width}x$height, ${status.name} $progress%)';
}

/// A caption track of a video: uploaded from a file, or found in the
/// source of the video.
@immutable
final class VideoCaption {
  /// Creates a [VideoCaption].
  const VideoCaption({
    required this.id,
    required this.videoId,
    required this.source,
    required this.name,
    required this.language,
    required this.isDefault,
    required this.isEmbedded,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
    required this.error,
    required this.size,
  });

  /// Reads a caption track from the map the SDK gives,
  /// `VideoCaption.toMap()`.
  static Either<MappingFailure, VideoCaption> fromMap(
    Map<String, dynamic> map,
  ) => Either.tryCatch(
    () => VideoCaption(
      id: VideoCaptionId(map[r'$id'] as String),
      videoId: VideoId(map['videoId'] as String),
      source: switch ((map['bucketId'] as String?, map['fileId'] as String?)) {
        (final bucketId?, final fileId?)
            when bucketId.isNotEmpty && fileId.isNotEmpty =>
          Option.of(VideoSource(bucketId: bucketId, fileId: fileId)),
        _ => const Option.none(),
      },
      name: map['name'] as String,
      language: map['language'] as String,
      isDefault: map['default'] as bool,
      isEmbedded: map['embedded'] as bool,
      createdAt: DateTime.parse(map[r'$createdAt'] as String),
      updatedAt: DateTime.parse(map[r'$updatedAt'] as String),
      status: VideoCaptionStatus.values.byName(map['status'] as String),
      error: _message(map['error']),
      size: (map['size'] as num).toInt(),
    ),
    (error, stackTrace) => MappingFailure(
      itemId: '${map[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The id of the track.
  final VideoCaptionId id;

  /// The video it belongs to.
  final VideoId videoId;

  /// The file it was made from; `None` for a track found in the source of
  /// the video.
  final Option<VideoSource> source;

  /// The name a player shows.
  final String name;

  /// The language, an ISO 639-2 code such as `eng` or `rus`.
  final String language;

  /// Whether players pick this track first.
  final bool isDefault;

  /// Whether the server found it in the source of the video. Such a track
  /// is found once: deleted, it does not come back.
  final bool isEmbedded;

  /// When it was added.
  final DateTime createdAt;

  /// When it last changed.
  final DateTime updatedAt;

  /// Where the server is with it.
  final VideoCaptionStatus status;

  /// Why it failed or was stopped.
  final Option<String> error;

  /// The size it takes on the server, in bytes.
  final int size;

  @override
  bool operator ==(Object other) =>
      other is VideoCaption &&
      other.id == id &&
      other.videoId == videoId &&
      other.source == source &&
      other.name == name &&
      other.language == language &&
      other.isDefault == isDefault &&
      other.isEmbedded == isEmbedded &&
      other.updatedAt == updatedAt &&
      other.status == status &&
      other.error == error;

  @override
  int get hashCode => Object.hash(id, videoId, name, language, updatedAt);

  @override
  String toString() =>
      'VideoCaption(id: ${id.value}, $language, $name, ${status.name})';
}

/// A codec the server encodes with, and the outputs it packages it into.
@immutable
final class VideoCodec {
  /// Creates a [VideoCodec].
  const VideoCodec({
    required this.id,
    required this.name,
    required this.outputs,
  });

  /// Reads a codec from the map the SDK gives, `VideoCodec.toMap()`.
  static Either<MappingFailure, VideoCodec> fromMap(Map<String, dynamic> map) =>
      Either.tryCatch(
        () => VideoCodec(
          id: VideoCodecId.values.byName(map[r'$id'] as String),
          name: map['name'] as String,
          outputs: [
            for (final output in map['outputs'] as List)
              VideoOutput.values.byName('$output'),
          ],
        ),
        (error, stackTrace) => MappingFailure(
          itemId: '${map[r'$id']}',
          error: error,
          stackTrace: stackTrace,
        ),
      );

  /// The codec.
  final VideoCodecId id;

  /// Its name, such as `H.264`.
  final String name;

  /// The outputs it can be packaged into.
  final List<VideoOutput> outputs;

  @override
  bool operator ==(Object other) =>
      other is VideoCodec &&
      other.id == id &&
      other.name == name &&
      _sameList(other.outputs, outputs);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(outputs));

  @override
  String toString() => 'VideoCodec(${id.name}, $outputs)';
}

/// A top manifest of a video: what a player is given to play it.
enum VideoManifest {
  /// The HLS master playlist of the `hls` renditions.
  hls('hls/master.m3u8'),

  /// The DASH manifest of the `dash` renditions.
  dash('dash/master.mpd'),

  /// The HLS master playlist of the `cmaf` renditions.
  cmafHls('cmaf/master.m3u8'),

  /// The DASH manifest of the `cmaf` renditions.
  cmafDash('cmaf/master.mpd');

  const VideoManifest(this.path);

  /// The path of the manifest under `outputs/` of the video.
  final String path;
}

/// What a link to a video gives.
sealed class VideoLink {
  const VideoLink();
}

/// A top manifest, for a player.
final class VideoManifestLink extends VideoLink {
  /// Creates a [VideoManifestLink].
  const VideoManifestLink(this.manifest);

  /// Which one.
  final VideoManifest manifest;
}

/// The manifest of a caption track in one output.
final class VideoCaptionLink extends VideoLink {
  /// Creates a [VideoCaptionLink].
  const VideoCaptionLink(this.captionId, {this.output = VideoOutput.hls});

  /// The track.
  final VideoCaptionId captionId;

  /// The output whose players read it.
  final VideoOutput output;
}

/// The thumbnail timeline: a WebVTT file that names a thumbnail for each
/// span of the video, for the preview over a seek bar.
final class VideoTimelineLink extends VideoLink {
  /// Creates a [VideoTimelineLink].
  const VideoTimelineLink();
}

/// One thumbnail of the timeline, by the id the timeline names it by.
final class VideoThumbnailLink extends VideoLink {
  /// Creates a [VideoThumbnailLink].
  const VideoThumbnailLink(
    this.thumbnailId, {
    this.width = const Option.none(),
    this.height = const Option.none(),
  });

  /// The id, from a line of the timeline such as
  /// `thumbnails/<id>?project=…#xywh=0,0,480,360`.
  final String thumbnailId;

  /// The width to scale it to, in pixels.
  final Option<int> width;

  /// The height to scale it to, in pixels.
  final Option<int> height;
}

/// The id of each thumbnail the [timeline] names, in order and once each.
///
/// The timeline is a WebVTT file; a thumbnail is often a sprite that several
/// spans show parts of (`#xywh=`).
List<String> thumbnailIdsOf(String timeline) => [
  ...{
    for (final match in RegExp(r'thumbnails/([^?#\s]+)').allMatches(timeline))
      match[1]!,
  },
];

/// Builds the direct link to [link] of the video [videoId] of the project
/// at [endpoint]: the address a player opens.
///
/// The link carries no session. A player that opens it reads as a guest, so
/// it plays when the video grants read to anyone or to guests and the
/// project lets guests play videos.
Uri videoUrlOf({
  required String endpoint,
  required String project,
  required VideoId videoId,
  required VideoLink link,
}) => switch (Uri.parse(endpoint)) {
  final base => base.replace(
    pathSegments: [
      ...base.pathSegments.where((segment) => segment.isNotEmpty),
      'videos',
      videoId.value,
      ...switch (link) {
        VideoManifestLink(:final manifest) => [
          'outputs',
          ...manifest.path.split('/'),
        ],
        VideoCaptionLink(:final captionId, :final output) => [
          'outputs',
          output.name,
          'captions',
          captionId.value,
          'manifest',
        ],
        VideoTimelineLink() => ['timeline'],
        VideoThumbnailLink(:final thumbnailId) => ['thumbnails', thumbnailId],
      },
    ],
    queryParameters: {
      'project': project,
      if (link case VideoThumbnailLink(width: Some(:final value)))
        'width': '$value',
      if (link case VideoThumbnailLink(height: Some(:final value)))
        'height': '$value',
    },
  ),
};

List<String> _strings(Object? list) => [
  for (final item in list as List? ?? const []) '$item',
];

Option<String> _message(Object? value) => switch (value) {
  final String text when text.isNotEmpty => Option.of(text),
  _ => const Option.none(),
};

Option<DateTime> _time(Object? value) => switch (value) {
  final String text when text.isNotEmpty => Option.of(DateTime.parse(text)),
  _ => const Option.none(),
};

bool _sameStrings(List<String> a, List<String> b) => _sameList(a, b);

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
