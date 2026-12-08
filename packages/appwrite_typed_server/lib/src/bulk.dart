/// How many rows Appwrite takes in one request that creates or upserts many
/// rows: `_APP_LIMIT_DATABASE_BATCH` of the server, 100 unless it is changed.
///
/// A generated server client refuses a call with more rows before sending
/// it. Pass `bulkBatchSize` to the client when your server has another
/// limit.
const int defaultBulkBatchSize = 100;
