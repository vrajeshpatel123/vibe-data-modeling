-- =====================================================================
-- BRONZE LAYER — Raw vendor landing zone
-- Catalog: claims_dw.bronze
-- Pattern: append-only, 1:1 with vendor file structure, minimal typing,
--          full audit/lineage columns, Delta Lake, partitioned by load date.
-- Loaded once daily from vendor drop (e.g. autoloader from cloud storage).
-- =====================================================================

CREATE CATALOG IF NOT EXISTS claims_dw;
CREATE SCHEMA IF NOT EXISTS claims_dw.bronze;

-- ---------------------------------------------------------------------
-- Common pattern: every bronze table carries these ingestion columns
--   _ingest_file_name   STRING   -- source file for traceability
--   _ingest_batch_id    STRING   -- unique id per daily load run
--   _ingest_timestamp   TIMESTAMP
--   _rescued_data       STRING   -- Databricks Auto Loader rescue column
--     (captures any column that doesn't match expected schema — critical
--     for vendor feeds since they change layout without much notice)
-- ---------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_member (
  member_id            STRING,
  subscriber_id         STRING,
  first_name            STRING,
  last_name             STRING,
  dob                   STRING,   -- kept as STRING in bronze; cast in silver
  gender                STRING,
  address_line1         STRING,
  address_line2         STRING,
  city                  STRING,
  state                 STRING,
  zip                   STRING,
  relationship_code     STRING,
  eligibility_status    STRING,
  vendor_effective_date STRING,
  vendor_term_date      STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id)
TBLPROPERTIES (
  'delta.enableChangeDataFeed' = 'true',
  'delta.autoOptimize.optimizeWrite' = 'true'
);

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_provider (
  npi                   STRING,
  tax_id                STRING,
  provider_name         STRING,
  provider_type         STRING,
  specialty_code        STRING,
  network_status        STRING,
  address_line1         STRING,
  city                  STRING,
  state                 STRING,
  zip                   STRING,
  vendor_effective_date STRING,
  vendor_term_date      STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id)
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_enrollment (
  member_id             STRING,
  plan_id               STRING,
  product_type          STRING,
  coverage_type         STRING,
  group_id              STRING,
  enrollment_start_date STRING,
  enrollment_end_date   STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id)
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_claim_header (
  claim_id              STRING,
  member_id             STRING,
  billing_npi           STRING,
  claim_type            STRING,
  claim_status          STRING,
  bill_type             STRING,
  admission_date        STRING,
  discharge_date        STRING,
  total_billed_amount   STRING,
  total_allowed_amount  STRING,
  total_paid_amount     STRING,
  claim_received_date   STRING,
  claim_paid_date       STRING,
  adjustment_flag       STRING,
  original_claim_id     STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id)
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_claim_line (
  claim_id              STRING,
  line_number           STRING,
  rendering_npi         STRING,
  procedure_code        STRING,
  hcpcs_code            STRING,
  revenue_code          STRING,
  place_of_service_code STRING,
  primary_diagnosis     STRING,
  units                 STRING,
  billed_amount         STRING,
  allowed_amount        STRING,
  paid_amount           STRING,
  copay_amount          STRING,
  deductible_amount     STRING,
  coinsurance_amount    STRING,
  service_from_date     STRING,
  service_to_date       STRING,
  line_status           STRING,
  modifier_1            STRING,
  modifier_2            STRING,
  modifier_3            STRING,
  modifier_4            STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id)
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_claim_diagnosis (
  claim_id              STRING,
  diagnosis_code        STRING,
  diagnosis_sequence    STRING,
  diagnosis_type        STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id)
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_authorization (
  auth_id               STRING,
  member_id             STRING,
  requesting_npi        STRING,
  servicing_npi         STRING,
  auth_type             STRING,
  auth_status           STRING,
  procedure_code        STRING,
  hcpcs_code            STRING,
  units_requested       STRING,
  units_approved        STRING,
  auth_start_date       STRING,
  auth_end_date         STRING,
  request_date          STRING,
  decision_date         STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id)
TBLPROPERTIES ('delta.enableChangeDataFeed' = 'true');

-- Reference / code-set tables — still landed daily even though they change
-- rarely, because the vendor ships them as part of the same daily drop.
CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_diagnosis_code (
  icd_code              STRING,
  description           STRING,
  category              STRING,
  chapter               STRING,
  code_version          STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id);

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_procedure_code (
  cpt_code              STRING,
  description           STRING,
  category              STRING,
  code_version          STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id);

CREATE TABLE IF NOT EXISTS claims_dw.bronze.raw_hcpcs_code (
  hcpcs_code            STRING,
  description           STRING,
  coverage_indicator    STRING,
  code_version          STRING,
  _ingest_file_name     STRING,
  _ingest_batch_id      STRING,
  _ingest_timestamp     TIMESTAMP,
  _rescued_data         STRING
)
USING DELTA
PARTITIONED BY (_ingest_batch_id);

-- =====================================================================
-- NOTES
-- 1. Everything is STRING in bronze on purpose — never let a malformed
--    vendor date or a stray comma crash a daily ingestion job. Type
--    casting and validation happens in silver.
-- 2. Use Databricks Auto Loader (cloudFiles) to land these daily files:
--      spark.readStream.format("cloudFiles")
--        .option("cloudFiles.format", "csv")
--        .option("cloudFiles.schemaLocation", ".../schema/raw_claim_header")
--        .option("rescuedDataColumn", "_rescued_data")
--        .load(".../vendor_drop/claim_header/")
-- 3. Partition by _ingest_batch_id (not just date) so a reprocessed/
--    corrected same-day file doesn't collide with the original load.
-- 4. Change Data Feed is enabled so silver MERGE jobs can read only
--    what changed if you move to incremental processing later.
-- =====================================================================
