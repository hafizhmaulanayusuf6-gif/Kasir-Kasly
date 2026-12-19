import { NextResponse } from 'next/server';
import { authenticateRequest } from '@/lib/supabase';

export const dynamic = 'force-dynamic';

export async function GET(request: Request) {
  const auth = await authenticateRequest(request);
  if (!auth.ok) return auth.response;

  const { userId, supabase } = auth.context;

  const [profileRes, productsRes, transactionsRes, itemsRes] = await Promise.all([
    supabase
      .from('store_profiles')
      .select('store_name, business_type, address, tax_rate_percent, updated_at')
      .eq('owner_id', userId)
      .maybeSingle(),
    supabase
      .from('products')
      .select('id, name, category, sell_price, cost_price, stock, is_deleted, updated_at')
      .eq('owner_id', userId)
      .order('updated_at', { ascending: false }),
    supabase
      .from('transactions')
      .select(
        'client_uuid, receipt_code, customer_name, payment_method, subtotal, discount, tax, total, total_cogs, gross_profit, net_profit, created_at',
      )
      .eq('owner_id', userId)
      .order('created_at', { ascending: false }),
    supabase
      .from('transaction_items')
      .select(
        'id, transaction_uuid, product_id, product_name_snapshot, qty, unit_sell_price, unit_cost_price',
      )
      .eq('owner_id', userId),
  ]);

  if (
    profileRes.error ||
    productsRes.error ||
    transactionsRes.error ||
    itemsRes.error
  ) {
    return NextResponse.json(
      {
        error: 'Failed to load backup snapshot',
        details:
          profileRes.error?.message ??
          productsRes.error?.message ??
          transactionsRes.error?.message ??
          itemsRes.error?.message,
      },
      { status: 500 },
    );
  }

  const itemsByTx = new Map<string, Array<Record<string, unknown>>>();
  for (const item of itemsRes.data ?? []) {
    const key = String(item.transaction_uuid);
    const list = itemsByTx.get(key) ?? [];
    list.push(item);
    itemsByTx.set(key, list);
  }

  const transactions = (transactionsRes.data ?? []).map((tx) => ({
    ...tx,
    sync_status: 'synced',
    items: itemsByTx.get(String(tx.client_uuid)) ?? [],
  }));

  return NextResponse.json({
    exportedAt: new Date().toISOString(),
    storeProfile: profileRes.data ?? null,
    products: productsRes.data ?? [],
    transactions,
  });
}
