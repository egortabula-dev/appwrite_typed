/// The scopes of an API key of Appwrite: what the key of an execution of
/// a function may do.
///
/// The names and the values are those of `ProjectKeyScopes` of
/// `dart_appwrite` 32.0.0, which the generated code uses. A test of
/// `appwrite_typed_server` keeps the two the same.
enum KeyScope {
  /// `project.read`.
  projectRead('project.read'),

  /// `project.write`.
  projectWrite('project.write'),

  /// `usage.read`.
  usageRead('usage.read'),

  /// `keys.read`.
  keysRead('keys.read'),

  /// `keys.write`.
  keysWrite('keys.write'),

  /// `platforms.read`.
  platformsRead('platforms.read'),

  /// `platforms.write`.
  platformsWrite('platforms.write'),

  /// `mocks.read`.
  mocksRead('mocks.read'),

  /// `mocks.write`.
  mocksWrite('mocks.write'),

  /// `policies.read`.
  policiesRead('policies.read'),

  /// `policies.write`.
  policiesWrite('policies.write'),

  /// `project.policies.read`.
  projectPoliciesRead('project.policies.read'),

  /// `project.policies.write`.
  projectPoliciesWrite('project.policies.write'),

  /// `project.videos.profiles.read`.
  projectVideosProfilesRead('project.videos.profiles.read'),

  /// `project.videos.profiles.write`.
  projectVideosProfilesWrite('project.videos.profiles.write'),

  /// `project.oauth2.read`.
  projectOauth2Read('project.oauth2.read'),

  /// `project.oauth2.write`.
  projectOauth2Write('project.oauth2.write'),

  /// `project.ldap.write`.
  projectLdapWrite('project.ldap.write'),

  /// `templates.read`.
  templatesRead('templates.read'),

  /// `templates.write`.
  templatesWrite('templates.write'),

  /// `stages.read`.
  stagesRead('stages.read'),

  /// `stages.write`.
  stagesWrite('stages.write'),

  /// `users.read`.
  usersRead('users.read'),

  /// `users.write`.
  usersWrite('users.write'),

  /// `sessions.read`.
  sessionsRead('sessions.read'),

  /// `sessions.write`.
  sessionsWrite('sessions.write'),

  /// `teams.read`.
  teamsRead('teams.read'),

  /// `teams.write`.
  teamsWrite('teams.write'),

  /// `databases.read`.
  databasesRead('databases.read'),

  /// `databases.write`.
  databasesWrite('databases.write'),

  /// `tables.read`.
  tablesRead('tables.read'),

  /// `tables.write`.
  tablesWrite('tables.write'),

  /// `columns.read`.
  columnsRead('columns.read'),

  /// `columns.write`.
  columnsWrite('columns.write'),

  /// `indexes.read`.
  indexesRead('indexes.read'),

  /// `indexes.write`.
  indexesWrite('indexes.write'),

  /// `rows.read`.
  rowsRead('rows.read'),

  /// `rows.write`.
  rowsWrite('rows.write'),

  /// `embeddings.write`.
  embeddingsWrite('embeddings.write'),

  /// `collections.read`.
  collectionsRead('collections.read'),

  /// `collections.write`.
  collectionsWrite('collections.write'),

  /// `attributes.read`.
  attributesRead('attributes.read'),

  /// `attributes.write`.
  attributesWrite('attributes.write'),

  /// `documents.read`.
  documentsRead('documents.read'),

  /// `documents.write`.
  documentsWrite('documents.write'),

  /// `documentsdb.read`.
  documentsdbRead('documentsdb.read'),

  /// `documentsdb.write`.
  documentsdbWrite('documentsdb.write'),

  /// `documentsdb.collections.read`.
  documentsdbCollectionsRead('documentsdb.collections.read'),

  /// `documentsdb.collections.write`.
  documentsdbCollectionsWrite('documentsdb.collections.write'),

  /// `documentsdb.documents.read`.
  documentsdbDocumentsRead('documentsdb.documents.read'),

  /// `documentsdb.documents.write`.
  documentsdbDocumentsWrite('documentsdb.documents.write'),

  /// `documentsdb.indexes.read`.
  documentsdbIndexesRead('documentsdb.indexes.read'),

  /// `documentsdb.indexes.write`.
  documentsdbIndexesWrite('documentsdb.indexes.write'),

  /// `vectorsdb.read`.
  vectorsdbRead('vectorsdb.read'),

  /// `vectorsdb.write`.
  vectorsdbWrite('vectorsdb.write'),

  /// `vectorsdb.collections.read`.
  vectorsdbCollectionsRead('vectorsdb.collections.read'),

  /// `vectorsdb.collections.write`.
  vectorsdbCollectionsWrite('vectorsdb.collections.write'),

  /// `vectorsdb.documents.read`.
  vectorsdbDocumentsRead('vectorsdb.documents.read'),

  /// `vectorsdb.documents.write`.
  vectorsdbDocumentsWrite('vectorsdb.documents.write'),

  /// `vectorsdb.indexes.read`.
  vectorsdbIndexesRead('vectorsdb.indexes.read'),

  /// `vectorsdb.indexes.write`.
  vectorsdbIndexesWrite('vectorsdb.indexes.write'),

  /// `buckets.read`.
  bucketsRead('buckets.read'),

  /// `buckets.write`.
  bucketsWrite('buckets.write'),

  /// `files.read`.
  filesRead('files.read'),

  /// `files.write`.
  filesWrite('files.write'),

  /// `tokens.read`.
  tokensRead('tokens.read'),

  /// `tokens.write`.
  tokensWrite('tokens.write'),

  /// `functions.read`.
  functionsRead('functions.read'),

  /// `functions.write`.
  functionsWrite('functions.write'),

  /// `executions.read`.
  executionsRead('executions.read'),

  /// `executions.write`.
  executionsWrite('executions.write'),

  /// `execution.read`.
  executionRead('execution.read'),

  /// `execution.write`.
  executionWrite('execution.write'),

  /// `sites.read`.
  sitesRead('sites.read'),

  /// `sites.write`.
  sitesWrite('sites.write'),

  /// `log.read`.
  logRead('log.read'),

  /// `log.write`.
  logWrite('log.write'),

  /// `providers.read`.
  providersRead('providers.read'),

  /// `providers.write`.
  providersWrite('providers.write'),

  /// `topics.read`.
  topicsRead('topics.read'),

  /// `topics.write`.
  topicsWrite('topics.write'),

  /// `subscribers.read`.
  subscribersRead('subscribers.read'),

  /// `subscribers.write`.
  subscribersWrite('subscribers.write'),

  /// `targets.read`.
  targetsRead('targets.read'),

  /// `targets.write`.
  targetsWrite('targets.write'),

  /// `messages.read`.
  messagesRead('messages.read'),

  /// `messages.write`.
  messagesWrite('messages.write'),

  /// `rules.read`.
  rulesRead('rules.read'),

  /// `rules.write`.
  rulesWrite('rules.write'),

  /// `webhooks.read`.
  webhooksRead('webhooks.read'),

  /// `webhooks.write`.
  webhooksWrite('webhooks.write'),

  /// `monitors.read`.
  monitorsRead('monitors.read'),

  /// `monitors.write`.
  monitorsWrite('monitors.write'),

  /// `alerts.read`.
  alertsRead('alerts.read'),

  /// `alerts.write`.
  alertsWrite('alerts.write'),

  /// `locale.read`.
  localeRead('locale.read'),

  /// `avatars.read`.
  avatarsRead('avatars.read'),

  /// `avatars.write`.
  avatarsWrite('avatars.write'),

  /// `health.read`.
  healthRead('health.read'),

  /// `assistant.read`.
  assistantRead('assistant.read'),

  /// `migrations.read`.
  migrationsRead('migrations.read'),

  /// `migrations.write`.
  migrationsWrite('migrations.write'),

  /// `schedules.read`.
  schedulesRead('schedules.read'),

  /// `schedules.write`.
  schedulesWrite('schedules.write'),

  /// `vcs.read`.
  vcsRead('vcs.read'),

  /// `vcs.write`.
  vcsWrite('vcs.write'),

  /// `insights.read`.
  insightsRead('insights.read'),

  /// `insights.write`.
  insightsWrite('insights.write'),

  /// `reports.read`.
  reportsRead('reports.read'),

  /// `reports.write`.
  reportsWrite('reports.write'),

  /// `reviews.read`.
  reviewsRead('reviews.read'),

  /// `reviews.write`.
  reviewsWrite('reviews.write'),

  /// `presences.read`.
  presencesRead('presences.read'),

  /// `presences.write`.
  presencesWrite('presences.write'),

  /// `videos.read`.
  videosRead('videos.read'),

  /// `videos.write`.
  videosWrite('videos.write'),

  /// `dedicatedDatabases.execute`.
  dedicatedDatabasesExecute('dedicatedDatabases.execute'),

  /// `backups.policies.read`.
  backupsPoliciesRead('backups.policies.read'),

  /// `backups.policies.write`.
  backupsPoliciesWrite('backups.policies.write'),

  /// `archives.read`.
  archivesRead('archives.read'),

  /// `archives.write`.
  archivesWrite('archives.write'),

  /// `restorations.read`.
  restorationsRead('restorations.read'),

  /// `restorations.write`.
  restorationsWrite('restorations.write'),

  /// `domains.read`.
  domainsRead('domains.read'),

  /// `domains.write`.
  domainsWrite('domains.write'),

  /// `wafRules.read`.
  wafRulesRead('wafRules.read'),

  /// `wafRules.write`.
  wafRulesWrite('wafRules.write'),

  /// `events.read`.
  eventsRead('events.read'),

  /// `proxy.invalidations.write`.
  proxyInvalidationsWrite('proxy.invalidations.write'),

  /// `apps.read`.
  appsRead('apps.read'),

  /// `apps.write`.
  appsWrite('apps.write'),

  /// `oauth2.read`.
  oauth2Read('oauth2.read'),

  /// `oauth2.write`.
  oauth2Write('oauth2.write'),

  /// `oauth2.introspect`.
  oauth2Introspect('oauth2.introspect'),

  /// `analytics.read`.
  analyticsRead('analytics.read'),

  /// `analytics.write`.
  analyticsWrite('analytics.write');

  const KeyScope(this.value);

  /// The scope as the server names it, such as `rows.read`.
  final String value;

  /// The scope the server names [value], or null for one it does not have.
  static KeyScope? parse(String value) => _byValue[value];

  static final Map<String, KeyScope> _byValue = {
    for (final scope in values) scope.value: scope,
  };
}
