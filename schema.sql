-- =====================================================
-- MACSUS APP - Database Schema
-- Laptop Customer Service Management
-- =====================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- =====================================================
-- TABLE: service_orders
-- =====================================================
CREATE TABLE service_orders (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id      VARCHAR(20) UNIQUE NOT NULL,   -- e.g. M26019
  customer_name    VARCHAR(100) NOT NULL,
  whatsapp         VARCHAR(20),
  device_model     VARCHAR(150),

  -- Dates
  tanggal_masuk    DATE,
  tanggal_selesai  DATE,
  tanggal_keluar   DATE,

  -- Kelengkapan
  ram_spec         TEXT,                           -- e.g. "16GB DDR4 3200MHz"
  hdd_size         VARCHAR(30),                    -- e.g. "512GB"
  hdd_persen       INT,
  hdd_suhu         INT,
  ssd_size         VARCHAR(30),
  ssd_persen       INT,
  ssd_suhu         INT,
  baterai_tanam    BOOLEAN DEFAULT FALSE,
  baterai_persen   INT,
  baterai_charging BOOLEAN DEFAULT FALSE,
  charger_merk     VARCHAR(50),
  charger_volt     DECIMAL(5,1),
  charger_ampere   DECIMAL(5,2),

  -- Security
  password_bios    TEXT,
  password_windows TEXT,

  -- Notes & Request
  notes            TEXT,
  request_software TEXT,

  -- History
  history_penggunaan  TEXT,
  history_upgrading   TEXT,
  history_perbaikan   TEXT,

  -- Rekomendasi
  rekomendasi_ganti    TEXT,
  rekomendasi_upgrade  TEXT,
  rekomendasi_reparasi TEXT,

  -- Status
  status   VARCHAR(20) DEFAULT 'PENDING'
    CHECK (status IN ('PENDING','PROCESSED','CANCELED','FAILED','FINISHED')),

  -- Staff
  konsultan          VARCHAR(100),
  teknisi            VARCHAR(100),
  whatsapp_konsultan VARCHAR(20),
  whatsapp_teknisi   VARCHAR(20),

  -- Financial
  total_biaya BIGINT DEFAULT 0,

  -- Timestamps
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- =====================================================
-- TABLE: order_problems
-- =====================================================
CREATE TABLE order_problems (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id    UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
  description TEXT NOT NULL,
  sort_order  INT DEFAULT 0
);

-- =====================================================
-- TABLE: order_solutions
-- =====================================================
CREATE TABLE order_solutions (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id    UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
  name        VARCHAR(200) NOT NULL,
  detail      TEXT,
  harga       BIGINT DEFAULT 0,
  sort_order  INT DEFAULT 0
);

-- =====================================================
-- TABLE: order_inspections  (Cek Awal & Cek Akhir)
-- =====================================================
CREATE TABLE order_inspections (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id   UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
  type       VARCHAR(5) NOT NULL CHECK (type IN ('awal','akhir')),
  komponen   VARCHAR(50) NOT NULL,
  status     VARCHAR(20) DEFAULT 'no_check'
    CHECK (status IN ('no_check','ok','rusak','perhatian')),
  notes      TEXT
);

-- =====================================================
-- TABLE: order_photos
-- =====================================================
CREATE TABLE order_photos (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id     UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
  storage_path TEXT NOT NULL,
  url          TEXT NOT NULL,
  caption      TEXT,
  uploaded_at  TIMESTAMPTZ DEFAULT NOW()
);

-- =====================================================
-- TABLE: status_history
-- =====================================================
CREATE TABLE status_history (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id   UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
  status     VARCHAR(20) NOT NULL,
  notes      TEXT,
  changed_by VARCHAR(100),
  changed_at TIMESTAMPTZ DEFAULT NOW()
);

-- =====================================================
-- TRIGGER: auto-update updated_at
-- =====================================================
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_service_orders_updated_at
  BEFORE UPDATE ON service_orders
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- =====================================================
-- ROW LEVEL SECURITY
-- =====================================================
ALTER TABLE service_orders    ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_problems    ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_solutions   ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_inspections ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_photos      ENABLE ROW LEVEL SECURITY;
ALTER TABLE status_history    ENABLE ROW LEVEL SECURITY;

-- Allow all operations for anon role (admin protected at app level)
-- For production: implement Supabase Auth for proper admin gating

CREATE POLICY "allow_all_service_orders"    ON service_orders    FOR ALL TO anon USING (true) WITH CHECK (true);
CREATE POLICY "allow_all_order_problems"    ON order_problems    FOR ALL TO anon USING (true) WITH CHECK (true);
CREATE POLICY "allow_all_order_solutions"   ON order_solutions   FOR ALL TO anon USING (true) WITH CHECK (true);
CREATE POLICY "allow_all_order_inspections" ON order_inspections FOR ALL TO anon USING (true) WITH CHECK (true);
CREATE POLICY "allow_all_order_photos"      ON order_photos      FOR ALL TO anon USING (true) WITH CHECK (true);
CREATE POLICY "allow_all_status_history"    ON status_history    FOR ALL TO anon USING (true) WITH CHECK (true);

-- =====================================================
-- STORAGE BUCKET (run in Supabase Dashboard)
-- =====================================================
-- 1. Go to Storage > New Bucket
-- 2. Name: "service-photos"
-- 3. Check: Public bucket
-- 4. Run this policy:
/*
INSERT INTO storage.policies (name, bucket_id, operation, definition)
VALUES
  ('allow_public_read',   'service-photos', 'SELECT', 'true'),
  ('allow_anon_upload',   'service-photos', 'INSERT', 'true'),
  ('allow_anon_delete',   'service-photos', 'DELETE', 'true');
*/
-- OR via Dashboard: Storage > service-photos > Policies > Add policy > Full access for anon

-- =====================================================
-- INDEXES for performance
-- =====================================================
CREATE INDEX idx_service_orders_customer_id ON service_orders(customer_id);
CREATE INDEX idx_service_orders_status      ON service_orders(status);
CREATE INDEX idx_service_orders_created_at  ON service_orders(created_at DESC);
CREATE INDEX idx_order_problems_order_id    ON order_problems(order_id);
CREATE INDEX idx_order_solutions_order_id   ON order_solutions(order_id);
CREATE INDEX idx_order_inspections_order_id ON order_inspections(order_id);
CREATE INDEX idx_order_photos_order_id      ON order_photos(order_id);
CREATE INDEX idx_status_history_order_id    ON status_history(order_id);

-- =====================================================
-- MIGRATION: Jika database sudah ada, jalankan ini
-- (skip jika baru setup dari awal)
-- =====================================================
-- ALTER TABLE service_orders ADD COLUMN IF NOT EXISTS whatsapp_konsultan VARCHAR(20);
-- ALTER TABLE service_orders ADD COLUMN IF NOT EXISTS whatsapp_teknisi   VARCHAR(20);