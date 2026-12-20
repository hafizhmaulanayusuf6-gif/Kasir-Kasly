-- Kasir Kasly — Supabase PostgreSQL Schema, RLS (initPlan) & Atomic Sync RPC
-- Jalankan file ini di Supabase SQL Editor (aman dijalankan ulang / idempoten).

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. Tabel Profil Toko (1 profil per akun UMKM)
CREATE TABLE IF NOT EXISTS public.store_profiles (
  owner_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  store_name TEXT NOT NULL DEFAULT 'Kasir Kasly',
  business_type TEXT NOT NULL DEFAULT 'Kuliner / F&B',
  address TEXT NOT NULL DEFAULT '',
  tax_rate_percent INTEGER NOT NULL DEFAULT 0 CHECK (tax_rate_percent BETWEEN 0 AND 100),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Tabel Produk (Katalog per kasir/pemilik toko — mendukung kategori bebas UMKM)
CREATE TABLE IF NOT EXISTS public.products (
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  id TEXT NOT NULL,
  name TEXT NOT NULL,
  category TEXT NOT NULL CHECK (char_length(trim(category)) BETWEEN 1 AND 40),
  sell_price INTEGER NOT NULL CHECK (sell_price >= 0),
  cost_price INTEGER NOT NULL CHECK (cost_price >= 0),
  stock INTEGER NOT NULL CHECK (stock >= 0),
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (owner_id, id)
);

-- Migrasi aman untuk database lama yang masih memakai CHECK (category IN ('Makanan','Minuman','Snack'))
ALTER TABLE public.products DROP CONSTRAINT IF EXISTS products_category_check;
ALTER TABLE public.products
  ADD CONSTRAINT products_category_check
  CHECK (char_length(trim(category)) BETWEEN 1 AND 40);

-- 3. Tabel Transaksi (Idempotent via PRIMARY KEY client_uuid)
CREATE TABLE IF NOT EXISTS public.transactions (
  client_uuid UUID PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  receipt_code TEXT NOT NULL,
  customer_name TEXT NOT NULL DEFAULT 'Pelanggan Umum',
  payment_method TEXT NOT NULL CHECK (payment_method IN ('CASH', 'EWALLET')),
  subtotal INTEGER NOT NULL CHECK (subtotal >= 0),
  discount INTEGER NOT NULL DEFAULT 0 CHECK (discount >= 0),
  tax INTEGER NOT NULL DEFAULT 0 CHECK (tax >= 0),
  total INTEGER NOT NULL CHECK (total >= 0),
  total_cogs INTEGER NOT NULL CHECK (total_cogs >= 0),
  gross_profit INTEGER NOT NULL,
  net_profit INTEGER NOT NULL,
  created_at TIMESTAMPTZ NOT NULL,
  synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Hapus unique constraint duplikat dari schema lama (client_uuid sudah PRIMARY KEY)
ALTER TABLE public.transactions DROP CONSTRAINT IF EXISTS transactions_client_uuid_unique;

-- 4. Tabel Item Transaksi (Menyimpan snapshot unit_cost_price & unit_sell_price)
CREATE TABLE IF NOT EXISTS public.transaction_items (
  id TEXT PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  transaction_uuid UUID NOT NULL REFERENCES public.transactions(client_uuid) ON DELETE CASCADE,
  product_id TEXT NOT NULL,
  product_name_snapshot TEXT NOT NULL,
  qty INTEGER NOT NULL CHECK (qty > 0),
  unit_sell_price INTEGER NOT NULL CHECK (unit_sell_price >= 0),
  unit_cost_price INTEGER NOT NULL CHECK (unit_cost_price >= 0)
);

-- Indeks Performa (tanpa indeks duplikat)
CREATE INDEX IF NOT EXISTS idx_products_owner_updated
  ON public.products (owner_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_transactions_owner_created
  ON public.transactions (owner_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_transaction_items_tx_uuid
  ON public.transaction_items (transaction_uuid);

-- Composite index menggantikan idx_transaction_items_owner tunggal
CREATE INDEX IF NOT EXISTS idx_transaction_items_owner_tx
  ON public.transaction_items (owner_id, transaction_uuid);

DROP INDEX IF EXISTS public.idx_transaction_items_owner;

-- Aktifkan Row Level Security (RLS) ketat dengan initPlan (select auth.uid())
-- Dievaluasi 1x per query, bukan per baris.
ALTER TABLE public.store_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transaction_items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "store_profiles_owner_all" ON public.store_profiles;
CREATE POLICY "store_profiles_owner_all"
  ON public.store_profiles
  FOR ALL
  USING ((select auth.uid()) = owner_id)
  WITH CHECK ((select auth.uid()) = owner_id);

DROP POLICY IF EXISTS "products_owner_all" ON public.products;
CREATE POLICY "products_owner_all"
  ON public.products
  FOR ALL
  USING ((select auth.uid()) = owner_id)
  WITH CHECK ((select auth.uid()) = owner_id);

DROP POLICY IF EXISTS "transactions_owner_all" ON public.transactions;
CREATE POLICY "transactions_owner_all"
  ON public.transactions
  FOR ALL
  USING ((select auth.uid()) = owner_id)
  WITH CHECK ((select auth.uid()) = owner_id);

DROP POLICY IF EXISTS "transaction_items_owner_all" ON public.transaction_items;
CREATE POLICY "transaction_items_owner_all"
  ON public.transaction_items
  FOR ALL
  USING ((select auth.uid()) = owner_id)
  WITH CHECK ((select auth.uid()) = owner_id);

-- 5. RPC Atomik: insert batch transaksi + item dalam 1 round-trip SQL (ACID + idempoten)
CREATE OR REPLACE FUNCTION public.sync_transactions_batch(p_transactions jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
AS $$
DECLARE
  v_owner_id UUID := auth.uid();
  v_synced_uuids UUID[] := ARRAY[]::UUID[];
  v_skipped_uuids UUID[] := ARRAY[]::UUID[];
BEGIN
  IF v_owner_id IS NULL THEN
    RAISE EXCEPTION 'Unauthorized';
  END IF;

  IF p_transactions IS NULL OR jsonb_typeof(p_transactions) <> 'array' THEN
    RETURN jsonb_build_object('syncedUuids', '[]'::jsonb, 'skippedUuids', '[]'::jsonb);
  END IF;

  WITH input_tx AS (
    SELECT *
    FROM jsonb_to_recordset(p_transactions) AS x(
      client_uuid UUID,
      receipt_code TEXT,
      customer_name TEXT,
      payment_method TEXT,
      subtotal INTEGER,
      discount INTEGER,
      tax INTEGER,
      total INTEGER,
      total_cogs INTEGER,
      gross_profit INTEGER,
      net_profit INTEGER,
      created_at TIMESTAMPTZ,
      items jsonb
    )
  ),
  inserted AS (
    INSERT INTO public.transactions (
      client_uuid,
      owner_id,
      receipt_code,
      customer_name,
      payment_method,
      subtotal,
      discount,
      tax,
      total,
      total_cogs,
      gross_profit,
      net_profit,
      created_at
    )
    SELECT
      client_uuid,
      v_owner_id,
      receipt_code,
      COALESCE(NULLIF(customer_name, ''), 'Pelanggan Umum'),
      payment_method,
      subtotal,
      COALESCE(discount, 0),
      COALESCE(tax, 0),
      total,
      total_cogs,
      gross_profit,
      net_profit,
      created_at
    FROM input_tx
    ON CONFLICT (client_uuid) DO NOTHING
    RETURNING client_uuid
  ),
  inserted_items AS (
    INSERT INTO public.transaction_items (
      id,
      owner_id,
      transaction_uuid,
      product_id,
      product_name_snapshot,
      qty,
      unit_sell_price,
      unit_cost_price
    )
    SELECT
      i.id,
      v_owner_id,
      t.client_uuid,
      i.product_id,
      i.product_name_snapshot,
      i.qty,
      i.unit_sell_price,
      i.unit_cost_price
    FROM input_tx t
    INNER JOIN inserted ins ON ins.client_uuid = t.client_uuid
    CROSS JOIN LATERAL jsonb_to_recordset(COALESCE(t.items, '[]'::jsonb)) AS i(
      id TEXT,
      product_id TEXT,
      product_name_snapshot TEXT,
      qty INTEGER,
      unit_sell_price INTEGER,
      unit_cost_price INTEGER
    )
    ON CONFLICT (id) DO NOTHING
  )
  SELECT
    COALESCE(array_agg(t.client_uuid) FILTER (WHERE ins.client_uuid IS NOT NULL), ARRAY[]::UUID[]),
    COALESCE(array_agg(t.client_uuid) FILTER (WHERE ins.client_uuid IS NULL), ARRAY[]::UUID[])
  INTO v_synced_uuids, v_skipped_uuids
  FROM input_tx t
  LEFT JOIN inserted ins ON ins.client_uuid = t.client_uuid;

  RETURN jsonb_build_object(
    'syncedUuids', to_jsonb(v_synced_uuids),
    'skippedUuids', to_jsonb(v_skipped_uuids)
  );
END;
$$;

-- Beri hak akses role authenticated (tetap dibatasi ketat oleh RLS owner_id di atas)
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE
  ON public.store_profiles, public.products, public.transactions, public.transaction_items
  TO authenticated;
GRANT EXECUTE ON FUNCTION public.sync_transactions_batch(jsonb) TO authenticated;
