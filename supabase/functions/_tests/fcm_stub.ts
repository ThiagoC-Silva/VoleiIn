// Dublê do FCM e do endpoint de token do Google, para os testes da send-push
// (research R10 de specs/012-notificacoes-etapa-a; docs/setup.md, 5.2).
//
// Responde pelo prefixo do token do aparelho:
//   unregistered-*  404, errorCode UNREGISTERED
//   invalid-*       400, INVALID_ARGUMENT sobre message.token
//   fail-*          500
//   outros          200
// Guarda as mensagens aceitas ou não, na ordem, e as mostra em GET /_received
// (DELETE /_received limpa). Os testes SP01 a SP05 o sobem no próprio processo;
// o scripts/functions-serve-stub.sh o roda como programa, para o SP06:
//
//   deno run --allow-net=0.0.0.0 _tests/fcm_stub.ts <porta>
//   deno run _tests/fcm_stub.ts --service-account <token_uri>
import { encodeBase64 } from '@std/encoding';

export const ACCESS_TOKEN = 'dubla-access-token';

export type FcmMessage = {
  token: string;
  notification?: { title?: string; body?: string };
  data?: Record<string, string>;
  android?: { priority?: string; notification?: { channel_id?: string } };
};

export type FcmStub = {
  url: string;
  // Mensagens recebidas em messages:send, na ordem.
  received: FcmMessage[];
  // Pedidos de token de acesso recebidos.
  tokenRequests: number;
  reset(): void;
  close(): Promise<void>;
};

const FCM_ERROR = 'type.googleapis.com/google.firebase.fcm.v1.FcmError';

function reply(token: string, project: string, n: number): Response {
  if (token.startsWith('unregistered-')) {
    return Response.json({
      error: {
        code: 404,
        message: 'Requested entity was not found.',
        status: 'NOT_FOUND',
        details: [{ '@type': FCM_ERROR, errorCode: 'UNREGISTERED' }],
      },
    }, { status: 404 });
  }
  if (token.startsWith('invalid-')) {
    return Response.json({
      error: {
        code: 400,
        message: 'The registration token is not a valid FCM registration token',
        status: 'INVALID_ARGUMENT',
        details: [
          { '@type': FCM_ERROR, errorCode: 'INVALID_ARGUMENT' },
          {
            '@type': 'type.googleapis.com/google.rpc.BadRequest',
            fieldViolations: [{
              field: 'message.token',
              description: 'Invalid registration token',
            }],
          },
        ],
      },
    }, { status: 400 });
  }
  if (token.startsWith('fail-')) {
    return Response.json(
      { error: { code: 500, message: 'Internal error encountered.', status: 'INTERNAL' } },
      { status: 500 },
    );
  }
  return Response.json({ name: `projects/${project}/messages/${n}` });
}

export function startFcmStub(port = 0, hostname = '127.0.0.1'): FcmStub {
  const stub: FcmStub = {
    url: '',
    received: [],
    tokenRequests: 0,
    reset() {
      stub.received.length = 0;
      stub.tokenRequests = 0;
    },
    close: async () => {},
  };
  const server = Deno.serve({ port, hostname, onListen() {} }, async (request) => {
    const path = new URL(request.url).pathname;
    if (path === '/_received') {
      if (request.method === 'DELETE') stub.reset();
      return Response.json(stub.received);
    }
    if (path === '/token') {
      const form = new URLSearchParams(await request.text());
      if (
        form.get('grant_type') !== 'urn:ietf:params:oauth:grant-type:jwt-bearer' ||
        (form.get('assertion') ?? '').split('.').length !== 3
      ) {
        return Response.json({ error: 'invalid_grant' }, { status: 400 });
      }
      stub.tokenRequests++;
      return Response.json({ access_token: ACCESS_TOKEN, expires_in: 3599, token_type: 'Bearer' });
    }
    const send = path.match(/^\/v1\/projects\/([^/]+)\/messages:send$/);
    if (send && request.method === 'POST') {
      if (request.headers.get('Authorization') !== `Bearer ${ACCESS_TOKEN}`) {
        return Response.json({ error: { code: 401, status: 'UNAUTHENTICATED' } }, { status: 401 });
      }
      const { message } = await request.json() as { message: FcmMessage };
      stub.received.push(message);
      return reply(message.token, send[1], stub.received.length);
    }
    return new Response('not found', { status: 404 });
  });
  stub.url = `http://${hostname === '0.0.0.0' ? '127.0.0.1' : hostname}:${server.addr.port}`;
  stub.close = () => server.shutdown();
  return stub;
}

// Conta de serviço falsa, com uma chave RSA gerada na hora, em base64 numa
// linha, como a FCM_SERVICE_ACCOUNT (docs/setup.md, seção 7).
export async function fakeServiceAccount(tokenUri: string): Promise<string> {
  const keys = await crypto.subtle.generateKey(
    {
      name: 'RSASSA-PKCS1-v1_5',
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
      hash: 'SHA-256',
    },
    true,
    ['sign', 'verify'],
  );
  const pkcs8 = new Uint8Array(await crypto.subtle.exportKey('pkcs8', keys.privateKey));
  const lines = encodeBase64(pkcs8).match(/.{1,64}/g)!.join('\n');
  const account = {
    type: 'service_account',
    project_id: 'voleiin-dubla',
    private_key_id: 'dubla',
    private_key: `-----BEGIN PRIVATE KEY-----\n${lines}\n-----END PRIVATE KEY-----\n`,
    client_email: 'push@voleiin-dubla.iam.gserviceaccount.com',
    token_uri: tokenUri,
  };
  return encodeBase64(new TextEncoder().encode(JSON.stringify(account)));
}

// Como programa: `<porta>` sobe o dublê; `--service-account <token_uri>`
// imprime uma conta de serviço falsa que aponta para ele.
if (import.meta.main) {
  if (Deno.args[0] === '--service-account') {
    console.log(await fakeServiceAccount(Deno.args[1]));
  } else {
    const port = Number(Deno.args[0] ?? '54398');
    startFcmStub(port, '0.0.0.0');
    console.log(`fcm_stub: listening on 0.0.0.0:${port}`);
  }
}
