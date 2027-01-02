# Storage, Avatars and Locale

Files in Appwrite Storage buckets, and the two schemaless helper services that
serve images and reference data: Avatars and Locale. Read this file when the
app uploads, lists, downloads or shows files, stores a file id in a table
column, sets file permissions, watches files in Realtime, or when a function
manages files, file tokens or buckets with an API key. Read the Avatars and
Locale sections for flags, QR codes, initials, user photos, country and phone
code lists. The Flutter side uses `appwrite_typed` (SDK `appwrite`); the
server side uses `appwrite_typed_server` (SDK `dart_appwrite`).

## Contents

- Spec
- What is generated
- Create the client
- Upload a file
- Read, list, rename, delete files
- Download, view, preview bytes
- Direct links: `viewUrl`, `downloadUrl`, `previewUrl`
- File id in a table column
- File permissions
- Watch files (Flutter only)
- Failures of files
- Server: bucket client, `BucketFiles`, file tokens
- Server: buckets themselves, `ProjectBuckets`
- Avatars
- Locale
- Not supported / limits
- See also

## Spec

```yaml
packages:
  posts_client:                # Flutter
    buckets:
      images:                  # bucket id on the server
        model: PostImage       # optional; default: singular of the bucket id
        plural: PostImages     # optional; default: the bucket id
        operations: [upload, get, list, update, delete, download, view, preview, watch]
        folders: [covers, covers/drafts]   # optional: gives PostImageFolder
        permissions: private   # optional: permissions of every uploaded file
    tables:
      posts:
        files:
          imageId: images      # this column holds ids of files of `images`

  media_server:
    target: server
    buckets:
      images:
        model: PostImage
        plural: PostImages
        operations: [upload, get, list, update, delete, download, view, preview, tokens]
```

- A package may consist of buckets only.
- Default `operations`: `upload`, `get`, `list`, `delete`, `download`.
  `update`, `view`, `preview`, `watch`, `tokens` are generated only when
  listed. `watch` is Flutter only; `tokens` is server only.
- Bucket settings (maximum file size, allowed extensions, file security, image
  transformations, compression, encryption, antivirus) are not in the spec:
  `awgen pull` copies them from the server into the snapshot and `awgen check`
  reports drift. Run `check` after changing a bucket in the console (saving
  one setting there has been seen to reset others).
- `permissions` takes a ready-made set (`private`, `publicRead`, `usersRead`,
  `teamRead`, `team`, `readOnly`) or `read`/`update`/`delete`/`write` lists, as
  for tables. It needs file security on the bucket; `pull`, `check` and `sync`
  warn when file security is off.

## What is generated

Examples: `examples/blog/posts_client/lib/src/post_images_client.dart`,
`examples/blog/posts_client/lib/src/models/post_image_file.dart`,
`examples/blog/media_server/lib/src/post_images_client.dart`.

| Name | What |
|---|---|
| `PostImagesClient` | client of the bucket |
| `PostImageId` | extension type over `String` for file ids of this bucket |
| `typedef PostImageFile = StoredFile<PostImageId>` | file description: `id`, `name`, `folder`, `mimeType`, `size`, `signature` (MD5), `createdAt`, `updatedAt`, `permissions` |
| `PostImageFields` | typed filter fields: `id`, `name`, `folder`, `mimeType`, `size`, `signature`, `createdAt`, `updatedAt` |
| `PostImageFolder` | with `folders` in the spec: a folder of the bucket, text with a constant for each, `root`, `values`, `inside(path)` |
| `typedef PostImageToken = FileToken<PostImageId>` | server with `tokens` only |
| `PostImagesClient.bucketId`, `.maximumFileSize`, `.allowedExtensions` | static constants from the snapshot (`maximumFileSize` 0 = no own limit; empty extensions = any) |

| Operation | Methods |
|---|---|
| `upload` | `uploadPostImage` |
| `get` | `getPostImage` |
| `list` | `getPostImages` (one page), `getAllPostImages` (stream of pages) |
| `update` | `updatePostImage` (name and permissions) |
| `delete` | `deletePostImage` |
| `download` | `downloadPostImage` (bytes, as an attachment) |
| `view` | `viewPostImage` (bytes, as a browser shows it) |
| `preview` | `previewPostImage` (rendered preview bytes) |
| `watch` | `watchPostImages`, `watchPostImage` |
| `tokens` | `createPostImageToken`, `getPostImageTokens`, `getPostImageToken`, `updatePostImageToken`, `deletePostImageToken` |
| always | `viewUrl`, `downloadUrl`, `previewUrl` |

## Create the client

```dart
// Flutter
final images = PostImagesClient(
  storage: Storage(client),
  realtime: Realtime(client),        // only when `watch` is listed
);

// Server
final images = PostImagesClient(
  storage: Storage(server.client),
  tokens: Tokens(server.client),     // only when `tokens` is listed
);
```

Both take `observer`, `timeout` (default `defaultCallTimeout`, for metadata
calls), `transferTimeout` (for upload/download/view/preview; default none,
because a large file on a slow network takes minutes) and `retry` (reads
only).

## Upload a file

```dart
final result = await images
    .uploadPostImage(
      file: InputFile.fromPath(path: path),               // or InputFile.fromBytes(bytes: b, filename: 'cover.png')
      postImageId: Some(PostImageId(ID.unique())),        // optional; makes a retry safe
      folder: const Some('covers/'),                      // optional virtual folder
      onProgress: Some((progress) => setProgress(progress.progress)),
    )
    .run();

result.match(
  (failure) => switch (failure) {
    UploadFileExtensionNotAllowed() => showWrongType(),
    UploadFileTooLarge() => showTooBig(),
    UploadFileAlreadyExists() => null,                    // the retry found the first upload
    _ => showError(failure),
  },
  (file) => attachToPost(file.id),
);
```

- **Checked before sending.** The extension is checked against the bucket's
  `allowedExtensions`, giving `UploadFileExtensionNotAllowed` with nothing
  sent. Size is checked the same way for `InputFile.fromBytes`; for
  `fromPath` the server checks it and the answer is the same
  `UploadFileTooLarge`. Use the static `maximumFileSize` and
  `allowedExtensions` in the file picker.
- **Progress**: a file over 5 MB goes in chunks and `onProgress` is called
  after each. 100% comes once, when the server has the whole file, also for a
  smaller file, which goes in one request.
- **Folder**: `folder` puts the file in a virtual folder; it reads back as
  `PostImageFile.folder` (a `String`) with a trailing slash, empty for the
  root. With `folders` in the spec the parameter takes `PostImageFolder`
  instead of text: `PostImageFolder.covers`, and
  `PostImageFolder.covers.inside(userId)` for a folder inside it that the
  spec does not list. A folder needs no creating, and a file cannot be moved
  to another one.
- **Retry**: pass your own `postImageId`; a repeated upload then fails with
  `UploadFileAlreadyExists` instead of storing a duplicate (a file over 5 MB
  that is already whole is returned as a success, its content not compared).
- **Resume after a broken connection**: repeat the call with the same file and
  the same id; only the chunks the server lacks are sent, gaps in the middle
  included (a few it has may go again). There is no separate method.
  - The id is in `failure.fileId` (`Option<String>`) of `NoConnection`,
    `TimedOut`, `RateLimited` and `ServerError`; `None` on the others. Wrap it:
    `PostImageId(value)`.
  - To resume after the app was closed, make the id yourself and store it with
    the file path before uploading.
  - It works in a browser too, where the raw SDK sends the whole file again;
    the user needs the read permission for that.
  - Do not resume with the raw `Storage.createFile`: after a gap it returns an
    incomplete file (`chunksUploaded < chunksTotal`) as a success.
  - Permissions and folder stay those of the first attempt. Only the user who
    started it, or one with the update permission, can go on; a guest without
    it gets `Forbidden` at the second chunk of any file over 5 MB.
  - An unfinished file shows up in `get` and `list` but reads as `NotFound`;
    the server deletes it after 7 days without a new chunk.
- With a spec `permissions` policy, `permissions` is not a parameter; the
  policy's values are (`ownerId: String`, `teamId: TeamId`, ...).

## Read, list, rename, delete files

```dart
final file = await images.getPostImage(postImageId: id).run();

final page = await images
    .getPostImages(
      where: [PostImageFields.mimeType.equal('image/png')],
      orderBy: [PostImageFields.createdAt.desc],
      search: const Some('cover'),
      limit: 50,
    )
    .run();
// PartialList<PostImageFile>: items, failures, total, nextRowId.
// Next page: cursorAfter: page.nextRowId.map(PostImageId.new)

await for (final result in images.getAllPostImages(pageSize: 100)) {
  result.match(showError, (page) => addAll(page.items));
}

await images.updatePostImage(postImageId: id, name: const Some('cover.png')).run();
await images.deletePostImage(postImageId: id).run();
```

- Filters: only the fields in `PostImageFields`; the server does not filter by
  other file attributes. `size` is `NumColumn<_, int>` (`greaterThan`, ...).
- By folder: `PostImageFields.folder.equal('covers')` is the files of the
  folder itself, `PostImageFields.folder.within('covers')` also those of the
  folders inside it. The trailing slash is added when missing; `''` (or
  `PostImageFolder.root`) is the root. `within` is not accepted by `watch`.
- `search` matches file names; the server splits names into words at hyphens
  and dots.
- `getAllPostImages` asks for the next page only when the listener is ready,
  ends after the last page, the first failure or `maxPages`, and does not
  count the total.
- `updatePostImage` with neither name nor permissions is
  `UpdateFileNothingToUpdate`.

## Download, view, preview bytes

```dart
final bytes = await images.downloadPostImage(postImageId: id).run();   // Either<ReadFileException, Uint8List>
final shown = await images.viewPostImage(postImageId: id).run();
final thumb = await images
    .previewPostImage(
      postImageId: id,
      preview: const ImagePreview(width: Some(320), quality: Some(80), output: Some(ImageFormat.webp)),
    )
    .run();
```

These go through the client with the session (or key), so they work for
private files the user can read. Each also takes `token:` (a file token
secret).

`ImagePreview` fields, all `Option`: `width`, `height`, `gravity`
(`ImageGravity`), `quality`, `borderWidth`, `borderColor`, `borderRadius`,
`opacity`, `rotation`, `background`, `output` (`ImageFormat`). The enums come
from `package:appwrite/enums.dart` (server: `package:dart_appwrite/enums.dart`).
Preview needs image transformations enabled on the bucket; otherwise the
server answers 403 `storage_bucket_transformations_disabled`, which the client
reports as `ReadFileRejected` with that message.

## Direct links: `viewUrl`, `downloadUrl`, `previewUrl`

Always generated, no request is made:

```dart
final url = images.viewUrl(postImageId: imageId);
Image.network('$url');

final thumb = images.previewUrl(
  postImageId: imageId,
  preview: const ImagePreview(width: Some(200)),
);
final withToken = images.viewUrl(postImageId: imageId, token: Some(secret));
```

- A link carries **no session**: whoever opens it reads the file as a guest.
  It works when guests may read (on the bucket, or on the file when file
  security is on), or when a file token is in the link (`token`). With file
  security off, the file's own permissions are ignored.
- For private files use the byte methods above, or have a function create a
  file token.

## File id in a table column

A column named under `files:` of a table gets the bucket's id type instead of
`String`, in the document, the payload and the filters:

```dart
// posts_client: PostDocument.imageId and PostCreatePayload.imageId are Option<PostImageId>
final payload = draft.copyWith(imageId: Some(file.id));   // draft: PostCreatePayload
await posts.createPost(payload: payload).run();
final withImage = await posts.getPosts(where: [PostFields.imageId.equal(file.id)]).run();
```

The column must be a text column and the bucket must be declared in `buckets`
of the same package. An id of another bucket does not type-check.

## File permissions

- Without a spec policy, pass `permissions: Some([...])` to
  `upload…`/`update…`, built with `RowPermissions` sets
  (`RowPermissions.publicRead(ownerId: me)`, `RowPermissions.team(teamId: id)`,
  ...) or `Permission`/`Role` of the SDK.
- With `permissions:` on the bucket in the spec, the client sets them on every
  upload and asks only for the values the policy needs.
- File permissions matter only with file security on. Then another user's
  private file looks missing: `NotFound`. With file security off and no read
  permission on the bucket the answer is `Forbidden`.
- A server client with an API key is not limited by file permissions.

## Watch files (Flutter only)

```dart
images
    .watchPostImages(where: [PostImageFields.mimeType.equal('image/png')])
    .listen(
      (result) => result.match(
        report,                                         // WatchException
        (event) => switch (event) {
          FileCreated(:final file) => add(file),
          FileUpdated(:final file) => replace(file),
          FileDeleted(:final id) => remove(id),
          FileEventsMissed() => reloadImages(),         // connection came back
        },
      ),
    );
// watchPostImage(postImageId: id): one file.
```

- Type: `Stream<FileEventResult<PostImageId>>` =
  `Stream<Either<WatchException, FileEvent<PostImageId>>>`. The subscription
  opens with the first listener; failures arrive as values.
- `where` takes `EventFilter`s (comparisons and null checks on
  `PostImageFields`) evaluated by Realtime.
- Events carry the full file; deletion only the id. Only files the subscriber
  can read produce events.

## Failures of files

Shared by every bucket, in the core. Every type also has `…NoConnection`,
`…TimedOut`, `…ServerError`.

| Type | Variants |
|---|---|
| `UploadFileException` | `AlreadyExists`, `TooLarge`, `ExtensionNotAllowed`, `MalformedFile`, `Forbidden`, `RateLimited`, `Rejected`, `Unexpected` |
| `GetFileException` | `NotFound`, `MalformedFile`, `Forbidden`, `RateLimited`, `Unexpected` |
| `GetFilesException` | `Forbidden`, `RateLimited`, `Rejected`, `Unexpected` |
| `UpdateFileException` | `NotFound`, `NothingToUpdate`, `MalformedFile`, `Forbidden`, `RateLimited`, `Rejected`, `Unexpected` |
| `DeleteFileException` | `NotFound`, `Forbidden`, `RateLimited`, `Unexpected` |
| `ReadFileException` (download, view, preview) | `NotFound`, `Forbidden`, `RateLimited`, `Rejected`, `Unexpected` |

- Two 403 answers are not about rights and arrive as `Rejected` with the
  server text: antivirus refused or the file arrived corrupted
  (`storage_invalid_file`, not verified live), and preview with
  transformations off (`storage_bucket_transformations_disabled`).
- Converting a raw SDK error yourself: `uploadFileExceptionOf`,
  `getFileExceptionOf`, `getFilesExceptionOf`, `updateFileExceptionOf`,
  `deleteFileExceptionOf`, `readFileExceptionOf` (each
  `(Object error, StackTrace stackTrace)`).

## Server: bucket client, `BucketFiles`, file tokens

A `target: server` bucket gives the same `PostImagesClient` (same methods,
links, checks, `folder`, failures) on `Storage` of `dart_appwrite`, without
`watch`. The API key ignores file permissions. `files:` columns are typed the
same way.

**Bucket by id.** For a bucket that is not in the spec (for example one per
customer), use `BucketFiles<I>` with the same operations:

```dart
final files = BucketFiles<String>(
  storage: Storage(server.client),
  bucketId: customerBucketId,
  toId: (id) => id,
  // optional: maximumFileSize: Some(...), allowedExtensions: [...] for checks before sending
);
await files.upload(file: InputFile.fromBytes(bytes: b, filename: 'a.pdf')).run();
final url = files.url(fileId: id, link: FileLink.view);
```

Methods: `upload`, `get`, `list`, `update`, `delete`, `download`, `view`,
`preview`, `url`. With a missing bucket, get/update/delete give `NotFound`,
upload and list give `Rejected`. (`BucketFiles` also exists in
`appwrite_typed` for Flutter.)

**File tokens** (`tokens` operation, server only) let someone without read
rights open a file through a link:

```dart
final token = await images
    .createPostImageToken(
      postImageId: id,
      expiresAt: Some(DateTime.now().add(const Duration(days: 7))),   // None: never expires
    )
    .run();
token.match(log, (t) => send(images.viewUrl(postImageId: id, token: Some(t.secret))));
```

| Method | Failure |
|---|---|
| `createPostImageToken({postImageId, expiresAt})` | `CreateFileTokenException` |
| `getPostImageTokens({postImageId})` | `ListFileTokensException` |
| `getPostImageToken({tokenId})` | `GetFileTokenException` |
| `updatePostImageToken({tokenId, expiresAt})` (None: no expiry) | `UpdateFileTokenException` |
| `deletePostImageToken({tokenId})` | `DeleteFileTokenException` |

- `PostImageToken`: `id` (`FileTokenId`), `bucketId`, `fileId`, `secret`,
  `createdAt`, `expiresAt`, `accessedAt` (updated at most daily). `toString`
  hides the secret.
- A past `expiresAt` is `Rejected`. A missing token is `NotFound`; on create
  and list, `NotFound` means the file or bucket is missing.
- **Deleting a file does not delete its tokens**: delete them yourself.
- For a bucket by id: `FileTokens<I>(tokens:, bucketId:, toId:)` with `list`,
  `create`, `get`, `update`, `delete`.
- Key scopes: `files.read`, `files.write`, `tokens.read`, `tokens.write`.

## Server: buckets themselves, `ProjectBuckets`

Not generated; construct it directly. Key scopes `buckets.read`,
`buckets.write`.

```dart
import 'package:dart_appwrite/enums.dart' show Compression;

final buckets = ProjectBuckets(storage: Storage(server.client));
await buckets
    .create(
      name: 'Invoices',
      id: const Some('invoices'),
      fileSecurity: const Some(true),
      maximumFileSize: const Some(10 * 1024 * 1024),
      allowedExtensions: const Some(['pdf']),
      compression: const Some(Compression.gzip),
    )
    .run();                                   // Either<CreateBucketException, StorageBucket>
await buckets.update('invoices', enabled: const Some(false)).run();
```

| Method | Does | Failure |
|---|---|---|
| `get(id)` | bucket with settings | `GetBucketException` |
| `list({search, limit, after, total})` | page; search by name and id | `ListBucketsException` |
| `create({name, id, ...settings})` | new bucket; unset settings take server defaults | `CreateBucketException` |
| `update(id, {...settings})` | changes only what is passed | `UpdateBucketException` |
| `delete(id)` | deletes the bucket and its files | `DeleteBucketException` |

- Settings: `name`, `description`, `permissions`, `fileSecurity`, `enabled`,
  `maximumFileSize`, `allowedExtensions`, `compression`, `encryption`,
  `antivirus`, `transformations`, `stripMetadata`. `StorageBucket` also has
  `createdAt`, `updatedAt`, `totalSize`.
- The server replaces all settings at once, so `update` reads the bucket first
  and sends its settings with your changes. A change made by someone else in
  between is lost.
- Variants: `NotFound`, `AlreadyExists` (id taken), `Rejected`, `Malformed`,
  and the shared `NoConnection`, `TimedOut`, `Forbidden`, `RateLimited`,
  `ServerError`, `Unexpected`.
- A disabled bucket (`enabled: false`) does not stop API-key requests.

## Avatars

Server-made images: country flags, browser and credit card icons, initials, QR
codes, site favicons, remote images through the server, page screenshots. No
spec needed; `AvatarsClient` ships ready in both packages.

```dart
import 'package:appwrite/enums.dart' show Browser, CreditCard;

final avatars = AvatarsClient(avatars: Avatars(client));   // also observer, timeout, retry

// Direct links: no request, no session.
final qr = avatars.url(const QrImage('https://shop.example/invite/42'));
final card = avatars.url(const CreditCardImage(CreditCard.mIR));
final initials = avatars.url(
  const InitialsImage('Anna Petrova', width: Some(96), height: Some(96)),
);
final flag = FlagImage.of(const CountryCode('DE')).map(avatars.url);  // Option<Uri>

// Bytes: to save, send or show offline.
final bytes = await avatars.get(const QrImage('https://shop.example')).run();  // Either<GetAvatarException, Uint8List>
```

| Image | Options | Server default |
|---|---|---|
| `FlagImage.of(CountryCode, {width, height, quality})` -> `Option` | width/height 0-2000, quality 0-100 | 100x100 |
| `BrowserImage(Browser, {width, height, quality})` | same | 100x100 |
| `CreditCardImage(CreditCard, {width, height, quality})` | same | 100x100 |
| `InitialsImage(String name, {width, height, background})` | 0-2000; `background` hex without `#` | 500x500 |
| `QrImage(String text, {size, margin, isDownload})` | size 1-1000, margin 0-10 | 400x400 |
| `FaviconImage(Uri site)` | none | as on the site |
| `RemoteImage(Uri address, {width, height})` | 0-2000 | 400x400 |
| `ScreenshotImage(Uri page, {...})` | viewport, scale, theme, userAgent, isFullPage, locale, latitude/longitude/accuracy, isTouch, permissions, sleep, width, height, quality, output | viewport 1280x720 |

Failures, `GetAvatarException`: `Rejected(message)` (size out of range,
non-public address such as `localhost`, empty initials name), `NotFound` (no
image or icon at the address), `Forbidden` (server key without
`avatars.read`), `NoConnection`, `TimedOut`, `RateLimited`, `ServerError`,
`Unexpected`.

- Everything is open to guests; no session is needed for links or bytes.
  That is why `InitialsImage` requires a name: without one the server would
  use the signed-in user's name, which a sessionless link does not have.
- 195 flags. Locale lists 197 countries; Hong Kong, Palestine and Taiwan have
  no flag, so `FlagImage.of` gives `None` for them. Country codes are accepted
  in any case.
- One side alone does not keep proportions (a flag with width 40 is 40x100).
  Pass 0 for the other side to keep them (40 and 0 give 40x30). Initials are
  always 500 on an unset side, even with 0.
- The server fetches only public addresses and does not follow redirects.
- Screenshots offer no time zone or headers: the SDK's versions of them do not
  work, so the client leaves them out.
- The observer sees the image kind and flag/browser/card code, never the QR
  text, name or address.
- `Browser`, `CreditCard`, `BrowserTheme`, `BrowserPermission`, `ImageFormat`
  are SDK enums (`package:appwrite/enums.dart`, server:
  `package:dart_appwrite/enums.dart`).

**User photos.** On Flutter the signed-in user's photo is on the auth client
(`getPhoto`, `updatePhoto`, `deletePhoto`) and any user's photo link is the
top-level `userPhotoUrl(client:, userId:, photo:)`; see [auth.md](auth.md). On the server
`AvatarsClient` adds `getUserPhoto({userId, photo})`
(`GetUserPhotoException`; missing user is `GetUserPhotoNotFound`) and
`userPhotoUrl({userId, photo})`. `UserPhoto` options: `width`, `height`,
`quality`, `output` (`PhotoFormat`), `rating` (`PhotoRating`). The server
picks the photo: OAuth provider, Gravatar, Libravatar, initials, placeholder.

## Locale

What the server knows about countries, languages, currencies and where a
request comes from. No spec; `LocaleClient` ships ready.

```dart
import 'package:appwrite/appwrite.dart' as appwrite;   // Locale clashes with Flutter's Locale

final locale = LocaleClient(locale: appwrite.Locale(client));   // also observer, timeout, retry

final codes = await locale.getPhoneCodes().run();     // Either<GetLocaleException, List<PhoneCode>>
final here = await locale.detect().run();              // IpLocation

// Preselect the phone code of the country the user is in now:
final start = here.toOption().flatMap((found) => found.country);   // Option<LocaleCountry>
```

| Method | Returns |
|---|---|
| `detect()` | `IpLocation`: `ip`, `country` (`Option<LocaleCountry>`), `continent` (`Option<LocaleContinent>`), `isEu`, `currency` (`Option<String>`) |
| `getCountries()`, `getEuCountries()` | `List<LocaleCountry>`: `code` (`CountryCode`), `name` |
| `getPhoneCodes()` | `List<PhoneCode>`: `code` (`+7`), `country`, `countryName` |
| `getContinents()` | `List<LocaleContinent>`: `code` (`AF`, `AN`, `AS`, `EU`, `NA`, `OC`, `SA`), `name` |
| `getCurrencies()` | `List<LocaleCurrency>`: `code`, `name`, `namePlural`, `symbol`, `symbolNative`, `decimalDigits`, `rounding` |
| `getLanguages()` | `List<LocaleLanguage>`: `code` (ISO 639-1), `name`, `nativeName` |
| `getLocaleCodes()` | `List<LocaleCode>`: languages the server translates names into |

- Names come in the client's language: after `client.setLocale('ru')`
  countries are in Russian and sorted that way; an unknown language gives
  English.
- Lists are read once per language and cached for the life of the client
  (they do not change on the server); a failed read is not cached. `detect()`
  asks every time.
- IP is not location: VPNs and mobile networks give another country. Use
  `detect()` to prefill a form, not as a fact. Unknown values are `None`
  (country of a private address, currency).
- `CountryCode` is one type for Locale, flags and sessions
  (`AuthSession.countryCode`). Write literals upper case (`CountryCode('RU')`);
  parse any case with `CountryCode.parse(text)` (`Option`; the server's `--`
  for unknown gives `None`).
- Failures, `GetLocaleException`: `NoConnection`, `TimedOut`, `Forbidden`
  (server key without `locale.read`), `RateLimited`, `ServerError`,
  `Unexpected`.
- On the server, `LocaleClient(locale: Locale(client..setLocale('ru')))` works
  the same, but `detect()` describes the machine running the function, not
  the user.

## Not supported / limits

- Creating or configuring buckets from the Flutter app: server only
  (`ProjectBuckets`), or console/CLI.
- File tokens on Flutter: server only; have a function create one and return
  the link.
- Realtime file events on the server: no Realtime there.
- Filtering files by attributes other than `PostImageFields` (`sizeActual`,
  `bucketId`, ...): the server rejects them.
- Asking the server which folders a bucket has, or moving a file to another
  folder: it has no such calls. Filter by `PostImageFields.folder`.
- Avatars: screenshot time zone and headers; redirects; non-public URLs.
- Not verified live: file tokens on the Flutter side (n/a), antivirus refusal.

## See also

- [tables.md](tables.md): `files:` columns, `RowPermissions`, filters, `PartialList`.
- [teams.md](teams.md): `TeamId` in file permissions.
- [auth.md](auth.md): the signed-in user's photo, `AuthSession.countryCode` and
  `.browser`.
- [realtime.md](realtime.md): `WatchException`, `EventFilter`, reconnection.
- [messaging.md](messaging.md): `MessageFile` attachments.
- [server.md](server.md), [functions.md](functions.md) (`buckets` in `uses`), [spec.md](spec.md), [cli.md](cli.md) (`pull`,
  `check`), [errors.md](errors.md), [testing.md](testing.md), [limits.md](limits.md).
- README sections «Storage: бакеты и файлы», «Файлы и бакеты на сервере:
  `buckets` и `ProjectBuckets`», «Avatars: флаги, иконки, инициалы, QR»,
  «Locale: страны, телефонные коды, языки», «Locale, Avatars и Presences на
  сервере».

<!-- app-names: Invoices -->
