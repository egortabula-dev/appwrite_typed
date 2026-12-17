import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:appwrite_typed_server/src/embedding_exceptions.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:fpdart/fpdart.dart';

/// A model the server makes embeddings of text with.
///
/// A collection of VectorsDB takes vectors of one dimension: create it with
/// the [dimension] of the model whose embeddings it keeps.
enum TextEmbeddingModel {
  /// `nomic-embed-text`: vectors of 768 values.
  nomicEmbedText(enums.EmbeddingModel.nomicEmbedText, 768),

  /// `all-minilm`: vectors of 384 values.
  allMiniLm(enums.EmbeddingModel.allMinilm, 384);

  const TextEmbeddingModel(this._model, this.dimension);

  final enums.EmbeddingModel _model;

  /// The number of values in a vector of this model.
  final int dimension;

  /// The name of the model on the server.
  String get id => _model.value;
}

/// What the server made of one text: its embedding, or why there is none.
sealed class TextEmbedding {
  const TextEmbedding();
}

/// The embedding of a text.
final class Embedded extends TextEmbedding {
  /// Creates an [Embedded].
  const Embedded(this.vector);

  /// The vector of the text.
  final List<double> vector;

  @override
  String toString() => 'Embedded(${vector.length} values)';
}

/// The server could not make the embedding of a text.
final class NotEmbedded extends TextEmbedding {
  /// Creates a [NotEmbedded].
  const NotEmbedded(this.message);

  /// What the server said.
  final String message;

  @override
  String toString() => 'NotEmbedded($message)';
}

/// What an error thrown by making embeddings means.
EmbedTextException embedTextExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const EmbedTextNoConnection(),
  AppwriteException(code: 401 || 403) => const EmbedTextForbidden(),
  AppwriteException(code: 429) => const EmbedTextRateLimited(),
  AppwriteException(code: 400, :final message) => EmbedTextRejected(
    Option.fromNullable(message),
  ),
  // Appwrite 2.8 answers a model it does not run, or an embedding
  // service that failed, for the whole request; 2.7 did it per text.
  AppwriteException(type: 'general_embedding_unavailable', :final message) =>
    EmbedTextFailed(message ?? 'The embedding service is unavailable.'),
  AppwriteException(serverErrorCode: final code?) => EmbedTextServerError(code),
  _ => EmbedTextUnexpected(error, stackTrace),
};

/// Turns text into vectors with the models of the server, to keep in a
/// collection of VectorsDB and to search it by.
///
/// The key needs the `embeddings.write` scope.
class TextEmbeddingsClient {
  /// Creates a [TextEmbeddingsClient].
  const TextEmbeddingsClient({
    required Embeddings embeddings,
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _embeddings = embeddings,
       _observer = observer,
       _timeout = timeout,
       _retry = retry;

  final Embeddings _embeddings;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  ClientCall _call(String method, TextEmbeddingModel model) => ClientCall(
    client: 'TextEmbeddingsClient',
    method: method,
    targetKind: CallTargetKind.embeddings,
    target: model.id,
  );

  /// Makes the embeddings of [texts] with [model], one for each text in
  /// the same order.
  ///
  /// The server answers for each text apart: one may be [NotEmbedded] while
  /// the others are [Embedded]. No text makes no request.
  TaskEither<EmbedTextException, List<TextEmbedding>> embedAll(
    List<String> texts, {
    TextEmbeddingModel model = TextEmbeddingModel.nomicEmbedText,
  }) => texts.isEmpty
      ? TaskEither.right(const [])
      : TaskEither.tryCatch(
              () => _embeddings.createTextEmbeddings(
                texts: texts,
                model: model._model,
              ),
              embedTextExceptionOf,
            )
            .map(
              (list) => [
                for (final embedding in list.embeddings)
                  if (embedding.error.isNotEmpty || embedding.embedding.isEmpty)
                    NotEmbedded(
                      embedding.error.isEmpty
                          ? 'The server sent an empty vector.'
                          : embedding.error,
                    )
                  else
                    Embedded(List.unmodifiable(embedding.embedding)),
              ],
            )
            .retried(
              _retry,
              _observer,
              _call('embedAll', model),
              within: _timeout,
            )
            .timedOut(_timeout, EmbedTextTimedOut.new)
            .observed(_observer, _call('embedAll', model));

  /// Makes the embedding of [text] with [model].
  ///
  /// Fails with [EmbedTextFailed] when the server could not make it.
  TaskEither<EmbedTextException, List<double>> embed(
    String text, {
    TextEmbeddingModel model = TextEmbeddingModel.nomicEmbedText,
  }) => embedAll([text], model: model).flatMap(
    (embeddings) => switch (embeddings) {
      [Embedded(:final vector)] => TaskEither.right(vector),
      [NotEmbedded(:final message)] => TaskEither.left(
        EmbedTextFailed(message),
      ),
      _ => TaskEither.left(
        EmbedTextFailed(
          'The server sent ${embeddings.length} embeddings for one text.',
        ),
      ),
    },
  );
}
