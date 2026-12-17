import { NextResponse } from 'next/server';
import { syncTransactionsRequestSchema } from '@/lib/schemas';
import { authenticateRequest } from '@/lib/supabase';

export const dynamic = 'force-dynamic';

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

  const { userId, supabase } = auth.context;
  const transactions = parsed.data.transactions;

  const txRows = transactions.map((tx) => ({
    client_uuid: tx.client_uuid,
    owner_id: userId,
    receipt_code: tx.receipt_code,
    customer_name: tx.customer_name,
    payment_method: tx.payment_method,
    subtotal: tx.subtotal,
    discount: tx.discount,
    tax: tx.tax,
    total: tx.total,
    total_cogs: tx.total_cogs,
    gross_profit: tx.gross_profit,
    net_profit: tx.net_profit,
    created_at: tx.created_at,
  }));

  // Idempotent insert: ON CONFLICT (client_uuid) DO NOTHING
  const { data: insertedRows, error: txError } = await supabase
    .from('transactions')
    .upsert(txRows, { onConflict: 'client_uuid', ignoreDuplicates: true })
    .select('client_uuid');

  if (txError) {
    return NextResponse.json(
      { error: 'Failed to sync transactions', details: txError.message },
      { status: 500 },
    );
  }

  const syncedSet = new Set(
    (insertedRows ?? []).map((row) => String(row.client_uuid)),
  );
  const syncedUuids: string[] = [];
  const skippedUuids: string[] = [];

  for (const tx of transactions) {
    if (syncedSet.has(tx.client_uuid)) {
      syncedUuids.push(tx.client_uuid);
    } else {
      skippedUuids.push(tx.client_uuid);
    }
  }

  if (syncedUuids.length > 0) {
    const itemRows = transactions
      .filter((tx) => syncedSet.has(tx.client_uuid))
      .flatMap((tx) =>
        tx.items.map((item) => ({
          id: item.id,
          owner_id: userId,
          transaction_uuid: tx.client_uuid,
          product_id: item.product_id,
          product_name_snapshot: item.product_name_snapshot,
          qty: item.qty,
          unit_sell_price: item.unit_sell_price,
          unit_cost_price: item.unit_cost_price,
        })),
      );

    if (itemRows.length > 0) {
      const { error: itemsError } = await supabase
        .from('transaction_items')
        .upsert(itemRows, { onConflict: 'id', ignoreDuplicates: true });

      if (itemsError) {
        return NextResponse.json(
          { error: 'Failed to sync transaction items', details: itemsError.message },
          { status: 500 },
        );
      }
    }
  }

  return NextResponse.json({ syncedUuids, skippedUuids });
}
