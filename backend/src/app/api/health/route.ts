import { NextResponse } from 'next/server';
import { createAnonClient } from '@/lib/supabase';

export const dynamic = 'force-dynamic';

export async function GET() {
  const client = createAnonClient();
  let supabaseReachable = false;

  if (client) {
    // Lightweight query to keep Supabase free-tier active via weekly Vercel Cron.
    const { error } = await client
      .from('products')
      .select('id', { count: 'exact', head: true });
    supabaseReachable = !error || error.code === '42501';
  }

  return NextResponse.json({
    status: 'ok',
    service: 'kasir-kasly-backend',
    supabaseConfigured: Boolean(client),
    supabaseReachable,
    timestamp: new Date().toISOString(),
  });
}
