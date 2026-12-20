import { NextResponse } from 'next/server';
import { storeProfilePayloadSchema } from '@/lib/schemas';
import { authenticateRequest, withServerTiming } from '@/lib/supabase';

export const dynamic = 'force-dynamic';
export const preferredRegion = 'sin1';

export async function POST(request: Request) {
  const auth = await authenticateRequest(request);
  if (!auth.ok) return auth.response;

  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return NextResponse.json({ error: 'Invalid JSON payload' }, { status: 400 });
  }

  const parsed = storeProfilePayloadSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { error: 'Validation failed', details: parsed.error.flatten() },
      { status: 400 },
    );
  }

  const { userId, supabase, authMs } = auth.context;
  const p = parsed.data;
  const dbStart = performance.now();

  const { error } = await supabase.from('store_profiles').upsert(
    {
      owner_id: userId,
      store_name: p.store_name,
      business_type: p.business_type,
      address: p.address,
      tax_rate_percent: p.tax_rate_percent,
      updated_at: p.updated_at,
    },
    { onConflict: 'owner_id' },
  );

  const dbMs = performance.now() - dbStart;
  if (error) {
    return withServerTiming(
      NextResponse.json(
        { error: 'Failed to sync store profile', details: error.message },
        { status: 500 },
      ),
      authMs,
      dbMs,
    );
  }

  return withServerTiming(NextResponse.json({ synced: true }), authMs, dbMs);
}
