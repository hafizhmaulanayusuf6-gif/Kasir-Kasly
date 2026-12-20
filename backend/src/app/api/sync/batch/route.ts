import { NextResponse } from 'next/server';
import { syncBatchRequestSchema } from '@/lib/schemas';
import { authenticateRequest, withServerTiming } from '@/lib/supabase';
import {
  syncTransactionsWithRpcFallback,
  type SyncTransactionsResult,
} from '@/lib/sync-transactions';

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

  const parsed = syncBatchRequestSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { error: 'Validation failed', details: parsed.error.flatten() },
      { status: 400 },
    );
  }

  const { userId, supabase, authMs } = auth.context;
  const { storeProfile, products = [], transactions = [] } = parsed.data;
  const dbStart = performance.now();

  const [profileErr, productsErr, txResult] = await Promise.all([
    storeProfile
      ? supabase
          .from('store_profiles')
          .upsert(
            {
              owner_id: userId,
              store_name: storeProfile.store_name,
              business_type: storeProfile.business_type,
              address: storeProfile.address,
              tax_rate_percent: storeProfile.tax_rate_percent,
              updated_at: storeProfile.updated_at,
            },
            { onConflict: 'owner_id' },
          )
          .then((r) => r.error?.message ?? null)
      : Promise.resolve(null),
    products.length > 0
      ? supabase
          .from('products')
          .upsert(
            products.map((p) => ({
              owner_id: userId,
              id: p.id,
              name: p.name,
              category: p.category,
              sell_price: p.sell_price,
              cost_price: p.cost_price,
              stock: p.stock,
              is_deleted: p.is_deleted,
              updated_at: p.updated_at,
            })),
            { onConflict: 'owner_id,id' },
          )
          .then((r) => r.error?.message ?? null)
      : Promise.resolve(null),
    transactions.length > 0
      ? syncTransactionsWithRpcFallback(supabase, userId, transactions)
      : Promise.resolve<SyncTransactionsResult>({
          syncedUuids: [],
          skippedUuids: [],
        }),
  ]);

  const dbMs = performance.now() - dbStart;
  const firstError = profileErr ?? productsErr ?? txResult.errorMessage;
  if (firstError) {
    return withServerTiming(
      NextResponse.json(
        { error: 'Failed to process sync batch', details: firstError },
        { status: 500 },
      ),
      authMs,
      dbMs,
    );
  }

  return withServerTiming(
    NextResponse.json({
      syncedProfile: Boolean(storeProfile),
      syncedProductIds: products.map((p) => p.id),
      syncedTransactionUuids: txResult.syncedUuids,
      skippedTransactionUuids: txResult.skippedUuids,
    }),
    authMs,
    dbMs,
  );
}
