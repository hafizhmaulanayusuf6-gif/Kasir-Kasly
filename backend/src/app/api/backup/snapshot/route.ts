import { NextResponse } from 'next/server';
import { authenticateRequest, withServerTiming } from '@/lib/supabase';

export const dynamic = 'force-dynamic';
export const preferredRegion = 'sin1';

const PAGE_SIZE = 1000;

async function fetchAllPages<T>(
  fetchPage: (
    from: number,
    to: number,
  ) => Promise<{ data: T[] | null; error: { message: string } | null }>,
): Promise<{ data: T[]; errorMessage: string | null }> {
  const rows: T[] = [];
  for (let from = 0; ; from += PAGE_SIZE) {
    const { data, error } = await fetchPage(from, from + PAGE_SIZE - 1);
    if (error) return { data: [], errorMessage: error.message };
    const chunk = data ?? [];
    rows.push(...chunk);
    if (chunk.length < PAGE_SIZE) break;
  }
  return { data: rows, errorMessage: null };
}

export async function GET(request: Request) {
  const auth = await authenticateRequest(request);
  if (!auth.ok) return auth.response;

  const { userId, supabase, authMs } = auth.context;
  const dbStart = performance.now();

  // 3 parallel queries (transactions + items embedded join) with >1,000-row range safety.
  const [profileRes, productsRes, transactionsRes] = await Promise.all([
    supabase
      .from('store_profiles')
      .select('store_name, business_type, address, tax_rate_percent, updated_at')
      .eq('owner_id', userId)
      .maybeSingle(),
    fetchAllPages<Record<string, unknown>>(async (from, to) => {
      const res = await supabase
        .from('products')
        .select('id, name, category, sell_price, cost_price, stock, is_deleted, updated_at')
        .eq('owner_id', userId)
        .order('updated_at', { ascending: false })
        .order('id', { ascending: false })
        .range(from, to);
      return { data: res.data as Record<string, unknown>[] | null, error: res.error };
    }),
    fetchAllPages<Record<string, unknown>>(async (from, to) => {
      const res = await supabase
        .from('transactions')
        .select(
          'client_uuid, receipt_code, customer_name, payment_method, subtotal, discount, tax, total, total_cogs, gross_profit, net_profit, created_at, items:transaction_items(id, transaction_uuid, product_id, product_name_snapshot, qty, unit_sell_price, unit_cost_price)',
        )
        .eq('owner_id', userId)
        .order('created_at', { ascending: false })
        .order('client_uuid', { ascending: false })
        .range(from, to);
      return { data: res.data as Record<string, unknown>[] | null, error: res.error };
    }),
  ]);

  const dbMs = performance.now() - dbStart;
  const errorDetails =
    profileRes.error?.message ??
    productsRes.errorMessage ??
    transactionsRes.errorMessage;
  if (errorDetails) {
    return withServerTiming(
      NextResponse.json(
        { error: 'Failed to load backup snapshot', details: errorDetails },
        { status: 500 },
      ),
      authMs,
      dbMs,
    );
  }

  const transactions = transactionsRes.data.map((tx) => ({
    ...tx,
    sync_status: 'synced',
    items: Array.isArray(tx.items) ? tx.items : [],
  }));

  return withServerTiming(
    NextResponse.json({
      exportedAt: new Date().toISOString(),
      storeProfile: profileRes.data ?? null,
      products: productsRes.data,
      transactions,
    }),
    authMs,
    dbMs,
  );
}
