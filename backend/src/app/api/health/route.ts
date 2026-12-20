import { NextResponse } from 'next/server';
import { getSupabaseEnv } from '@/lib/supabase';

export const dynamic = 'force-dynamic';
export const preferredRegion = 'sin1';

export async function GET() {
  const t0 = performance.now();
  const env = getSupabaseEnv();
  let supabaseReachable = false;
  let supabaseStatus: number | null = null;
  let supabaseErrorCode: string | null = null;

  if (env) {
    try {
      // Lightweight Auth settings ping: validates URL + Publishable/Anon key & keeps Supabase free-tier active.
      const res = await fetch(`${env.url.replace(/\/$/, '')}/auth/v1/settings`, {
        headers: { apikey: env.anonKey },
        cache: 'no-store',
      });
      supabaseStatus = res.status;
      supabaseReachable = res.ok;
      if (!res.ok) supabaseErrorCode = `HTTP_${res.status}`;
    } catch {
      supabaseErrorCode = 'NETWORK_ERROR';
    }
  }

  const response = NextResponse.json({
    status: 'ok',
    service: 'kasir-kasly-backend',
    supabaseConfigured: Boolean(env),
    supabaseReachable,
    supabaseStatus,
    supabaseErrorCode,
    timestamp: new Date().toISOString(),
  });
  response.headers.set(
    'Server-Timing',
    `supabase;dur=${Math.max(0, Math.round(performance.now() - t0))}`,
  );
  return response;
}
