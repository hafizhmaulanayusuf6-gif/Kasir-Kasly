-- Kasir Kasly — Supabase PostgreSQL Schema & Row Level Security (RLS)
-- Jalankan file ini di Supabase SQL Editor sebelum deploy backend Vercel.

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. Tabel Produk (Katalog per kasir/pemilik toko)
CREATE TABLE IF NOT EXISTS public.products (
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  id TEXT NOT NULL,
  name TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('Makanan', 'Minuman', 'Snack')),
  sell_price INTEGER NOT NULL CHECK (sell_price >= 0),
  cost_price INTEGER NOT NULL CHECK (cost_price >= 0),
  stock INTEGER NOT NULL CHECK (stock >= 0),
  is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (owner_id, id)
);

-- 2. Tabel Transaksi (Idempotent via client_uuid UNIQUE)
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
  synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT transactions_client_uuid_unique UNIQUE (client_uuid)
);

-- 3. Tabel Item Transaksi (Menyimpan snapshot unit_cost_price & unit_sell_price)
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

-- Indeks Performa
CREATE INDEX IF NOT EXISTS idx_products_owner_updated
  ON public.products (owner_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_transactions_owner_created
  ON public.transactions (owner_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_transaction_items_tx_uuid
  ON public.transaction_items (transaction_uuid);

CREATE INDEX IF NOT EXISTS idx_transaction_items_owner
  ON public.transaction_items (owner_id);

-- Aktifkan Row Level Security (RLS) ketat per owner_id
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transaction_items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "products_owner_all" ON public.products;
CREATE POLICY "products_owner_all"
  ON public.products
  FOR ALL
  USING (auth.uid() = owner_id)
  WITH CHECK (auth.uid() = owner_id);

DROP POLICY IF EXISTS "transactions_owner_all" ON public.transactions;
CREATE POLICY "transactions_owner_all"
  ON public.transactions
  FOR ALL
  USING (auth.uid() = owner_id)
  WITH CHECK (auth.uid() = owner_id);

DROP POLICY IF EXISTS "transaction_items_owner_all" ON public.transaction_items;
CREATE POLICY "transaction_items_owner_all"
  ON public.transaction_items
  FOR ALL
  USING (auth.uid() = owner_id)
  WITH CHECK (auth.uid() = owner_id);

-- Beri hak akses role authenticated (tetap dibatasi ketat oleh RLS owner_id di atas)
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE
  ON public.products, public.transactions, public.transaction_items
  TO authenticated;
