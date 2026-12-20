import { NextResponse } from 'next/server';
import { syncTransactionsRequestSchema } from '@/lib/schemas';
import { authenticateRequest, withServerTiming } from '@/lib/supabase';
import { syncTransactionsWithRpcFallback } from '@/lib/sync-transactions';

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

  const parsed = syncTransactionsRequestSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { error: 'Validation failed', details: parsed.error.flatten() },
      { status: 400 },
    );
  }

  const { userId, supabase, authMs } = auth.context;
  const dbStart = performance.now();
  const result = await syncTransactionsWithRpcFallback(
    supabase,
    userId,
    parsed.data.transactions,
  );
  const dbMs = performance.now() - dbStart;

  if (result.errorMessage) {
    return withServerTiming(
      NextResponse.json(
        { error: 'Failed to sync transactions', details: result.errorMessage },
        { status: 500 },
      ),
      authMs,
      dbMs,
    );
  }

  return withServerTiming(
    NextResponse.json({
      syncedUuids: result.syncedUuids,
      skippedUuids: result.skippedUuids,
    }),
    authMs,
    dbMs,
  );
}
