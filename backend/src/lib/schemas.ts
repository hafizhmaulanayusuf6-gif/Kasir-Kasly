import { z } from 'zod';

export const transactionItemSchema = z.object({
  id: z.string().min(1),
  transaction_uuid: z.string().uuid(),
  product_id: z.string().min(1),
  product_name_snapshot: z.string().min(1),
  qty: z.number().int().positive(),
  unit_sell_price: z.number().int().nonnegative(),
  unit_cost_price: z.number().int().nonnegative(),
});

export const transactionPayloadSchema = z.object({
  client_uuid: z.string().uuid(),
  receipt_code: z.string().min(1),
  customer_name: z.string().min(1).default('Pelanggan Umum'),
  payment_method: z.enum(['CASH', 'EWALLET']),
  subtotal: z.number().int().nonnegative(),
  discount: z.number().int().nonnegative().default(0),
  tax: z.number().int().nonnegative().default(0),
  total: z.number().int().nonnegative(),
  total_cogs: z.number().int().nonnegative(),
  gross_profit: z.number().int(),
  net_profit: z.number().int(),
  created_at: z.string().min(1),
  items: z.array(transactionItemSchema).min(1),
});

export const syncTransactionsRequestSchema = z.object({
  transactions: z.array(transactionPayloadSchema).min(1).max(25),
});

export const productPayloadSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  category: z.string().trim().min(1).max(40),
  sell_price: z.number().int().nonnegative(),
  cost_price: z.number().int().nonnegative(),
  stock: z.number().int().nonnegative(),
  is_deleted: z.union([z.boolean(), z.number().int().min(0).max(1)]).transform((v) =>
    typeof v === 'boolean' ? v : v === 1,
  ),
  updated_at: z.string().min(1),
});

export const syncProductsRequestSchema = z.object({
  products: z.array(productPayloadSchema).min(1).max(50),
});

export const storeProfilePayloadSchema = z.object({
  store_name: z.string().trim().min(1).max(80),
  business_type: z.string().trim().min(1).max(60),
  address: z.string().trim().max(200).default(''),
  tax_rate_percent: z.number().int().min(0).max(100),
  updated_at: z.string().min(1),
});

export const syncBatchRequestSchema = z
  .object({
    storeProfile: storeProfilePayloadSchema.optional(),
    products: z.array(productPayloadSchema).max(50).optional(),
    transactions: z.array(transactionPayloadSchema).max(25).optional(),
  })
  .refine(
    (data) =>
      Boolean(data.storeProfile) ||
      Boolean(data.products && data.products.length > 0) ||
      Boolean(data.transactions && data.transactions.length > 0),
    { message: 'Batch payload must include at least one entity to sync' },
  );

export type TransactionPayload = z.infer<typeof transactionPayloadSchema>;
