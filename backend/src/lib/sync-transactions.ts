import type { SupabaseClient } from '@supabase/supabase-js';
import type { TransactionPayload } from '@/lib/schemas';

export interface SyncTransactionsResult {
  syncedUuids: string[];
  skippedUuids: string[];
  errorMessage?: string;
}

export async function syncTransactionsWithRpcFallback(
  supabase: SupabaseClient,
  userId: string,
  transactions: TransactionPayload[],
): Promise<SyncTransactionsResult> {
  if (transactions.length === 0) {
    return { syncedUuids: [], skippedUuids: [] };
  }

  const rpcRes = await supabase.rpc('sync_transactions_batch', {
    p_transactions: transactions,
  });

  if (!rpcRes.error && rpcRes.data && typeof rpcRes.data === 'object') {
    const data = rpcRes.data as {
      syncedUuids?: unknown[];
      skippedUuids?: unknown[];
    };
    return {
      syncedUuids: Array.isArray(data.syncedUuids)
        ? data.syncedUuids.map(String)
        : [],
      skippedUuids: Array.isArray(data.skippedUuids)
        ? data.skippedUuids.map(String)
        : [],
    };
  }

  // Zero-downtime fallback when Vercel deploys before schema.sql RPC is applied in Supabase.
  const isMissingRpc =
    rpcRes.error?.code === 'PGRST202' || rpcRes.error?.code === '42883';
  if (rpcRes.error && !isMissingRpc) {
    return {
      syncedUuids: [],
      skippedUuids: [],
      errorMessage: rpcRes.error.message,
    };
  }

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

  const { data: insertedRows, error: txError } = await supabase
    .from('transactions')
    .upsert(txRows, { onConflict: 'client_uuid', ignoreDuplicates: true })
    .select('client_uuid');

  if (txError) {
    return {
      syncedUuids: [],
      skippedUuids: [],
      errorMessage: txError.message,
    };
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
        return {
          syncedUuids: [],
          skippedUuids: [],
          errorMessage: itemsError.message,
        };
      }
    }
  }

  return { syncedUuids, skippedUuids };
}
