-- =====================================================================
-- production_cost_schema.sql
-- โมดูล "ต้นทุน-รายได้-กำไร" (System 1 — Production)
-- สร้างขึ้นตามไฟล์ Excel ต้นทุน-รายได้-กำไรรายเดือนที่ผู้ใช้ส่งมา 2026-12-12
-- ครอบคลุม 3 โรงงาน: CDE, Propel, Mobile Plant (plant_key: 'cde' | 'propel' | 'mobile')
--
-- วิธีใช้: รันไฟล์นี้ทั้งหมดใน Supabase SQL Editor ครั้งเดียว ก่อนใช้งานเมนู
-- "ต้นทุน-กำไร" (dash-cost / manage-cost) ใน index.html
-- =====================================================================

-- หัวตาราง: 1 แถว = 1 โรงงาน 1 เดือน
CREATE TABLE IF NOT EXISTS production_cost_month (
  id uuid primary key default gen_random_uuid(),
  plant_key text not null,              -- 'cde' | 'propel' | 'mobile'
  cost_year int not null,               -- ปี ค.ศ. เช่น 2026
  cost_month int not null,              -- เดือน 1-12
  status text not null default 'draft', -- draft | confirmed (เผื่อใช้ในอนาคต ยังไม่ได้ใช้บังคับใน UI รอบแรก)
  created_by uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(plant_key, cost_year, cost_month)
);

-- รายการต้นทุนย่อยในแต่ละกลุ่ม (เช่น กลุ่ม "งานตักขน" มีรายการ "ต้นทุนวัตถุดิบ", "งานตักป้อนและจำหน่าย", ...)
CREATE TABLE IF NOT EXISTS production_cost_items (
  id uuid primary key default gen_random_uuid(),
  cost_month_id uuid not null references production_cost_month(id) on delete cascade,
  group_name text not null,     -- เช่น 'งานตักขน', 'งานล้างหิน', 'งานโม่หิน'
  item_name text not null,      -- เช่น 'ต้นทุนวัตถุดิบ', 'ค่าไฟฟ้า'
  amount_baht numeric not null default 0,
  sort_order int not null default 0
);

-- รายการสินค้า (ราคาตลาด + ยอดขายจริง + ปริมาณผลิต) ต่อเดือนต่อโรงงาน
CREATE TABLE IF NOT EXISTS production_cost_products (
  id uuid primary key default gen_random_uuid(),
  cost_month_id uuid not null references production_cost_month(id) on delete cascade,
  stone_type text not null,                      -- ชื่อผลิตภัณฑ์ เช่น 'หิน 3/4"ล้างหินคลุก'
  price_per_ton numeric,                          -- ราคาตลาด (บาท/ตัน)
  qty_sold_ton numeric not null default 0,        -- ยอดขายจริง (ตัน) — ดึงอัตโนมัติจาก sales ได้ แก้ไขเองได้เสมอ
  qty_produced_ton numeric not null default 0,    -- ปริมาณผลิต (ตัน) — ดึงอัตโนมัติจาก production_* ได้ แก้ไขเองได้เสมอ
  source_stone_type text,                         -- stone_type ในตาราง sales ที่ใช้ดึงยอดขายอัตโนมัติ (ถ้ามี)
  source_product_key text,                        -- คีย์คอลัมน์ผลผลิตในตาราง production_* ที่ใช้ดึงปริมาณผลิตอัตโนมัติ (ถ้ามี)
  sort_order int not null default 0
);

CREATE INDEX IF NOT EXISTS idx_cost_items_month    ON production_cost_items(cost_month_id);
CREATE INDEX IF NOT EXISTS idx_cost_products_month ON production_cost_products(cost_month_id);

-- Row Level Security — ตามรูปแบบเดียวกับตารางอื่นในระบบนี้ (ดู CLAUDE.md: policy anon_all ครบทุกตาราง)
ALTER TABLE production_cost_month    ENABLE ROW LEVEL SECURITY;
ALTER TABLE production_cost_items    ENABLE ROW LEVEL SECURITY;
ALTER TABLE production_cost_products ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS anon_all ON production_cost_month;
DROP POLICY IF EXISTS anon_all ON production_cost_items;
DROP POLICY IF EXISTS anon_all ON production_cost_products;

CREATE POLICY anon_all ON production_cost_month    FOR ALL TO anon USING (true) WITH CHECK (true);
CREATE POLICY anon_all ON production_cost_items    FOR ALL TO anon USING (true) WITH CHECK (true);
CREATE POLICY anon_all ON production_cost_products FOR ALL TO anon USING (true) WITH CHECK (true);
