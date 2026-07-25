-- =====================================================================
-- GOLD LAYER — Dimensional model for reporting / BI
-- Catalog: claims_dw.gold
-- Pattern: surrogate keys, SCD Type 2 on member/provider/enrollment,
--          SCD Type 1 (overwrite) on reference dimensions, star schema
--          facts at claim-header and claim-line grain.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS claims_dw.gold;

-- ---------------------------------------------------------------------
-- DIM_MEMBER (SCD Type 2)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claims_dw.gold.dim_member (
  member_sk             BIGINT GENERATED ALWAYS AS IDENTITY,
  member_id             STRING NOT NULL,
  subscriber_id         STRING,
  first_name            STRING,
  last_name             STRING,
  dob                   DATE,
  gender                STRING,
  address_line1         STRING,
  address_line2         STRING,
  city                  STRING,
  state                 STRING,
  zip                   STRING,
  relationship_code     STRING,
  eligibility_status    STRING,
  attr_hash             STRING,
  effective_date        DATE NOT NULL,
  expiration_date       DATE NOT NULL,
  is_current_flag       BOOLEAN NOT NULL,
  row_created_date      TIMESTAMP,
  row_updated_date      TIMESTAMP,
  source_batch_id       STRING,
  CONSTRAINT pk_dim_member PRIMARY KEY (member_sk)
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

-- ---------------------------------------------------------------------
-- DIM_PROVIDER (SCD Type 2)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claims_dw.gold.dim_provider (
  provider_sk           BIGINT GENERATED ALWAYS AS IDENTITY,
  npi                   STRING NOT NULL,
  tax_id                STRING,
  provider_name         STRING,
  provider_type         STRING,
  specialty_code        STRING,
  network_status        STRING,
  address_line1         STRING,
  city                  STRING,
  state                 STRING,
  zip                   STRING,
  attr_hash             STRING,
  effective_date        DATE NOT NULL,
  expiration_date       DATE NOT NULL,
  is_current_flag       BOOLEAN NOT NULL,
  row_created_date      TIMESTAMP,
  row_updated_date      TIMESTAMP,
  source_batch_id       STRING,
  CONSTRAINT pk_dim_provider PRIMARY KEY (provider_sk)
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

-- ---------------------------------------------------------------------
-- DIM_ENROLLMENT (SCD Type 2)
-- Note: business enrollment dates vs SCD2 technical dates are kept
-- distinct on purpose.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claims_dw.gold.dim_enrollment (
  enrollment_sk         BIGINT GENERATED ALWAYS AS IDENTITY,
  member_id             STRING NOT NULL,
  plan_id               STRING,
  product_type          STRING,
  coverage_type         STRING,
  group_id              STRING,
  enrollment_start_date DATE,   -- business date
  enrollment_end_date   DATE,   -- business date
  attr_hash             STRING,
  effective_date        DATE NOT NULL,   -- SCD2 technical date
  expiration_date       DATE NOT NULL,   -- SCD2 technical date
  is_current_flag       BOOLEAN NOT NULL,
  row_created_date      TIMESTAMP,
  row_updated_date      TIMESTAMP,
  source_batch_id       STRING,
  CONSTRAINT pk_dim_enrollment PRIMARY KEY (enrollment_sk)
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

-- ---------------------------------------------------------------------
-- Reference dimensions — SCD Type 1 (overwrite in place)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claims_dw.gold.dim_diagnosis (
  diagnosis_sk          BIGINT GENERATED ALWAYS AS IDENTITY,
  icd_code              STRING NOT NULL,
  description           STRING,
  category              STRING,
  chapter               STRING,
  code_version          STRING,
  CONSTRAINT pk_dim_diagnosis PRIMARY KEY (diagnosis_sk)
)
USING DELTA;

CREATE TABLE IF NOT EXISTS claims_dw.gold.dim_procedure (
  procedure_sk          BIGINT GENERATED ALWAYS AS IDENTITY,
  cpt_code              STRING NOT NULL,
  description           STRING,
  category              STRING,
  code_version          STRING,
  CONSTRAINT pk_dim_procedure PRIMARY KEY (procedure_sk)
)
USING DELTA;

CREATE TABLE IF NOT EXISTS claims_dw.gold.dim_hcpcs (
  hcpcs_sk              BIGINT GENERATED ALWAYS AS IDENTITY,
  hcpcs_code            STRING NOT NULL,
  description           STRING,
  coverage_indicator    STRING,
  code_version          STRING,
  CONSTRAINT pk_dim_hcpcs PRIMARY KEY (hcpcs_sk)
)
USING DELTA;

CREATE TABLE IF NOT EXISTS claims_dw.gold.dim_place_of_service (
  pos_sk                BIGINT GENERATED ALWAYS AS IDENTITY,
  pos_code              STRING NOT NULL,
  description           STRING,
  CONSTRAINT pk_dim_pos PRIMARY KEY (pos_sk)
)
USING DELTA;

CREATE TABLE IF NOT EXISTS claims_dw.gold.dim_date (
  date_sk               INT NOT NULL,
  calendar_date         DATE NOT NULL,
  year                  INT,
  quarter               INT,
  month                 INT,
  month_name            STRING,
  day_of_month          INT,
  day_of_week           STRING,
  is_weekend            BOOLEAN,
  CONSTRAINT pk_dim_date PRIMARY KEY (date_sk)
)
USING DELTA;

-- ---------------------------------------------------------------------
-- FACT_CLAIM_HEADER
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claims_dw.gold.fact_claim_header (
  claim_sk              BIGINT GENERATED ALWAYS AS IDENTITY,
  claim_id              STRING NOT NULL,
  member_sk             BIGINT,   -- resolved as-of service date, not "current"
  billing_provider_sk   BIGINT,
  claim_type            STRING,
  claim_status           STRING,
  bill_type             STRING,
  admission_date        DATE,
  discharge_date        DATE,
  total_billed_amount   DECIMAL(12,2),
  total_allowed_amount  DECIMAL(12,2),
  total_paid_amount     DECIMAL(12,2),
  claim_received_date   DATE,
  claim_paid_date       DATE,
  adjustment_flag       BOOLEAN,
  original_claim_id     STRING,
  source_batch_id       STRING,
  load_date             DATE,
  CONSTRAINT pk_fact_claim_header PRIMARY KEY (claim_sk),
  CONSTRAINT fk_fch_member   FOREIGN KEY (member_sk)   REFERENCES claims_dw.gold.dim_member (member_sk),
  CONSTRAINT fk_fch_provider FOREIGN KEY (billing_provider_sk) REFERENCES claims_dw.gold.dim_provider (provider_sk)
)
USING DELTA
PARTITIONED BY (claim_received_date);

-- ---------------------------------------------------------------------
-- FACT_CLAIM_LINE
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claims_dw.gold.fact_claim_line (
  claim_line_sk         BIGINT GENERATED ALWAYS AS IDENTITY,
  claim_sk              BIGINT NOT NULL,
  line_number           INT,
  rendering_provider_sk BIGINT,
  procedure_sk          BIGINT,
  hcpcs_sk              BIGINT,
  pos_sk                BIGINT,
  primary_diagnosis_sk  BIGINT,
  units                 DECIMAL(10,2),
  billed_amount         DECIMAL(12,2),
  allowed_amount        DECIMAL(12,2),
  paid_amount           DECIMAL(12,2),
  copay_amount          DECIMAL(12,2),
  deductible_amount     DECIMAL(12,2),
  coinsurance_amount    DECIMAL(12,2),
  service_from_date     DATE,
  service_to_date       DATE,
  line_status           STRING,
  modifier_1            STRING,
  modifier_2            STRING,
  modifier_3            STRING,
  modifier_4            STRING,
  source_batch_id       STRING,
  load_date             DATE,
  CONSTRAINT pk_fact_claim_line PRIMARY KEY (claim_line_sk),
  CONSTRAINT fk_fcl_claim    FOREIGN KEY (claim_sk)     REFERENCES claims_dw.gold.fact_claim_header (claim_sk),
  CONSTRAINT fk_fcl_provider FOREIGN KEY (rendering_provider_sk) REFERENCES claims_dw.gold.dim_provider (provider_sk),
  CONSTRAINT fk_fcl_proc     FOREIGN KEY (procedure_sk) REFERENCES claims_dw.gold.dim_procedure (procedure_sk),
  CONSTRAINT fk_fcl_hcpcs    FOREIGN KEY (hcpcs_sk)     REFERENCES claims_dw.gold.dim_hcpcs (hcpcs_sk),
  CONSTRAINT fk_fcl_dx       FOREIGN KEY (primary_diagnosis_sk) REFERENCES claims_dw.gold.dim_diagnosis (diagnosis_sk)
)
USING DELTA
PARTITIONED BY (service_from_date);

-- ---------------------------------------------------------------------
-- BRIDGE_CLAIM_DIAGNOSIS
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claims_dw.gold.bridge_claim_diagnosis (
  claim_sk              BIGINT NOT NULL,
  diagnosis_sk          BIGINT NOT NULL,
  diagnosis_sequence    INT,
  diagnosis_type        STRING,
  CONSTRAINT pk_bridge_claim_dx PRIMARY KEY (claim_sk, diagnosis_sk, diagnosis_sequence),
  CONSTRAINT fk_bcd_claim FOREIGN KEY (claim_sk)     REFERENCES claims_dw.gold.fact_claim_header (claim_sk),
  CONSTRAINT fk_bcd_dx    FOREIGN KEY (diagnosis_sk) REFERENCES claims_dw.gold.dim_diagnosis (diagnosis_sk)
)
USING DELTA;

-- ---------------------------------------------------------------------
-- FACT_AUTHORIZATION
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS claims_dw.gold.fact_authorization (
  auth_sk               BIGINT GENERATED ALWAYS AS IDENTITY,
  auth_id               STRING NOT NULL,
  member_sk             BIGINT,
  requesting_provider_sk BIGINT,
  servicing_provider_sk BIGINT,
  auth_type             STRING,
  auth_status           STRING,
  procedure_sk          BIGINT,
  hcpcs_sk              BIGINT,
  units_requested       DECIMAL(10,2),
  units_approved        DECIMAL(10,2),
  auth_start_date       DATE,
  auth_end_date         DATE,
  request_date          DATE,
  decision_date         DATE,
  source_batch_id       STRING,
  load_date             DATE,
  CONSTRAINT pk_fact_authorization PRIMARY KEY (auth_sk),
  CONSTRAINT fk_fa_member   FOREIGN KEY (member_sk)   REFERENCES claims_dw.gold.dim_member (member_sk),
  CONSTRAINT fk_fa_req_prov FOREIGN KEY (requesting_provider_sk) REFERENCES claims_dw.gold.dim_provider (provider_sk),
  CONSTRAINT fk_fa_svc_prov FOREIGN KEY (servicing_provider_sk) REFERENCES claims_dw.gold.dim_provider (provider_sk)
)
USING DELTA
PARTITIONED BY (request_date);


-- =====================================================================
-- SCD TYPE 2 MERGE — DIM_MEMBER (run daily after silver.member loads)
-- Pattern: expire changed rows, insert new versions, insert new members.
-- The "staging" CTE resolves attr_hash comparisons in one pass.
-- =====================================================================

CREATE OR REPLACE TEMPORARY VIEW stg_member_changes AS
SELECT s.*
FROM claims_dw.silver.member s
LEFT JOIN claims_dw.gold.dim_member d
  ON s.member_id = d.member_id AND d.is_current_flag = true
WHERE d.member_id IS NULL              -- brand new member
   OR s.attr_hash <> d.attr_hash;       -- changed attributes

-- Step 1: expire current rows for members that changed
MERGE INTO claims_dw.gold.dim_member AS tgt
USING stg_member_changes AS src
ON tgt.member_id = src.member_id AND tgt.is_current_flag = true
WHEN MATCHED THEN UPDATE SET
  tgt.expiration_date  = date_sub(current_date(), 1),
  tgt.is_current_flag  = false,
  tgt.row_updated_date = current_timestamp();

-- Step 2: insert new current rows (both brand-new members and changed ones)
INSERT INTO claims_dw.gold.dim_member (
  member_id, subscriber_id, first_name, last_name, dob, gender,
  address_line1, address_line2, city, state, zip,
  relationship_code, eligibility_status, attr_hash,
  effective_date, expiration_date, is_current_flag,
  row_created_date, row_updated_date, source_batch_id
)
SELECT
  member_id, subscriber_id, first_name, last_name, dob, gender,
  address_line1, address_line2, city, state, zip,
  relationship_code, eligibility_status, attr_hash,
  current_date()        AS effective_date,
  DATE'9999-12-31'       AS expiration_date,
  true                   AS is_current_flag,
  current_timestamp()    AS row_created_date,
  current_timestamp()    AS row_updated_date,
  source_batch_id
FROM stg_member_changes;

-- DIM_PROVIDER and DIM_ENROLLMENT follow the identical two-step pattern
-- against claims_dw.silver.provider and claims_dw.silver.enrollment
-- respectively — swap table/column names only.


-- =====================================================================
-- FACT LOAD — resolving point-in-time surrogate keys
-- This is the pattern that avoids the "current flag" trap: join to the
-- dimension using service date BETWEEN effective_date AND expiration_date,
-- not "is_current_flag = true".
-- =====================================================================

-- INSERT INTO claims_dw.gold.fact_claim_header
-- SELECT
--   NULL AS claim_sk,   -- identity column auto-generates
--   ch.claim_id,
--   dm.member_sk,
--   dp.provider_sk AS billing_provider_sk,
--   ch.claim_type, ch.claim_status, ch.bill_type,
--   ch.admission_date, ch.discharge_date,
--   ch.total_billed_amount, ch.total_allowed_amount, ch.total_paid_amount,
--   ch.claim_received_date, ch.claim_paid_date,
--   ch.adjustment_flag, ch.original_claim_id,
--   ch.source_batch_id, ch.load_date
-- FROM claims_dw.silver.claim_header ch
-- LEFT JOIN claims_dw.gold.dim_member dm
--   ON ch.member_id = dm.member_id
--  AND coalesce(ch.claim_received_date, ch.admission_date) BETWEEN dm.effective_date AND dm.expiration_date
-- LEFT JOIN claims_dw.gold.dim_provider dp
--   ON ch.billing_npi = dp.npi
--  AND coalesce(ch.claim_received_date, ch.admission_date) BETWEEN dp.effective_date AND dp.expiration_date;

-- =====================================================================
-- NOTES
-- 1. Databricks GENERATED ALWAYS AS IDENTITY gives you auto-incrementing
--    surrogate keys natively in Delta — no separate sequence object needed.
-- 2. Run the DIM_MEMBER / DIM_PROVIDER / DIM_ENROLLMENT MERGE blocks
--    BEFORE the fact loads each day, so fact loads always resolve
--    against the freshest dimension state.
-- 3. For late-arriving/retroactive vendor corrections (e.g. a retro
--    eligibility term dated 3 weeks back), decide: does this get a
--    backdated effective_date row (correcting history) or a same-day
--    row (recording when you learned it)? Document the policy per
--    dimension — don't leave it as an implicit accident of the MERGE.
-- 4. Schedule as a Databricks Workflow: bronze ingest (Auto Loader,
--    continuous or daily trigger) -> silver transform job -> gold
--    SCD2 merge job -> gold fact load job. Use job dependencies, not
--    a single monolithic notebook, so a failure in one layer doesn't
--    silently corrupt the next.
-- =====================================================================
