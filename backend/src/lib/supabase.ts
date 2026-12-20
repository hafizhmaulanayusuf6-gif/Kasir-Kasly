import { createClient, type JWK, type SupabaseClient } from '@supabase/supabase-js';
import { NextResponse } from 'next/server';

export interface AuthContext {
  userId: string;
  supabase: SupabaseClient;
  authMs: number;
}

type JwksCache = { keys: JWK[] };

const JWKS_TTL_MS = 10 * 60 * 1000;
let cachedJwks: JwksCache | null = null;
let cachedJwksUrl = '';
let jwksFetchedAt = 0;
let jwksInFlight: Promise<JwksCache | null> | null = null;

export function getSupabaseEnv(): { url: string; anonKey: string } | null {
  const url = (
    process.env.SUPABASE_URL ?? process.env.NEXT_PUBLIC_SUPABASE_URL
  )?.trim();
  const anonKey = (
    process.env.SUPABASE_ANON_KEY ??
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY
  )?.trim();
  if (!url || !anonKey) return null;
  return { url, anonKey };
}

export function createAnonClient(): SupabaseClient | null {
  const env = getSupabaseEnv();
  if (!env) return null;
  return createClient(env.url, env.anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

function decodeJwtHeader(token: string): { alg?: string; kid?: string } | null {
  try {
    const part = token.split('.')[0];
    if (!part) return null;
    return JSON.parse(Buffer.from(part, 'base64url').toString('utf8')) as {
      alg?: string;
      kid?: string;
    };
  } catch {
    return null;
  }
}

async function fetchJwksCached(
  supabaseUrl: string,
  forceRefresh = false,
): Promise<JwksCache | null> {
  const normalizedUrl = supabaseUrl.replace(/\/$/, '');
  const now = Date.now();
  if (
    !forceRefresh &&
    cachedJwks &&
    cachedJwksUrl === normalizedUrl &&
    now - jwksFetchedAt < JWKS_TTL_MS
  ) {
    return cachedJwks;
  }

  if (jwksInFlight && !forceRefresh) {
    return jwksInFlight;
  }

  jwksInFlight = (async () => {
    try {
      const res = await fetch(`${normalizedUrl}/auth/v1/.well-known/jwks.json`, {
        cache: 'no-store',
      });
      if (!res.ok) return null;
      const data = (await res.json()) as { keys?: JWK[] };
      if (!Array.isArray(data.keys) || data.keys.length === 0) return null;
      cachedJwks = { keys: data.keys };
      cachedJwksUrl = normalizedUrl;
      jwksFetchedAt = Date.now();
      return cachedJwks;
    } catch {
      return null;
    } finally {
      jwksInFlight = null;
    }
  })();

  return jwksInFlight;
}

export function withServerTiming(
  response: NextResponse,
  authMs: number,
  dbMs: number,
): NextResponse {
  response.headers.set(
    'Server-Timing',
    `auth;dur=${Math.max(0, Math.round(authMs))}, db;dur=${Math.max(0, Math.round(dbMs))}`,
  );
  return response;
}

export async function authenticateRequest(
  request: Request,
): Promise<{ ok: true; context: AuthContext } | { ok: false; response: NextResponse }> {
  const t0 = performance.now();
  const env = getSupabaseEnv();
  if (!env) {
    return {
      ok: false,
      response: NextResponse.json(
        { error: 'Server misconfigured: SUPABASE_URL / SUPABASE_ANON_KEY missing' },
        { status: 500 },
      ),
    };
  }

  const authHeader = request.headers.get('authorization') ?? '';
  if (!authHeader.startsWith('Bearer ')) {
    return {
      ok: false,
      response: NextResponse.json(
        { error: 'Missing Bearer token' },
        { status: 401 },
      ),
    };
  }

  const token = authHeader.slice(7).trim();
  if (!token) {
    return {
      ok: false,
      response: NextResponse.json(
        { error: 'Empty Bearer token' },
        { status: 401 },
      ),
    };
  }

  const supabase = createClient(env.url, env.anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: {
      headers: { Authorization: `Bearer ${token}` },
    },
  });

  const header = decodeJwtHeader(token);
  const canVerifyLocally =
    Boolean(header?.alg) &&
    !header!.alg!.startsWith('HS') &&
    Boolean(header?.kid);

  if (canVerifyLocally) {
    let jwks = await fetchJwksCached(env.url);
    if (jwks && !jwks.keys.some((k) => k.kid === header!.kid)) {
      // Key rotated — refresh JWKS once before falling back.
      jwks = await fetchJwksCached(env.url, true);
    }
    if (jwks && jwks.keys.some((k) => k.kid === header!.kid)) {
      const { data: claimsData, error: claimsError } = await supabase.auth.getClaims(
        token,
        { jwks },
      );
      if (claimsError || !claimsData?.claims?.sub) {
        return {
          ok: false,
          response: withServerTiming(
            NextResponse.json(
              { error: 'Invalid or expired Supabase JWT' },
              { status: 401 },
            ),
            performance.now() - t0,
            0,
          ),
        };
      }
      return {
        ok: true,
        context: {
          userId: String(claimsData.claims.sub),
          supabase,
          authMs: Math.round(performance.now() - t0),
        },
      };
    }
  }

  // Fallback for symmetric HS* tokens or when JWKS endpoint is temporarily unavailable.
  const { data, error } = await supabase.auth.getUser(token);
  if (error || !data.user) {
    return {
      ok: false,
      response: withServerTiming(
        NextResponse.json(
          { error: 'Invalid or expired Supabase JWT' },
          { status: 401 },
        ),
        performance.now() - t0,
        0,
      ),
    };
  }

  return {
    ok: true,
    context: {
      userId: data.user.id,
      supabase,
      authMs: Math.round(performance.now() - t0),
    },
  };
}
