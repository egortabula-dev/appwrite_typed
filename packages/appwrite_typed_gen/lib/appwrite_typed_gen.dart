/// Generates typed fpdart data clients from an Appwrite table schema.
library;

export 'src/cli.dart' show Ask, runAwgen;
export 'src/deploy.dart';
export 'src/deploy/bundle.dart';
export 'src/deploy/functions.dart';
export 'src/environment.dart';
export 'src/errors.dart';
export 'src/generator.dart';
export 'src/indexes.dart'
    show IndexNeed, MissingIndex, indexNeedsOf, missingIndexes;
export 'src/key_scope.dart';
export 'src/pending.dart' show notAppliedYet;
export 'src/schema.dart';
export 'src/schema_uses.dart' show SchemaUse, SchemaUses, UseKind;
export 'src/server.dart';
export 'src/spec.dart';
