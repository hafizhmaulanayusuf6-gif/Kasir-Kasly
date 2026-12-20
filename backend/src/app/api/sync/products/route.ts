import { NextResponse } from 'next/server';
import { syncProductsRequestSchema } from '@/lib/schemas';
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

  const parsed = syncProductsRequestSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { error: 'Validation failed', details: parsed.error.flatten() },
      { status: 400 },
    );
  }

  const { userId, supabase, authMs } = auth.context;
  const productRows = parsed.data.products.map((p) => ({
    owner_id: userId,
    id: p.id,
    name: p.name,
    category: p.category,
    sell_price: p.sell_price,
    cost_price: p.cost_price,
    stock: p.stock,
    is_deleted: p.is_deleted,
    updated_at: p.updated_at,
  }));

  const dbStart = performance.now();
  const { error } = await supabase
    .from('products')
    .upsert(productRows, { onConflict: 'owner_id,id' });
  const dbMs = performance.now() - dbStart;

  if (error) {
    return withServerTiming(
      NextResponse.json(
        { error: 'Failed to sync products', details: error.message },
        { status: 500 },
      ),
      authMs,
      dbMs,
    );
  }

  return withServerTiming(
    NextResponse.json({
      syncedIds: parsed.data.products.map((p) => p.id),
    }),
    authMs,
    dbMs,
  );
}
