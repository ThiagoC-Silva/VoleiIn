// FCM pela API HTTP v1 (docs/contratos-api.md, seção 8, send-push; research R9
// de specs/012-notificacoes-etapa-a): a conta de serviço, o token de acesso do
// Google e o envio de uma mensagem.
import { decodeBase64, encodeBase64Url } from '@std/encoding';

export const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';
export const DEFAULT_FCM_BASE_URL = 'https://fcm.googleapis.com';
export const DEFAULT_GOOGLE_TOKEN_URL = 'https://oauth2.googleapis.com/token';

export type ServiceAccount = { project_id: string; client_email: string; private_key: string };

// FCM_SERVICE_ACCOUNT: o JSON da conta de serviço em base64 numa linha
// (docs/setup.md, seção 7).
export function parseServiceAccount(base64: string): ServiceAccount {
  const account = JSON.parse(new TextDecoder().decode(decodeBase64(base64.trim())));
  if (!account.project_id || !account.client_email || !account.private_key) {
    throw new Error('FCM_SERVICE_ACCOUNT without project_id, client_email or private_key');
  }
  return account;
}

async function importKey(pem: string): Promise<CryptoKey> {
  const body = pem.replace(/-----(BEGIN|END) PRIVATE KEY-----/g, '').replace(/\s+/g, '');
  return await crypto.subtle.importKey(
    'pkcs8',
    decodeBase64(body),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
}

function part(value: unknown): string {
  return encodeBase64Url(new TextEncoder().encode(JSON.stringify(value)));
}

// O token de acesso fica na memória até 5 minutos antes de vencer.
export class AccessTokens {
  #token = '';
  #expiresAt = 0;
  #key: Promise<CryptoKey> | undefined;

  constructor(private account: ServiceAccount, private tokenUrl: string) {}

  async get(): Promise<string> {
    if (this.#token && Date.now() < this.#expiresAt - 5 * 60_000) return this.#token;
    this.#key ??= importKey(this.account.private_key);
    const now = Math.floor(Date.now() / 1000);
    const unsigned = `${part({ alg: 'RS256', typ: 'JWT' })}.${
      part({
        iss: this.account.client_email,
        scope: FCM_SCOPE,
        aud: this.tokenUrl,
        iat: now,
        exp: now + 3600,
      })
    }`;
    const signature = await crypto.subtle.sign(
      'RSASSA-PKCS1-v1_5',
      await this.#key,
      new TextEncoder().encode(unsigned),
    );
    const response = await fetch(this.tokenUrl, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        assertion: `${unsigned}.${encodeBase64Url(new Uint8Array(signature))}`,
      }),
    });
    if (!response.ok) {
      await response.body?.cancel();
      throw new Error(`google token: HTTP ${response.status}`);
    }
    const { access_token, expires_in } = await response.json();
    this.#token = access_token;
    this.#expiresAt = Date.now() + Number(expires_in ?? 3600) * 1000;
    return this.#token;
  }
}

export type Message = {
  token: string;
  title: string;
  body: string;
  data: Record<string, string>;
};

export type Outcome = 'sent' | 'invalid_token' | 'failed';

type FcmError = {
  error?: {
    status?: string;
    message?: string;
    details?: {
      errorCode?: string;
      fieldViolations?: { field?: string }[];
    }[];
  };
};

// Token que o FCM recusa como inválido: UNREGISTERED, ou INVALID_ARGUMENT sobre
// o token (contratos-api.md, seção 8).
export function isInvalidToken(error: FcmError): boolean {
  const details = error.error?.details ?? [];
  const codes = details.map((d) => d.errorCode);
  if (codes.includes('UNREGISTERED')) return true;
  if (!codes.includes('INVALID_ARGUMENT') && error.error?.status !== 'INVALID_ARGUMENT') {
    return false;
  }
  const onToken = details.some((d) =>
    (d.fieldViolations ?? []).some((v) => v.field === 'message.token')
  );
  return onToken || /registration token/i.test(error.error?.message ?? '');
}

export async function send(
  baseUrl: string,
  projectId: string,
  accessToken: string,
  message: Message,
): Promise<{ outcome: Outcome; status: number; code?: string }> {
  const response = await fetch(`${baseUrl}/v1/projects/${projectId}/messages:send`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${accessToken}` },
    body: JSON.stringify({
      message: {
        token: message.token,
        notification: { title: message.title, body: message.body },
        data: message.data,
        android: { priority: 'HIGH', notification: { channel_id: 'voleiin' } },
      },
    }),
  });
  if (response.ok) {
    await response.body?.cancel();
    return { outcome: 'sent', status: response.status };
  }
  let error: FcmError = {};
  try {
    error = await response.json();
  } catch {
    // Corpo que não é JSON: conta como falha comum.
  }
  const code = error.error?.details?.find((d) => d.errorCode)?.errorCode ?? error.error?.status;
  return {
    outcome: isInvalidToken(error) ? 'invalid_token' : 'failed',
    status: response.status,
    code,
  };
}
