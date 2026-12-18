import 'dart:typed_data';

import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:fpdart/fpdart.dart';

/// The videos of the project, with a key: made from files of buckets, with
/// their renditions, caption tracks, manifests and thumbnail timeline.
///
/// The key reads and changes every video, whatever its permissions, and is
/// the only one that orders renditions ([createRendition]): the encodings a
/// player streams, made by the video profiles of the project. It needs the
/// scopes `videos.read` and `videos.write`.
class VideosClient {
  /// Creates a [VideosClient].
  ///
  /// The time limit bounds each call, the retry policy repeats a read that
  /// failed for a passing reason, and the observer hears about every call.
  const VideosClient({
    required Videos videos,
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _videos = videos,
       _observer = observer,
       _timeout = timeout,
       _retry = retry;

  final Videos _videos;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  /// Makes a video from the file [source].
  ///
  /// [name] defaults to the name of the file. Without [permissions] the
  /// video has none: the key reaches it, users do not. The server
  /// answers at once and looks into the file afterwards: read the video
  /// again to see its size, duration and [Video.timelineStatus].
  TaskEither<CreateVideoException, Video> create({
    required VideoSource source,
    Option<VideoId> videoId = const Option.none(),
    Option<String> name = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) =>
      _write(
        'create',
        videoId.map((id) => id.value),
        () => _videos.create(
          videoId: videoId.map((id) => id.value).getOrElse(ID.unique),
          bucketId: source.bucketId,
          fileId: source.fileId,
          name: name.toNullable(),
          permissions: permissions.toNullable(),
        ),
        createVideoExceptionOf,
        CreateVideoTimedOut.new,
      ).chainEither(
        (video) =>
            Video.fromMap(video.toMap()).mapLeft(CreateVideoMalformedVideo.new),
      );

  /// Reads the video with [videoId].
  TaskEither<GetVideoException, Video> get(VideoId videoId) =>
      _read(
        'get',
        Option.of(videoId.value),
        () => _videos.get(videoId: videoId.value),
        getVideoExceptionOf,
        GetVideoTimedOut.new,
      ).chainEither(
        (video) =>
            Video.fromMap(video.toMap()).mapLeft(GetVideoMalformedVideo.new),
      );

  /// Reads a page of the videos of the project, newest last.
  TaskEither<GetVideosException, PartialList<Video>> list({
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<VideoId> cursorAfter = const Option.none(),
    Option<VideoId> cursorBefore = const Option.none(),
    bool countTotal = true,
  }) =>
      _read(
        'list',
        const Option.none(),
        () => _videos.list(
          queries: _page(limit, offset, cursorAfter, cursorBefore),
          total: countTotal,
        ),
        getVideosExceptionOf,
        GetVideosTimedOut.new,
      ).map(
        (list) =>
            [
              for (final video in list.videos) Video.fromMap(video.toMap()),
            ].toPartialList(
              total: countTotal ? Option.of(list.total) : const Option.none(),
              ids: [for (final video in list.videos) video.$id],
              limit: limit,
            ),
      );

  /// Renames the video with [videoId], replaces its permissions, or both.
  TaskEither<UpdateVideoException, Video> update(
    VideoId videoId, {
    Option<String> name = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) => name.isNone() && permissions.isNone()
      ? TaskEither.left(const UpdateVideoNothingToUpdate())
      : _write(
          'update',
          Option.of(videoId.value),
          () => _videos.update(
            videoId: videoId.value,
            name: name.toNullable(),
            permissions: permissions.toNullable(),
          ),
          updateVideoExceptionOf,
          UpdateVideoTimedOut.new,
        ).chainEither(
          (video) => Video.fromMap(
            video.toMap(),
          ).mapLeft(UpdateVideoMalformedVideo.new),
        );

  /// Deletes the video with [videoId], with its renditions, caption tracks
  /// and thumbnails. The source file stays in its bucket.
  ///
  /// Refused with [DeleteVideoInProgress] while a rendition or the timeline
  /// is being made.
  TaskEither<DeleteVideoException, Unit> delete(VideoId videoId) => _write(
    'delete',
    Option.of(videoId.value),
    () async {
      await _videos.delete(videoId: videoId.value);
      return unit;
    },
    deleteVideoExceptionOf,
    DeleteVideoTimedOut.new,
  );

  /// The codecs the server encodes with, and the outputs of each.
  TaskEither<GetVideoCodecsException, List<VideoCodec>> getCodecs() =>
      _read(
        'getCodecs',
        const Option.none(),
        _videos.listCodecs,
        getVideoCodecsExceptionOf,
        GetVideoCodecsTimedOut.new,
      ).chainEither(
        (list) => Either.sequenceList([
          for (final codec in list.codecs) VideoCodec.fromMap(codec.toMap()),
        ]).mapLeft(GetVideoCodecsMalformedCodecs.new),
      );

  /// Reads a page of the renditions of the video with [videoId].
  TaskEither<GetVideoRenditionsException, PartialList<VideoRendition>>
  getRenditions(
    VideoId videoId, {
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<VideoRenditionId> cursorAfter = const Option.none(),
    Option<VideoRenditionId> cursorBefore = const Option.none(),
    bool countTotal = true,
  }) =>
      _read(
        'getRenditions',
        Option.of(videoId.value),
        () => _videos.listRenditions(
          videoId: videoId.value,
          queries: _page(limit, offset, cursorAfter, cursorBefore),
          total: countTotal,
        ),
        getVideoRenditionsExceptionOf,
        GetVideoRenditionsTimedOut.new,
      ).map(
        (list) =>
            [
              for (final rendition in list.renditions)
                VideoRendition.fromMap(rendition.toMap()),
            ].toPartialList(
              total: countTotal ? Option.of(list.total) : const Option.none(),
              ids: [for (final rendition in list.renditions) rendition.$id],
              limit: limit,
            ),
      );

  /// Reads the rendition [renditionId] of the video with [videoId].
  TaskEither<GetVideoRenditionException, VideoRendition> getRendition(
    VideoId videoId,
    VideoRenditionId renditionId,
  ) =>
      _read(
        'getRendition',
        Option.of(videoId.value),
        () => _videos.getRendition(
          videoId: videoId.value,
          renditionId: renditionId.value,
        ),
        getVideoRenditionExceptionOf,
        GetVideoRenditionTimedOut.new,
      ).chainEither(
        (rendition) => VideoRendition.fromMap(
          rendition.toMap(),
        ).mapLeft(GetVideoRenditionMalformedRendition.new),
      );

  /// Orders a rendition of the video [videoId] by the video profile
  /// [profileId] of the project, packed for [output].
  ///
  /// The server answers at once and encodes it afterwards: read it with
  /// [getRendition] until [VideoRendition.status] is `ready`. Encoding
  /// spends the compute of the project. Video profiles are made in the
  /// console.
  TaskEither<CreateVideoRenditionException, VideoRendition> createRendition(
    VideoId videoId, {
    required String profileId,
    VideoOutput output = VideoOutput.hls,
  }) =>
      _write(
        'createRendition',
        Option.of(videoId.value),
        () => _videos.createRendition(
          videoId: videoId.value,
          profileId: profileId,
          output: enums.VideoOutput.values.byName(output.name),
        ),
        createVideoRenditionExceptionOf,
        CreateVideoRenditionTimedOut.new,
      ).chainEither(
        (rendition) => VideoRendition.fromMap(
          rendition.toMap(),
        ).mapLeft(CreateVideoRenditionMalformedRendition.new),
      );

  /// Deletes the rendition [renditionId] of the video with [videoId].
  TaskEither<DeleteVideoRenditionException, Unit> deleteRendition(
    VideoId videoId,
    VideoRenditionId renditionId,
  ) => _write(
    'deleteRendition',
    Option.of(videoId.value),
    () async {
      await _videos.deleteRendition(
        videoId: videoId.value,
        renditionId: renditionId.value,
      );
      return unit;
    },
    deleteVideoRenditionExceptionOf,
    DeleteVideoRenditionTimedOut.new,
  );

  /// Adds a caption track to the video with [videoId] from the WebVTT or
  /// SubRip file [source].
  ///
  /// [language] is an ISO 639-2 code, such as `eng` or `rus`. The server
  /// answers at once and makes the track afterwards: read it again to see
  /// [VideoCaption.status] become `ready`.
  TaskEither<CreateVideoCaptionException, VideoCaption> addCaption(
    VideoId videoId, {
    required VideoSource source,
    required String name,
    required String language,
    Option<bool> isDefault = const Option.none(),
  }) =>
      _write(
        'addCaption',
        Option.of(videoId.value),
        () => _videos.createCaption(
          videoId: videoId.value,
          bucketId: source.bucketId,
          fileId: source.fileId,
          name: name,
          language: language,
          xdefault: isDefault.toNullable(),
        ),
        createVideoCaptionExceptionOf,
        CreateVideoCaptionTimedOut.new,
      ).chainEither(
        (caption) => VideoCaption.fromMap(
          caption.toMap(),
        ).mapLeft(CreateVideoCaptionMalformedCaption.new),
      );

  /// Reads a page of the caption tracks of the video with [videoId].
  TaskEither<GetVideoCaptionsException, PartialList<VideoCaption>> getCaptions(
    VideoId videoId, {
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<VideoCaptionId> cursorAfter = const Option.none(),
    Option<VideoCaptionId> cursorBefore = const Option.none(),
    bool countTotal = true,
  }) =>
      _read(
        'getCaptions',
        Option.of(videoId.value),
        () => _videos.listCaptions(
          videoId: videoId.value,
          queries: _page(limit, offset, cursorAfter, cursorBefore),
          total: countTotal,
        ),
        getVideoCaptionsExceptionOf,
        GetVideoCaptionsTimedOut.new,
      ).map(
        (list) =>
            [
              for (final caption in list.captions)
                VideoCaption.fromMap(caption.toMap()),
            ].toPartialList(
              total: countTotal ? Option.of(list.total) : const Option.none(),
              ids: [for (final caption in list.captions) caption.$id],
              limit: limit,
            ),
      );

  /// Changes the caption track [captionId] of the video with [videoId]:
  /// renames it, gives it another language, makes it the default, or
  /// replaces its file.
  TaskEither<UpdateVideoCaptionException, VideoCaption> updateCaption(
    VideoId videoId,
    VideoCaptionId captionId, {
    Option<VideoSource> source = const Option.none(),
    Option<String> name = const Option.none(),
    Option<String> language = const Option.none(),
    Option<bool> isDefault = const Option.none(),
  }) =>
      source.isNone() &&
          name.isNone() &&
          language.isNone() &&
          isDefault.isNone()
      ? TaskEither.left(const UpdateVideoCaptionNothingToUpdate())
      : _write(
          'updateCaption',
          Option.of(videoId.value),
          () => _videos.updateCaption(
            videoId: videoId.value,
            captionId: captionId.value,
            bucketId: source.map((file) => file.bucketId).toNullable(),
            fileId: source.map((file) => file.fileId).toNullable(),
            name: name.toNullable(),
            language: language.toNullable(),
            xdefault: isDefault.toNullable(),
          ),
          updateVideoCaptionExceptionOf,
          UpdateVideoCaptionTimedOut.new,
        ).chainEither(
          (caption) => VideoCaption.fromMap(
            caption.toMap(),
          ).mapLeft(UpdateVideoCaptionMalformedCaption.new),
        );

  /// Deletes the caption track [captionId] of the video with [videoId]. A
  /// track found in the source of the video does not come back.
  TaskEither<DeleteVideoCaptionException, Unit> deleteCaption(
    VideoId videoId,
    VideoCaptionId captionId,
  ) => _write(
    'deleteCaption',
    Option.of(videoId.value),
    () async {
      await _videos.deleteCaption(
        videoId: videoId.value,
        captionId: captionId.value,
      );
      return unit;
    },
    deleteVideoCaptionExceptionOf,
    DeleteVideoCaptionTimedOut.new,
  );

  /// Reads [link] of the video with [videoId] with the key: a manifest, the
  /// thumbnail timeline or a thumbnail.
  ///
  /// A player usually opens [url] instead; this is for a function that
  /// looks at the timeline or hands the bytes on itself. [thumbnailIdsOf] finds the
  /// thumbnails the timeline names.
  TaskEither<ReadVideoException, Uint8List> read(
    VideoId videoId,
    VideoLink link,
  ) => _read(
    'read',
    Option.of(videoId.value),
    () => switch (link) {
      VideoManifestLink(manifest: VideoManifest.hls) => _videos.getHlsManifest(
        videoId: videoId.value,
      ),
      VideoManifestLink(manifest: VideoManifest.dash) =>
        _videos.getDashManifest(videoId: videoId.value),
      VideoManifestLink(manifest: VideoManifest.cmafHls) =>
        _videos.getCmafHlsManifest(videoId: videoId.value),
      VideoManifestLink(manifest: VideoManifest.cmafDash) =>
        _videos.getCmafDashManifest(videoId: videoId.value),
      VideoCaptionLink(:final captionId, :final output) =>
        _videos.getCaptionManifest(
          videoId: videoId.value,
          output: enums.VideoOutput.values.byName(output.name),
          captionId: captionId.value,
        ),
      VideoTimelineLink() => _videos.getTimeline(videoId: videoId.value),
      VideoThumbnailLink(:final thumbnailId, :final width, :final height) =>
        _videos.getThumbnail(
          videoId: videoId.value,
          thumbnailId: thumbnailId,
          width: width.toNullable(),
          height: height.toNullable(),
        ),
    },
    readVideoExceptionOf,
    ReadVideoTimedOut.new,
  );

  /// The direct link to [link] of the video with [videoId], for a player.
  /// See [videoUrlOf]: it carries no session.
  Uri url(VideoId videoId, VideoLink link) => videoUrlOf(
    endpoint: _videos.client.endPoint,
    project: _videos.client.config['project'] ?? '',
    videoId: videoId,
    link: link,
  );

  List<String> _page(
    int limit,
    Option<int> offset,
    Option<Object> cursorAfter,
    Option<Object> cursorBefore,
  ) => [
    Query.limit(limit),
    if (offset case Some(:final value)) Query.offset(value),
    if (cursorAfter case Some(:final value)) Query.cursorAfter('$value'),
    if (cursorBefore case Some(:final value)) Query.cursorBefore('$value'),
  ];

  ClientCall _call(String method, Option<String> itemId) => ClientCall(
    client: 'VideosClient',
    method: method,
    targetKind: CallTargetKind.videos,
    target: 'videos',
    itemId: itemId,
  );

  TaskEither<L, R> _read<L, R>(
    String method,
    Option<String> itemId,
    Future<R> Function() run,
    L Function(Object error, StackTrace stackTrace) classify,
    L Function() timedOut,
  ) {
    final call = _call(method, itemId);
    return TaskEither.tryCatch(run, classify)
        .retried(_retry, _observer, call, within: _timeout)
        .timedOut(_timeout, timedOut)
        .observed(_observer, call);
  }

  TaskEither<L, R> _write<L, R>(
    String method,
    Option<String> itemId,
    Future<R> Function() run,
    L Function(Object error, StackTrace stackTrace) classify,
    L Function() timedOut,
  ) {
    final call = _call(method, itemId);
    return TaskEither.tryCatch(
      run,
      classify,
    ).timedOut(_timeout, timedOut).observed(_observer, call);
  }
}

/// What an error thrown by making a video means.
CreateVideoException createVideoExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const CreateVideoNoConnection(),
  AppwriteException(type: 'video_already_exists') =>
    const CreateVideoAlreadyExists(),
  AppwriteException(
    type: 'storage_file_not_found' || 'storage_bucket_not_found',
  ) =>
    const CreateVideoSourceNotFound(),
  AppwriteException(type: 'video_not_valid') => const CreateVideoNotAVideo(),
  AppwriteException(code: 401 || 403) => const CreateVideoForbidden(),
  AppwriteException(code: 429) => const CreateVideoRateLimited(),
  AppwriteException(code: 400, :final message) => CreateVideoRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => CreateVideoServerError(
    code,
  ),
  _ => CreateVideoUnexpected(error, stackTrace),
};

/// What an error thrown by ordering a rendition means.
CreateVideoRenditionException createVideoRenditionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const CreateVideoRenditionNoConnection(),
  AppwriteException(type: 'video_not_found') =>
    const CreateVideoRenditionVideoNotFound(),
  AppwriteException(type: 'video_profile_not_found') =>
    const CreateVideoRenditionProfileNotFound(),
  AppwriteException(type: 'video_rendition_already_exists') =>
    const CreateVideoRenditionAlreadyExists(),
  AppwriteException(
    type: 'video_codec_disabled' || 'video_codec_output_unsupported',
  ) =>
    const CreateVideoRenditionUnsupported(),
  AppwriteException(code: 401 || 403) => const CreateVideoRenditionForbidden(),
  AppwriteException(code: 429) => const CreateVideoRenditionRateLimited(),
  AppwriteException(code: 400, :final message) => CreateVideoRenditionRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    CreateVideoRenditionServerError(code),
  _ => CreateVideoRenditionUnexpected(error, stackTrace),
};

/// What an error thrown by reading a video means.
GetVideoException getVideoExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const GetVideoNoConnection(),
      AppwriteException(type: 'video_not_found') => const GetVideoNotFound(),
      AppwriteException(code: 401 || 403) => const GetVideoForbidden(),
      AppwriteException(code: 429) => const GetVideoRateLimited(),
      AppwriteException(serverErrorCode: final code?) => GetVideoServerError(
        code,
      ),
      _ => GetVideoUnexpected(error, stackTrace),
    };

/// What an error thrown by reading a page of videos means.
GetVideosException getVideosExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const GetVideosNoConnection(),
      AppwriteException(code: 401 || 403) => const GetVideosForbidden(),
      AppwriteException(code: 429) => const GetVideosRateLimited(),
      AppwriteException(code: 400, :final message) => GetVideosRejected(
        Option.fromNullable(message),
      ),
      AppwriteException(serverErrorCode: final code?) => GetVideosServerError(
        code,
      ),
      _ => GetVideosUnexpected(error, stackTrace),
    };

/// What an error thrown by changing a video means.
UpdateVideoException updateVideoExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateVideoNoConnection(),
  AppwriteException(type: 'video_not_found') => const UpdateVideoNotFound(),
  AppwriteException(code: 401 || 403) => const UpdateVideoForbidden(),
  AppwriteException(code: 429) => const UpdateVideoRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateVideoRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => UpdateVideoServerError(
    code,
  ),
  _ => UpdateVideoUnexpected(error, stackTrace),
};

/// What an error thrown by deleting a video means.
DeleteVideoException deleteVideoExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteVideoNoConnection(),
  AppwriteException(type: 'video_not_found') => const DeleteVideoNotFound(),
  AppwriteException(
    type: 'video_rendition_in_progress' || 'video_timeline_in_progress',
  ) =>
    const DeleteVideoInProgress(),
  AppwriteException(code: 401 || 403) => const DeleteVideoForbidden(),
  AppwriteException(code: 429) => const DeleteVideoRateLimited(),
  AppwriteException(serverErrorCode: final code?) => DeleteVideoServerError(
    code,
  ),
  _ => DeleteVideoUnexpected(error, stackTrace),
};

/// What an error thrown by reading the codecs of the server means.
GetVideoCodecsException getVideoCodecsExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetVideoCodecsNoConnection(),
  AppwriteException(code: 401 || 403) => const GetVideoCodecsForbidden(),
  AppwriteException(code: 429) => const GetVideoCodecsRateLimited(),
  AppwriteException(serverErrorCode: final code?) => GetVideoCodecsServerError(
    code,
  ),
  _ => GetVideoCodecsUnexpected(error, stackTrace),
};

/// What an error thrown by reading the renditions of a video means.
GetVideoRenditionsException getVideoRenditionsExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetVideoRenditionsNoConnection(),
  AppwriteException(type: 'video_not_found') =>
    const GetVideoRenditionsNotFound(),
  AppwriteException(code: 401 || 403) => const GetVideoRenditionsForbidden(),
  AppwriteException(code: 429) => const GetVideoRenditionsRateLimited(),
  AppwriteException(code: 400, :final message) => GetVideoRenditionsRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    GetVideoRenditionsServerError(code),
  _ => GetVideoRenditionsUnexpected(error, stackTrace),
};

/// What an error thrown by reading a rendition means.
GetVideoRenditionException getVideoRenditionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetVideoRenditionNoConnection(),
  AppwriteException(type: 'video_not_found' || 'video_rendition_not_found') =>
    const GetVideoRenditionNotFound(),
  AppwriteException(code: 401 || 403) => const GetVideoRenditionForbidden(),
  AppwriteException(code: 429) => const GetVideoRenditionRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    GetVideoRenditionServerError(code),
  _ => GetVideoRenditionUnexpected(error, stackTrace),
};

/// What an error thrown by deleting a rendition means.
DeleteVideoRenditionException deleteVideoRenditionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteVideoRenditionNoConnection(),
  AppwriteException(type: 'video_not_found' || 'video_rendition_not_found') =>
    const DeleteVideoRenditionNotFound(),
  AppwriteException(type: 'video_rendition_in_progress') =>
    const DeleteVideoRenditionInProgress(),
  AppwriteException(code: 401 || 403) => const DeleteVideoRenditionForbidden(),
  AppwriteException(code: 429) => const DeleteVideoRenditionRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    DeleteVideoRenditionServerError(code),
  _ => DeleteVideoRenditionUnexpected(error, stackTrace),
};

/// What an error thrown by adding a caption track means.
CreateVideoCaptionException createVideoCaptionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const CreateVideoCaptionNoConnection(),
  AppwriteException(type: 'video_not_found') =>
    const CreateVideoCaptionVideoNotFound(),
  AppwriteException(
    type: 'storage_file_not_found' || 'storage_bucket_not_found',
  ) =>
    const CreateVideoCaptionSourceNotFound(),
  AppwriteException(type: 'video_caption_not_valid') =>
    const CreateVideoCaptionNotACaption(),
  AppwriteException(code: 401 || 403) => const CreateVideoCaptionForbidden(),
  AppwriteException(code: 429) => const CreateVideoCaptionRateLimited(),
  AppwriteException(code: 400, :final message) => CreateVideoCaptionRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    CreateVideoCaptionServerError(code),
  _ => CreateVideoCaptionUnexpected(error, stackTrace),
};

/// What an error thrown by reading the caption tracks of a video means.
GetVideoCaptionsException getVideoCaptionsExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetVideoCaptionsNoConnection(),
  AppwriteException(type: 'video_not_found') =>
    const GetVideoCaptionsNotFound(),
  AppwriteException(code: 401 || 403) => const GetVideoCaptionsForbidden(),
  AppwriteException(code: 429) => const GetVideoCaptionsRateLimited(),
  AppwriteException(code: 400, :final message) => GetVideoCaptionsRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    GetVideoCaptionsServerError(code),
  _ => GetVideoCaptionsUnexpected(error, stackTrace),
};

/// What an error thrown by changing a caption track means.
UpdateVideoCaptionException updateVideoCaptionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateVideoCaptionNoConnection(),
  AppwriteException(type: 'video_not_found' || 'video_caption_not_found') =>
    const UpdateVideoCaptionNotFound(),
  AppwriteException(
    type: 'storage_file_not_found' || 'storage_bucket_not_found',
  ) =>
    const UpdateVideoCaptionSourceNotFound(),
  AppwriteException(type: 'video_caption_not_valid') =>
    const UpdateVideoCaptionNotACaption(),
  AppwriteException(code: 401 || 403) => const UpdateVideoCaptionForbidden(),
  AppwriteException(code: 429) => const UpdateVideoCaptionRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateVideoCaptionRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    UpdateVideoCaptionServerError(code),
  _ => UpdateVideoCaptionUnexpected(error, stackTrace),
};

/// What an error thrown by deleting a caption track means.
DeleteVideoCaptionException deleteVideoCaptionExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteVideoCaptionNoConnection(),
  AppwriteException(type: 'video_not_found' || 'video_caption_not_found') =>
    const DeleteVideoCaptionNotFound(),
  AppwriteException(type: 'video_caption_in_progress') =>
    const DeleteVideoCaptionInProgress(),
  AppwriteException(code: 401 || 403) => const DeleteVideoCaptionForbidden(),
  AppwriteException(code: 429) => const DeleteVideoCaptionRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    DeleteVideoCaptionServerError(code),
  _ => DeleteVideoCaptionUnexpected(error, stackTrace),
};

/// What an error thrown by reading a manifest, the timeline or a thumbnail
/// means.
ReadVideoException readVideoExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const ReadVideoNoConnection(),
      AppwriteException(
        type: 'video_not_found' ||
            'video_rendition_not_found' ||
            'video_rendition_segment_not_found' ||
            'video_caption_not_found' ||
            'video_caption_segment_not_found' ||
            'video_timelines_not_found' ||
            'video_thumbnail_not_found',
      ) =>
        const ReadVideoNotFound(),
      AppwriteException(code: 401 || 403) => const ReadVideoForbidden(),
      AppwriteException(code: 429) => const ReadVideoRateLimited(),
      AppwriteException(code: 400, :final message) => ReadVideoRejected(
        Option.fromNullable(message),
      ),
      AppwriteException(serverErrorCode: final code?) => ReadVideoServerError(
        code,
      ),
      _ => ReadVideoUnexpected(error, stackTrace),
    };
