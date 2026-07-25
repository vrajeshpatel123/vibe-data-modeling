-- =====================================================================
-- SILVER LAYER — Cleansed, typed, conformed, deduplicated
-- Catalog: claims_dw.silver
-- Pattern: proper types, constraints, one row per natural key per day,
--          this is where SCD2 "current state" staging happens before
--          gold. Silver claim/auth tables are the deduplicated,
--          validated transaction-grain tables (not yet dimensionalized).
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS claims_dw.silver;

CREATE TABLE IF NOT EXISTS claims_dw.silver.member (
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
  vendor_effective_date DATE,
  vendor_term_date      DATE,
  attr_hash             STRING,   -- hash of tracked attrs, for SCD2 change detection
  source_batch_id       STRING,
  load_date             DATE,
  CONSTRAINT pk_silver_member PRIMARY KEY (member_id, load_date)
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.silver.provider (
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
  vendor_effective_date DATE,
  vendor_term_date      DATE,
  attr_hash             STRING,
  source_batch_id       STRING,
  load_date             DATE,
  CONSTRAINT pk_silver_provider PRIMARY KEY (npi, load_date)
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.silver.enrollment (
  member_id             STRING NOT NULL,
  plan_id               STRING,
  product_type          STRING,
  coverage_type         STRING,
  group_id              STRING,
  enrollment_start_date DATE,
  enrollment_end_date   DATE,
  attr_hash             STRING,
  source_batch_id       STRING,
  load_date             DATE
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.silver.claim_header (
  claim_id              STRING NOT NULL,
  member_id             STRING,
  billing_npi           STRING,
  claim_type            STRING,
  claim_status          STRING,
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
  CONSTRAINT pk_silver_claim_header PRIMARY KEY (claim_id)
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.silver.claim_line (
  claim_id              STRING NOT NULL,
  line_number           INT NOT NULL,
  rendering_npi         STRING,
  procedure_code        STRING,
  hcpcs_code            STRING,
  revenue_code          STRING,
  place_of_service_code STRING,
  primary_diagnosis     STRING,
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
  CONSTRAINT pk_silver_claim_line PRIMARY KEY (claim_id, line_number)
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.silver.claim_diagnosis (
  claim_id              STRING NOT NULL,
  diagnosis_code        STRING NOT NULL,
  diagnosis_sequence    INT,
  diagnosis_type        STRING,
  source_batch_id       STRING,
  load_date             DATE,
  CONSTRAINT pk_silver_claim_diagnosis PRIMARY KEY (claim_id, diagnosis_code, diagnosis_sequence)
)
USING DELTA;

CREATE TABLE IF NOT EXISTS claims_dw.silver.authorization (
  auth_id               STRING NOT NULL,
  member_id             STRING,
  requesting_npi        STRING,
  servicing_npi         STRING,
  auth_type             STRING,
  auth_status           STRING,
  procedure_code        STRING,
  hcpcs_code            STRING,
  units_requested       DECIMAL(10,2),
  units_approved        DECIMAL(10,2),
  auth_start_date       DATE,
  auth_end_date         DATE,
  request_date          DATE,
  decision_date         DATE,
  source_batch_id       STRING,
  load_date             DATE,
  CONSTRAINT pk_silver_authorization PRIMARY KEY (auth_id)
)
USING DELTA
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.silver.diagnosis_code (
  icd_code              STRING NOT NULL,
  description           STRING,
  category              STRING,
  chapter               STRING,
  code_version          STRING,
  valid_from            DATE,
  valid_to              DATE,
  CONSTRAINT pk_silver_diagnosis_code PRIMARY KEY (icd_code, code_version)
)
USING DELTA;

CREATE TABLE IF NOT EXISTS claims_dw.silver.procedure_code (
  cpt_code              STRING NOT NULL,
  description           STRING,
  category              STRING,
  code_version          STRING,
  valid_from            DATE,
  valid_to              DATE,
  CONSTRAINT pk_silver_procedure_code PRIMARY KEY (cpt_code, code_version)
)
USING DELTA;

CREATE TABLE IF NOT EXISTS claims_dw.silver.hcpcs_code (
  hcpcs_code            STRING NOT NULL,
  description           STRING,
  coverage_indicator    STRING,
  code_version          STRING,
  valid_from            DATE,
  valid_to              DATE,
  CONSTRAINT pk_silver_hcpcs_code PRIMARY KEY (hcpcs_code, code_version)
)
USING DELTA;

-- =====================================================================
-- EXAMPLE: bronze -> silver transform for member
-- Casts types, computes attr_hash (used later by gold SCD2 merge),
-- dedupes same-day vendor dupes, keeps last record per batch.
-- =====================================================================
-- INSERT OVERWRITE claims_dw.silver.member
-- SELECT
--   member_id, subscriber_id, first_name, last_name,
--   to_date(dob, 'yyyy-MM-dd')                    AS dob,
--   gender, address_line1, address_line2, city, state, zip,
--   relationship_code, eligibility_status,
--   to_date(vendor_effective_date, 'yyyy-MM-dd')  AS vendor_effective_date,
--   to_date(vendor_term_date, 'yyyy-MM-dd')       AS vendor_term_date,
--   sha2(concat_ws('|', first_name, last_name, address_line1, city, state,
--                  zip, eligibility_status), 256)  AS attr_hash,
--   _ingest_batch_id                               AS source_batch_id,
--   current_date()                                 AS load_date
-- FROM claims_dw.bronze.raw_member
-- QUALIFY row_number() OVER (
--   PARTITION BY member_id ORDER BY _ingest_timestamp DESC
-- ) = 1;

-- =====================================================================
-- NOTES
-- 1. attr_hash: hash of only the SCD2-tracked columns (not every column —
--    exclude things like load timestamps). This lets the gold MERGE
--    detect "did anything meaningful change" in one comparison instead
--    of a long OR chain across columns.
-- 2. Silver claim_header/claim_line are natural-key deduped transaction
--    tables — NOT yet dimensionalized with surrogate keys. Gold is
--    where facts get their dimension surrogate keys resolved.
-- 3. Reference code tables (diagnosis/procedure/hcpcs) use valid_from/
--    valid_to at the code-set version level, not row-level SCD2 —
--    these are annual CMS/AMA releases, not per-member history.
-- =====================================================================
