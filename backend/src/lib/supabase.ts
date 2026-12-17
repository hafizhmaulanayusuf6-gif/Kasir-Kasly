import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { NextResponse } from 'next/server';

export interface AuthContext {
  userId: string;
  supabase: SupabaseClient;
}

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

export async function authenticateRequest(
  request: Request,
): Promise<{ ok: true; context: AuthContext } | { ok: false; response: NextResponse }> {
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

  const { data, error } = await supabase.auth.getUser(token);
  if (error || !data.user) {
    return {
      ok: false,
      response: NextResponse.json(
        { error: 'Invalid or expired Supabase JWT' },
        { status: 401 },
      ),
    };
  }

  return {
    ok: true,
    context: {
      userId: data.user.id,
      supabase,
    },
  };
}
