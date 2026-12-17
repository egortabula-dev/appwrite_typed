// Deployed by appwrite_typed_gen. Do not edit on the server: the next
// `awgen deploy` overwrites it.
//
// Signs a user in with the token of a provider the Appwrite server does not
// take by itself. The application gets the token from the SDK of the
// provider and sends it here:
//
//   { "provider": "yandex", "token": "<token of the provider>" }
//
// The function asks the provider whose token it is, finds or creates the
// account of that person and answers with a one-time token the client
// trades for a session:
//
//   { "userId": "...", "tokenId": "...", "secret": "..." }
//
// From Appwrite 2.8 the client redeems the token by `tokenId`; `userId` stays
// for clients built before it, which the server still lets redeem by the id
// of the account.
//
// The account is found the way the Appwrite server finds it for the
// providers it takes by itself (`resolveUser` of its Account module):
//
//   1. by the link to the provider account;
//   2. else by the email, when the provider has confirmed it. An account
//      whose own email was never confirmed is claimed first: its password,
//      sessions and every other way in are revoked, so whoever registered
//      the address keeps no access;
//   3. else a new account is created.
//
// The server keeps the link in its `identities`, which nothing but the
// server itself can write. The function keeps it as a label of the user,
// `<provider><id at the provider>`: only a server key can change labels.
//
// A refusal is `{ "type": "...", "message": "..." }` with the status:
//   400 request_invalid     the body is not what is described above
//   400 provider_unknown    the provider is not turned on in the spec
//   400 email_unverified    the email belongs to an account, and the
//                           provider has not confirmed it
//   401 token_invalid       the provider does not know the token, or it was
//                           issued for another application
//   403 user_blocked        the account is blocked
//   409 account_exists      the account cannot take the email of the
//                           provider: another account holds it
//   502 provider_failed     the provider did not answer as expected
//   500 function_failed     anything else; the details are in the logs
//
// Every call is logged step by step. Tokens and secrets are never logged,
// and emails are logged masked.

/** How long the secret lives, in seconds. The client trades it at once. */
const SECRET_LIFETIME = 60;

class Refusal extends Error {
  constructor(status, type, message) {
    super(message);
    this.status = status;
    this.type = type;
  }
}

/** `ann@example.com` as `a***@example.com`, for the logs. */
export function masked(email) {
  if (!email) return 'none';
  const [name, domain] = email.split('@');
  return `${name.slice(0, 1)}***@${domain ?? '?'}`;
}

/**
 * One verifier per provider. Each takes the token and the settings of the
 * provider and returns who the token belongs to:
 * `{ id, email, emailVerified, name }`, where `email` and `name` may be
 * empty.
 */
export const providers = {
  async yandex(token, { clientId }, fetch) {
    const response = await fetch('https://login.yandex.ru/info?format=json', {
      headers: { authorization: `OAuth ${token}` },
    });
    if (response.status === 401 || response.status === 403) {
      throw new Refusal(
        401,
        'token_invalid',
        `Yandex does not know the token (it answered ${response.status}).`,
      );
    }
    if (!response.ok) {
      throw new Refusal(
        502,
        'provider_failed',
        `Yandex answered ${response.status}.`,
      );
    }
    const info = await response.json();
    if (!info.id) {
      throw new Refusal(502, 'provider_failed', 'Yandex sent no user id.');
    }
    if (info.client_id !== clientId) {
      throw new Refusal(
        401,
        'token_invalid',
        'The token was issued for another application.',
      );
    }
    return {
      id: `${info.id}`,
      email: info.default_email ?? '',
      // Yandex gives only its own mailboxes and the addresses it has
      // confirmed.
      emailVerified: Boolean(info.default_email),
      name: info.real_name || info.display_name || '',
    };
  },
};

/** The settings of the providers, from the variables set by `deploy`. */
export function settingsFrom(env) {
  return {
    ...(env.APPWRITE_TYPED_YANDEX_CLIENT_ID
      ? { yandex: { clientId: env.APPWRITE_TYPED_YANDEX_CLIENT_ID } }
      : {}),
  };
}

/** The label that links a user to the account of a person at a provider. */
export function linkLabel(provider, personId) {
  return `${provider}${personId}`.replace(/[^a-zA-Z0-9]/g, '').slice(0, 36);
}

/**
 * The Appwrite server, with the key of the function. `call` returns the
 * status and the body; `expect` throws unless the status is one of `ok`.
 */
function server({ endpoint, project, key }, fetch) {
  const call = async (method, path, { body, queries } = {}) => {
    const query = (queries ?? [])
      .map((one) => `queries[]=${encodeURIComponent(JSON.stringify(one))}`)
      .join('&');
    const response = await fetch(
      `${endpoint}${path}${query ? `?${query}` : ''}`,
      {
        method,
        headers: {
          'content-type': 'application/json',
          'x-appwrite-project': project,
          'x-appwrite-key': key,
        },
        body: body === undefined ? undefined : JSON.stringify(body),
      },
    );
    const text = await response.text();
    let parsed = {};
    try {
      parsed = text ? JSON.parse(text) : {};
    } catch {
      parsed = { message: text.slice(0, 200) };
    }
    return { status: response.status, body: parsed };
  };
  const expect = async (ok, method, path, options) => {
    const answer = await call(method, path, options);
    if (!ok.includes(answer.status)) {
      throw new Error(
        `Appwrite answered ${answer.status} to ${method} ${path}: ` +
          `${answer.body.type ?? ''} ${answer.body.message ?? ''}`,
      );
    }
    return answer;
  };
  return { call, expect };
}

const equal = (attribute, value) => ({
  method: 'equal',
  attribute,
  values: [value],
});

/**
 * Revokes every way into `user` other than the email just proven, as the
 * server does when the owner of an address claims an account that was
 * registered with it but never confirmed.
 */
async function claim(user, { call, expect }, log) {
  const id = user.$id;
  await expect([200], 'PATCH', `/users/${id}/password`, {
    body: { password: '' },
  });
  await expect([204], 'DELETE', `/users/${id}/sessions`);
  if (user.mfa) {
    await expect([200], 'PATCH', `/users/${id}/mfa`, { body: { mfa: false } });
  }
  const totp = await call('DELETE', `/users/${id}/mfa/authenticators/totp`);
  if (![204, 404].includes(totp.status)) {
    throw new Error(`Appwrite answered ${totp.status} removing the TOTP.`);
  }
  const identities = await expect([200], 'GET', '/users/identities', {
    queries: [equal('userId', id)],
  });
  for (const identity of identities.body.identities ?? []) {
    await expect([204], 'DELETE', `/users/identities/${identity.$id}`);
  }
  if (user.phone) {
    await expect([200], 'PATCH', `/users/${id}/phone`, {
      body: { number: '' },
    });
  }
  await expect([200], 'PATCH', `/users/${id}/verification`, {
    body: { emailVerification: true },
  });
  log(
    `account: claimed ${id}: its email was never confirmed, so its ` +
      `password, sessions, ${identities.body.identities?.length ?? 0} ` +
      'identities, second factor and phone are revoked',
  );
  return {
    ...user,
    emailVerification: true,
    phone: '',
    mfa: false,
    labels: user.labels ?? [],
  };
}

/**
 * Finds the account of `person`, or creates it. The same order and the
 * same refusals as `resolveUser` of the Appwrite server.
 */
async function resolveUser(provider, person, appwrite, log) {
  const { call, expect } = appwrite;
  const label = linkLabel(provider, person.id);

  const linked = await expect([200], 'GET', '/users', {
    queries: [{ method: 'contains', attribute: 'labels', values: [label] }],
  });
  if (linked.body.total > 0) {
    if (linked.body.total > 1) {
      log(`account: ${linked.body.total} users carry the label ${label}`);
    }
    log(`account: found ${linked.body.users[0].$id} by the link ${label}`);
    return linked.body.users[0];
  }

  if (person.email) {
    const sameEmail = await expect([200], 'GET', '/users', {
      queries: [equal('email', person.email)],
    });
    if (sameEmail.body.total > 0) {
      const found = sameEmail.body.users[0];
      if (!person.emailVerified) {
        throw new Refusal(
          400,
          'email_unverified',
          'The email belongs to an account, and the provider has not ' +
            'confirmed it.',
        );
      }
      log(`account: found ${found.$id} by the email ${masked(person.email)}`);
      // A blocked account keeps its credentials; it is refused below.
      return found.status !== false && !found.emailVerification
        ? claim(found, appwrite, log)
        : found;
    }

    const identities = await expect([200], 'GET', '/users/identities', {
      queries: [equal('providerEmail', person.email)],
    });
    if (identities.body.total > 0) {
      if (!person.emailVerified) {
        throw new Refusal(
          400,
          'email_unverified',
          'The email belongs to an account, and the provider has not ' +
            'confirmed it.',
        );
      }
      const userId = identities.body.identities[0].userId;
      log(
        `account: found ${userId} by the email of its ` +
          `${identities.body.identities[0].provider} identity`,
      );
      return (await expect([200], 'GET', `/users/${userId}`)).body;
    }
  }

  const created = await call('POST', '/users', {
    body: {
      userId: 'unique()',
      ...(person.email ? { email: person.email } : {}),
      ...(person.name ? { name: person.name.slice(0, 128) } : {}),
    },
  });
  if (created.status === 409) {
    throw new Refusal(
      409,
      'account_exists',
      'Another account took the email while this one was being created.',
    );
  }
  if (created.status !== 201) {
    throw new Error(
      `Appwrite answered ${created.status} to POST /users: ` +
        `${created.body.type ?? ''} ${created.body.message ?? ''}`,
    );
  }
  if (person.email && person.emailVerified) {
    await expect([200], 'PATCH', `/users/${created.body.$id}/verification`, {
      body: { emailVerification: true },
    });
  }
  log(
    `account: created ${created.body.$id}, email ${masked(person.email)}, ` +
      `name ${person.name ? 'given' : 'none'}`,
  );
  return created.body;
}

/** Gives a user that has no email the email of the provider. */
async function backfillEmail(user, person, { call, expect }, log) {
  if (user.email || !person.email) return;
  const updated = await call('PATCH', `/users/${user.$id}/email`, {
    body: { email: person.email },
  });
  if (updated.status === 409) {
    throw new Refusal(
      409,
      'account_exists',
      'The email of the provider belongs to another account.',
    );
  }
  if (updated.status !== 200) {
    throw new Error(
      `Appwrite answered ${updated.status} to PATCH /users/${user.$id}/email.`,
    );
  }
  if (person.emailVerified) {
    await expect([200], 'PATCH', `/users/${user.$id}/verification`, {
      body: { emailVerification: true },
    });
  }
  log(`account: ${user.$id} had no email, set ${masked(person.email)}`);
}

/** Everything the function does, apart from reading the request. */
export async function signIn(input, { settings, appwrite, fetch, log }) {
  const say = log ?? (() => {});
  const { provider, token } = input ?? {};
  if (typeof provider !== 'string' || typeof token !== 'string' || !token) {
    throw new Refusal(
      400,
      'request_invalid',
      'Send `provider` and `token` as strings.',
    );
  }
  say(`request: provider ${provider}, token of ${token.length} characters`);
  const verify = providers[provider];
  const providerSettings = settings[provider];
  if (!verify || !providerSettings) {
    throw new Refusal(
      400,
      'provider_unknown',
      `The provider ${provider} is not turned on. Turned on: ` +
        `${Object.keys(settings).join(', ') || 'none'}.`,
    );
  }
  const person = await verify(token, providerSettings, fetch);
  say(
    `provider: ${provider} knows the token: person ${person.id}, email ` +
      `${masked(person.email)}${person.emailVerified ? ' (confirmed)' : ''}`,
  );

  const api = server(appwrite, fetch);
  const user = await resolveUser(provider, person, api, say);
  if (user.status === false) {
    throw new Refusal(403, 'user_blocked', `The account ${user.$id} is blocked.`);
  }
  await backfillEmail(user, person, api, say);

  const label = linkLabel(provider, person.id);
  if (!(user.labels ?? []).includes(label)) {
    await api.expect([200], 'PUT', `/users/${user.$id}/labels`, {
      body: { labels: [...(user.labels ?? []), label] },
    });
    say(`account: linked ${user.$id} to ${provider} with the label ${label}`);
  }

  const issued = await api.expect([201], 'POST', `/users/${user.$id}/tokens`, {
    body: { length: 64, expire: SECRET_LIFETIME },
  });
  say(`secret: issued for ${user.$id}, lives ${SECRET_LIFETIME} seconds`);
  return {
    userId: user.$id,
    tokenId: issued.body.$id,
    secret: issued.body.secret,
  };
}

export default async ({ req, res, log, error }) => {
  const started = Date.now();
  const took = () => `${Date.now() - started} ms`;
  const settings = settingsFrom(process.env);
  const appwrite = {
    endpoint: process.env.APPWRITE_FUNCTION_API_ENDPOINT,
    project: process.env.APPWRITE_FUNCTION_PROJECT_ID,
    key: req.headers['x-appwrite-key'] ?? '',
  };
  log(
    `start: code ${process.env.APPWRITE_TYPED_VERSION ?? 'unknown'}, ` +
      `${req.method} ${req.path}, providers ` +
      `${Object.keys(settings).join(', ') || 'none'}, endpoint ` +
      `${appwrite.endpoint ?? 'MISSING'}, project ` +
      `${appwrite.project ?? 'MISSING'}, key ` +
      `${appwrite.key ? 'given' : 'MISSING'}`,
  );
  try {
    let input;
    try {
      input = req.bodyJson;
    } catch (failure) {
      log(`request: the body is not JSON: ${failure?.message ?? failure}`);
      input = undefined;
    }
    const result = await signIn(input, { settings, appwrite, fetch, log });
    log(`done: signed in ${result.userId} in ${took()}`);
    return res.json(result);
  } catch (failure) {
    if (failure instanceof Refusal) {
      log(
        `refused: ${failure.status} ${failure.type}: ${failure.message} ` +
          `(${took()})`,
      );
      return res.json(
        { type: failure.type, message: failure.message },
        failure.status,
      );
    }
    error(`failed after ${took()}: ${failure?.stack ?? failure}`);
    return res.json(
      { type: 'function_failed', message: 'The function failed.' },
      500,
    );
  }
};
