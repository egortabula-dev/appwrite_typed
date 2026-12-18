# Videos (Appwrite 2.8)

Videos made from files of a Storage bucket: the server probes the file,
builds a thumbnail timeline for the seek bar, encodes renditions for a player
(HLS, DASH, CMAF) and serves caption tracks. Read this file when the app
turns an uploaded file into a video, plays it, shows thumbnails or captions.
Needs Appwrite 2.8 or later and `appwrite_typed` 3.x (SDK `appwrite 29`).
On the server (`appwrite_typed_server`, SDK `dart_appwrite 32`) the same
`VideosClient` works with an API key and also orders renditions; in a
function it comes from `uses.videos`.

## Contents

- Create the client
- Make a video from a file
- Read, list, rename, delete
- Renditions
- Captions
- Links for a player and bytes: `VideoLink`, `url`, `read`
- Failures
- Server: renditions with a key, `uses.videos`
- Not supported / limits
- See also

## Create the client

Videos have no schema and are not in the spec. There is one hand-written
client per project:

```dart
final videos = VideosClient(
  videos: Videos(client),       // package:appwrite
  observer: Some(observer),     // optional, target `videos`, item = video id
  timeout: const Some(Duration(seconds: 20)),
  retry: const Some(RetryPolicy(attempts: 3)), // reads only
);
```

## Make a video from a file

Upload the file to a bucket first (storage.md), then:

```dart
final made = await videos
    .create(
      source: VideoSource(bucketId: 'images', fileId: file.id.value),
      videoId: Some(VideoId('intro')),   // default ID.unique()
      name: Some('intro.mp4'),               // default: the file name
      permissions: Some([Permission.read(Role.any())]), // default: creator only
    )
    .run();
```

The server answers at once and probes the file afterwards. Poll `get` until
`video.timelineStatus` is `ready` (or `error`, see `timelineError`) before
reading `duration`, `width`, `height`, codecs or the timeline.

## Read, list, rename, delete

```dart
videos.get(videoId);                                // Video
videos.list(limit: 25, cursorAfter: Some(lastId));  // PartialList<Video>
videos.update(videoId, name: Some('New name'));     // name and/or permissions
videos.delete(videoId);  // renditions, captions, thumbnails; the file stays
videos.getCodecs();      // codecs enabled on the server and their outputs
```

`update` with nothing to change returns `UpdateVideoNothingToUpdate`
without a request.

## Renditions

A rendition is one encode of the video against a project video profile
(size, bit rates, codec) in one output (`hls`, `dash`, `cmaf`). Only an API
key with `videos.write` can create renditions and profiles: encoding spends
the project's compute. The client reads and deletes them:

```dart
videos.getRenditions(videoId);             // PartialList<VideoRendition>
videos.getRendition(videoId, renditionId); // status, progress, size, error
videos.deleteRendition(videoId, renditionId);
```

Statuses: `pending`, `started`, `ended`, `ready`, `error`, `aborted`. While
no rendition exists there is no manifest: reading one gives
`ReadVideoNotFound`.

## Captions

```dart
final caption = await videos
    .addCaption(
      videoId,
      source: VideoSource(bucketId: 'images', fileId: vttFileId), // WebVTT
      name: 'English',
      language: 'eng',
      isDefault: Some(true),
    )
    .run();
videos.getCaptions(videoId);   // includes tracks embedded in the video file
videos.updateCaption(videoId, captionId, name: Some('English (CC)'));
videos.deleteCaption(videoId, captionId);
```

A track is `pending` until the server has processed it; `isEmbedded` marks
tracks that came from the video file itself.

## Links for a player and bytes: `VideoLink`, `url`, `read`

| `VideoLink` | What it points to |
|---|---|
| `VideoManifestLink(VideoManifest.hls)` | master manifest; also `dash`, `cmafHls`, `cmafDash` |
| `VideoCaptionLink(captionId, output: VideoOutput.hls)` | manifest of one caption track |
| `VideoTimelineLink()` | WebVTT timeline of thumbnails for the seek bar |
| `VideoThumbnailLink(id, width: Some(240), height: none())` | one thumbnail; ids come from `thumbnailIdsOf(timeline)` |

```dart
final url = videos.url(videoId, const VideoManifestLink(VideoManifest.hls));
final timeline = utf8.decode(
  (await videos.read(videoId, const VideoTimelineLink()).run())
      .getOrElse((_) => Uint8List(0)),
);
final thumbs = thumbnailIdsOf(timeline);
```

`url` carries no session: a player opens it as a guest, so a private video
answers 401/404. Give the video read to `any` (or guests) to play by URL, or
fetch bytes with `read`, which goes with the user's session.
`videoUrlOf(endpoint:, project:, videoId:, link:)` builds the same URL
without a client.

## Failures

One sealed family per operation in `appwrite_typed_core`, each with the
common variants (`NoConnection`, `TimedOut`, `Forbidden`, `RateLimited`,
`ServerError`, `Unexpected`; errors.md) plus:

| Family | Own variants |
|---|---|
| `CreateVideoException` | `AlreadyExists`, `SourceNotFound` (file or bucket), `NotAVideo`, `MalformedVideo`, `Rejected` |
| `GetVideoException` | `NotFound`, `MalformedVideo` |
| `GetVideosException` | `Rejected` |
| `UpdateVideoException` | `NotFound`, `NothingToUpdate`, `MalformedVideo`, `Rejected` |
| `DeleteVideoException` | `NotFound`, `InProgress` |
| `GetVideoCodecsException` | `MalformedCodecs` |
| `GetVideoRenditionsException` | `NotFound`, `Rejected` |
| `GetVideoRenditionException` | `NotFound`, `MalformedRendition` |
| `DeleteVideoRenditionException` | `NotFound`, `InProgress` |
| `CreateVideoCaptionException` | `VideoNotFound`, `SourceNotFound`, `NotACaption`, `MalformedCaption`, `Rejected` |
| `GetVideoCaptionsException` | `NotFound`, `Rejected` |
| `UpdateVideoCaptionException` | `NotFound`, `SourceNotFound`, `NotACaption`, `NothingToUpdate`, `MalformedCaption`, `Rejected` |
| `DeleteVideoCaptionException` | `NotFound`, `InProgress` |
| `ReadVideoException` | `NotFound` (video, rendition, caption or thumbnail), `Rejected` |

`InProgress` means an encode or the timeline is still running: retry later.
Classifiers `createVideoExceptionOf` … `readVideoExceptionOf` map an
`AppwriteException` for hand-written calls.

## Server: renditions with a key, `uses.videos`

```dart
import 'package:appwrite_typed_server/appwrite_typed_server.dart';

final videos = VideosClient(videos: Videos(server.client)); // dart_appwrite
final video = (await videos
        .create(source: VideoSource(bucketId: 'uploads', fileId: fileId))
        .run())
    .getOrElse((failure) => throw failure);
final ordered = await videos
    .createRendition(video.id, profileId: 'hd', output: VideoOutput.hls)
    .run(); // poll getRendition until status == VideoRenditionStatus.ready
```

- Key scopes: `videos.read`, `videos.write`. The key reaches every video.
- A video created with a key and no `permissions` has none: users cannot
  read it. Pass permissions when the app plays it.
- `CreateVideoRenditionException`: `VideoNotFound`, `ProfileNotFound`,
  `AlreadyExists` (same profile and output), `Unsupported` (codec disabled
  or not packable in that output), `MalformedRendition`, `Forbidden`,
  `RateLimited`, `Rejected`, `ServerError`, `Unexpected`.
- In a function: `uses: {videos: {}}` adds `clients(request).videos` and
  the two scopes; takes no settings. Upload the source file through
  `uses.buckets`.

## Not supported / limits

- Video profiles (size, bit rates, codec): create them in the console;
  `Project.createVideoProfile` of `dart_appwrite` is not wrapped (project
  configuration, planned for the spec).
- No Realtime events for videos.
- Self-hosted 2.8.0 offers only the `h264` codec (outputs hls, dash, cmaf).

## See also

- [storage.md](storage.md): uploading the source file.
- [errors.md](errors.md): common variants, retries, observer.
