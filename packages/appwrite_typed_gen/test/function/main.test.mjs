// Tests of the deployed function, with the provider and the Appwrite server
// replaced by a fake `fetch`. Run by `dart test` through deploy_test.dart,
// or directly: node --test test/function/main.test.mjs
import assert from 'node:assert/strict';
import { test } from 'node:test';

import {
  linkLabel,
  masked,
  settingsFrom,
  signIn,
} from '../../lib/function/src/main.js';

const appwrite = { endpoint: 'https://aw.test/v1', project: 'shop', key: 'k' };
const settings = { yandex: { clientId: 'ours' } };
const yandex = 'GET https://login.yandex.ru/info';

const person = {
  id: '42',
  client_id: 'ours',
  default_email: 'ann@ya.ru',
  real_name: 'Ann Lee',
};

/**
 * A fake `fetch`. `routes` maps `'METHOD path'` to `[status, body]`, or to a
 * function of the decoded `queries[]` of the request that returns it.
 */
function fake(routes) {
  const calls = [];
  const fetch = async (address, options = {}) => {
    const url = new URL(address);
    const path = url.href.startsWith(appwrite.endpoint)
      ? url.pathname.replace('/v1', '')
      : `${url.origin}${url.pathname}`;
    const name = `${options.method ?? 'GET'} ${path}`;
    const queries = url.searchParams
      .getAll('queries[]')
      .map((one) => JSON.parse(one));
    const body = options.body ? JSON.parse(options.body) : undefined;
    calls.push({ name, queries, body, headers: options.headers });
    const route = routes[name] ?? [599, { message: `no route for ${name}` }];
    const [status, answer] =
      typeof route === 'function' ? route(queries, body) : route;
    return {
      status,
      ok: status >= 200 && status < 300,
      json: async () => answer,
      text: async () => (answer === undefined ? '' : JSON.stringify(answer)),
    };
  };
  return { fetch, calls, names: () => calls.map((call) => call.name) };
}

/** `GET /users` answering by what is asked: the label, or the email. */
const users = ({ byLabel = [], byEmail = [] }) => (queries) => {
  const found = queries[0].attribute === 'labels' ? byLabel : byEmail;
  return [200, { total: found.length, users: found }];
};

const noIdentities = [200, { total: 0, identities: [] }];
const token = (id) => ({
  [`POST /users/${id}/tokens`]: [
    201,
    { $id: `token-of-${id}`, secret: `secret-of-${id}` },
  ],
});
const labelled = (id) => ({ [`PUT /users/${id}/labels`]: [200, {}] });

async function run(routes, input = { provider: 'yandex', token: 'tok' }) {
  const faked = fake(routes);
  const lines = [];
  const result = await signIn(input, {
    settings,
    appwrite,
    fetch: faked.fetch,
    log: (line) => lines.push(line),
  });
  return { result, lines, ...faked };
}

const refusal = (status, type) => (error) =>
  error.status === status && error.type === type;

test('a person linked before is signed into the same account', async () => {
  const { result, names, calls } = await run({
    [yandex]: [200, person],
    'GET /users': users({
      byLabel: [{ $id: 'u1', status: true, email: 'old@ya.ru',
        labels: ['yandex42'] }],
    }),
    ...token('u1'),
  });

  assert.deepEqual(result, {
    userId: 'u1',
    tokenId: 'token-of-u1',
    secret: 'secret-of-u1',
  });
  assert.deepEqual(names(), [yandex, 'GET /users', 'POST /users/u1/tokens']);
  assert.deepEqual(calls[1].queries, [
    { method: 'contains', attribute: 'labels', values: ['yandex42'] },
  ]);
  assert.equal(calls[1].headers['x-appwrite-key'], 'k');
  assert.equal(calls[1].headers['x-appwrite-project'], 'shop');
  assert.deepEqual(calls[2].body, { length: 64, expire: 60 });
});

test('an account with the same confirmed email is adopted and linked',
  async () => {
    const { result, names, calls } = await run({
      [yandex]: [200, person],
      'GET /users': users({
        byEmail: [{ $id: 'u2', status: true, email: 'ann@ya.ru',
          emailVerification: true, labels: ['premium'] }],
      }),
      ...labelled('u2'),
      ...token('u2'),
    });

    assert.equal(result.userId, 'u2');
    assert.deepEqual(names(), [
      yandex,
      'GET /users',
      'GET /users',
      'PUT /users/u2/labels',
      'POST /users/u2/tokens',
    ]);
    assert.deepEqual(calls[2].queries, [
      { method: 'equal', attribute: 'email', values: ['ann@ya.ru'] },
    ]);
    assert.deepEqual(calls[3].body, { labels: ['premium', 'yandex42'] });
  });

test('an account whose email was never confirmed is claimed first',
  async () => {
    const { result, names, calls, lines } = await run({
      [yandex]: [200, person],
      'GET /users': users({
        byEmail: [{ $id: 'u3', status: true, email: 'ann@ya.ru',
          emailVerification: false, mfa: true, phone: '+7999', labels: [] }],
      }),
      'PATCH /users/u3/password': [200, {}],
      'DELETE /users/u3/sessions': [204, undefined],
      'PATCH /users/u3/mfa': [200, {}],
      'DELETE /users/u3/mfa/authenticators/totp': [404, {}],
      'GET /users/identities': [
        200,
        { total: 1, identities: [{ $id: 'i1', provider: 'github' }] },
      ],
      'DELETE /users/identities/i1': [204, undefined],
      'PATCH /users/u3/phone': [200, {}],
      'PATCH /users/u3/verification': [200, {}],
      ...labelled('u3'),
      ...token('u3'),
    });

    assert.equal(result.userId, 'u3');
    assert.deepEqual(names().slice(3), [
      'PATCH /users/u3/password',
      'DELETE /users/u3/sessions',
      'PATCH /users/u3/mfa',
      'DELETE /users/u3/mfa/authenticators/totp',
      'GET /users/identities',
      'DELETE /users/identities/i1',
      'PATCH /users/u3/phone',
      'PATCH /users/u3/verification',
      'PUT /users/u3/labels',
      'POST /users/u3/tokens',
    ]);
    assert.deepEqual(calls[3].body, { password: '' });
    assert.ok(lines.some((line) => line.includes('claimed u3')));
  });

test('an account found by the email of another identity is adopted',
  async () => {
    const { result } = await run({
      [yandex]: [200, person],
      'GET /users': users({}),
      'GET /users/identities': [
        200,
        { total: 1, identities: [{ userId: 'u4', provider: 'github' }] },
      ],
      'GET /users/u4': [200, { $id: 'u4', status: true, email: 'x@y.z',
        labels: [] }],
      ...labelled('u4'),
      ...token('u4'),
    });

    assert.equal(result.userId, 'u4');
  });

test('a new person gets a new account, confirmed and linked', async () => {
  const { result, calls } = await run({
    [yandex]: [200, person],
    'GET /users': users({}),
    'GET /users/identities': noIdentities,
    'POST /users': [201, { $id: 'u5', status: true, email: 'ann@ya.ru',
      labels: [] }],
    'PATCH /users/u5/verification': [200, {}],
    ...labelled('u5'),
    ...token('u5'),
  });

  assert.equal(result.userId, 'u5');
  const created = calls.find((call) => call.name === 'POST /users');
  assert.deepEqual(created.body, {
    userId: 'unique()',
    email: 'ann@ya.ru',
    name: 'Ann Lee',
  });
  assert.ok(calls.some((call) => call.name.endsWith('/verification')));
});

test('a person without an email gets an account without one', async () => {
  const { calls, names } = await run({
    [yandex]: [200, { id: '7', client_id: 'ours' }],
    'GET /users': users({}),
    'POST /users': [201, { $id: 'u6', status: true, labels: [] }],
    ...labelled('u6'),
    ...token('u6'),
  });

  assert.deepEqual(calls.find((call) => call.name === 'POST /users').body, {
    userId: 'unique()',
  });
  assert.ok(!names().some((name) => name.includes('verification')));
  assert.ok(!names().includes('GET /users/identities'));
});

test('a linked account without an email takes the email of the provider',
  async () => {
    const { names, calls } = await run({
      [yandex]: [200, person],
      'GET /users': users({
        byLabel: [{ $id: 'u7', status: true, email: '',
          labels: ['yandex42'] }],
      }),
      'PATCH /users/u7/email': [200, {}],
      'PATCH /users/u7/verification': [200, {}],
      ...token('u7'),
    });

    assert.ok(names().includes('PATCH /users/u7/email'));
    assert.deepEqual(
      calls.find((call) => call.name === 'PATCH /users/u7/email').body,
      { email: 'ann@ya.ru' },
    );
  });

test('refuses when that email belongs to another account', async () => {
  await assert.rejects(
    run({
      [yandex]: [200, person],
      'GET /users': users({
        byLabel: [{ $id: 'u7', status: true, email: '',
          labels: ['yandex42'] }],
      }),
      'PATCH /users/u7/email': [409, { message: 'taken' }],
    }),
    refusal(409, 'account_exists'),
  );
});

test('refuses a blocked account, claims nothing and issues nothing',
  async () => {
    const faked = fake({
      [yandex]: [200, person],
      'GET /users': users({
        byEmail: [{ $id: 'u8', status: false, email: 'ann@ya.ru',
          emailVerification: false, labels: [] }],
      }),
    });

    await assert.rejects(
      signIn({ provider: 'yandex', token: 't' },
        { settings, appwrite, fetch: faked.fetch }),
      refusal(403, 'user_blocked'),
    );
    assert.deepEqual(faked.names(), [yandex, 'GET /users', 'GET /users']);
  });

test('refuses a token the provider does not know', async () => {
  await assert.rejects(
    run({ [yandex]: [401, {}] }),
    refusal(401, 'token_invalid'),
  );
});

test('refuses a token issued for another application before touching the ' +
  'server', async () => {
  const faked = fake({ [yandex]: [200, { ...person, client_id: 'theirs' }] });

  await assert.rejects(
    signIn({ provider: 'yandex', token: 't' },
      { settings, appwrite, fetch: faked.fetch }),
    refusal(401, 'token_invalid'),
  );
  assert.equal(faked.calls.length, 1);
});

test('refuses a provider that is not turned on, and a malformed request',
  async () => {
    await assert.rejects(
      run({}, { provider: 'vk', token: 't' }),
      refusal(400, 'provider_unknown'),
    );
    await assert.rejects(
      run({}, { provider: 'yandex' }),
      refusal(400, 'request_invalid'),
    );
    await assert.rejects(run({}, null), refusal(400, 'request_invalid'));
  });

test('reports a provider that fails as 502', async () => {
  await assert.rejects(
    run({ [yandex]: [500, {}] }),
    refusal(502, 'provider_failed'),
  );
});

test('an answer of the server it does not expect fails with its text',
  async () => {
    await assert.rejects(
      run({
        [yandex]: [200, person],
        'GET /users': [401, { type: 'general_unauthorized_scope',
          message: 'missing scopes' }],
      }),
      /Appwrite answered 401 to GET \/users: general_unauthorized_scope/,
    );
  });

test('logs every step and never the token, the secret or the full email',
  async () => {
    const { lines } = await run({
      [yandex]: [200, person],
      'GET /users': users({}),
      'GET /users/identities': noIdentities,
      'POST /users': [201, { $id: 'u9', status: true, email: 'ann@ya.ru',
        labels: [] }],
      'PATCH /users/u9/verification': [200, {}],
      ...labelled('u9'),
      ...token('u9'),
    }, { provider: 'yandex', token: 'very-secret-token' });

    const all = lines.join('\n');
    assert.match(all, /request: provider yandex, token of 17 characters/);
    assert.match(all, /provider: yandex knows the token: person 42/);
    assert.match(all, /account: created u9, email a\*\*\*@ya\.ru/);
    assert.match(all, /account: linked u9 to yandex with the label yandex42/);
    assert.match(all, /secret: issued for u9/);
    assert.ok(!all.includes('very-secret-token'));
    assert.ok(!all.includes('secret-of-u9'));
    assert.ok(!all.includes('ann@ya.ru'));
  });

test('helpers', () => {
  assert.deepEqual(settingsFrom({ APPWRITE_TYPED_YANDEX_CLIENT_ID: 'ours' }), {
    yandex: { clientId: 'ours' },
  });
  assert.deepEqual(settingsFrom({}), {});
  assert.equal(linkLabel('yandex', '42'), 'yandex42');
  assert.equal(linkLabel('vk', 'id-1_2'), 'vkid12');
  assert.equal(masked('ann@ya.ru'), 'a***@ya.ru');
  assert.equal(masked(''), 'none');
});
