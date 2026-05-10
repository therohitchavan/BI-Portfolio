-- ============================================================
-- Chimes Analytics Suite
-- File: 01_schema_and_seed.sql
-- Purpose: Data model for a nonprofit serving individuals with
--          intellectual and behavioral challenges
-- Author: Portfolio Demo
-- ============================================================

-- ─── SCHEMA ─────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS programs (
    program_id       SERIAL PRIMARY KEY,
    program_name     VARCHAR(100) NOT NULL,
    program_type     VARCHAR(50)  NOT NULL,  -- 'residential','vocational','behavioral','educational'
    region           VARCHAR(50)  NOT NULL,
    active           BOOLEAN      DEFAULT TRUE,
    start_date       DATE         NOT NULL
);

CREATE TABLE IF NOT EXISTS clients (
    client_id        SERIAL PRIMARY KEY,
    program_id       INT          REFERENCES programs(program_id),
    admission_date   DATE         NOT NULL,
    discharge_date   DATE,
    age_group        VARCHAR(20)  NOT NULL,  -- 'youth','adult','senior'
    primary_diagnosis VARCHAR(80),
    funding_source   VARCHAR(50)  NOT NULL,  -- 'medicaid','private','state_grant'
    status           VARCHAR(20)  DEFAULT 'active'  -- 'active','discharged','on_leave'
);

CREATE TABLE IF NOT EXISTS service_events (
    event_id         SERIAL PRIMARY KEY,
    client_id        INT          REFERENCES clients(client_id),
    staff_id         INT          NOT NULL,
    event_date       DATE         NOT NULL,
    service_type     VARCHAR(60)  NOT NULL,
    duration_minutes INT          NOT NULL,
    billable         BOOLEAN      DEFAULT TRUE,
    notes            TEXT
);

CREATE TABLE IF NOT EXISTS outcomes (
    outcome_id       SERIAL PRIMARY KEY,
    client_id        INT          REFERENCES clients(client_id),
    assessment_date  DATE         NOT NULL,
    domain           VARCHAR(50)  NOT NULL,  -- 'independence','communication','employment','social'
    score            NUMERIC(4,1) NOT NULL,  -- 0-100 scale
    assessor         VARCHAR(80)
);

CREATE TABLE IF NOT EXISTS incidents (
    incident_id      SERIAL PRIMARY KEY,
    client_id        INT          REFERENCES clients(client_id),
    incident_date    DATE         NOT NULL,
    incident_type    VARCHAR(60)  NOT NULL,
    severity         VARCHAR(20)  NOT NULL,  -- 'low','medium','high','critical'
    resolved         BOOLEAN      DEFAULT FALSE,
    resolution_days  INT
);

CREATE TABLE IF NOT EXISTS billing (
    billing_id       SERIAL PRIMARY KEY,
    client_id        INT          REFERENCES clients(client_id),
    service_month    DATE         NOT NULL,
    billed_amount    NUMERIC(10,2) NOT NULL,
    collected_amount NUMERIC(10,2),
    payer            VARCHAR(50)  NOT NULL,
    claim_status     VARCHAR(20)  DEFAULT 'pending'  -- 'paid','pending','denied','adjusted'
);

-- ─── SEED DATA ───────────────────────────────────────────────

INSERT INTO programs (program_name, program_type, region, start_date) VALUES
  ('Harborview Residential',    'residential',  'Baltimore City',  '2015-01-01'),
  ('Eastside Vocational Hub',   'vocational',   'Baltimore County','2017-03-15'),
  ('Behavioral Health Connect', 'behavioral',   'Anne Arundel',    '2018-06-01'),
  ('Pathways Education Center', 'educational',  'Howard County',   '2016-09-01'),
  ('Community Living West',     'residential',  'Carroll County',  '2020-01-10');

-- Clients (sample 20)
INSERT INTO clients (program_id, admission_date, discharge_date, age_group, primary_diagnosis, funding_source, status) VALUES
  (1,'2021-03-01',NULL,'adult','Intellectual Disability Mild','medicaid','active'),
  (1,'2020-07-15',NULL,'adult','Autism Spectrum Disorder','medicaid','active'),
  (2,'2022-01-10',NULL,'adult','Intellectual Disability Moderate','state_grant','active'),
  (2,'2019-11-20','2024-06-01','adult','Traumatic Brain Injury','private','discharged'),
  (3,'2023-02-14',NULL,'youth','Behavioral Health Dual Diagnosis','medicaid','active'),
  (3,'2021-08-30',NULL,'adult','Intellectual Disability Mild','medicaid','active'),
  (4,'2022-09-01',NULL,'youth','Autism Spectrum Disorder','state_grant','active'),
  (4,'2023-01-15',NULL,'youth','Intellectual Disability Moderate','medicaid','active'),
  (5,'2020-05-01',NULL,'senior','Intellectual Disability Mild','medicaid','active'),
  (5,'2021-12-01',NULL,'adult','Down Syndrome','medicaid','active'),
  (1,'2023-06-01',NULL,'adult','Autism Spectrum Disorder','state_grant','active'),
  (2,'2022-04-20',NULL,'adult','Intellectual Disability Moderate','medicaid','active'),
  (3,'2023-09-01',NULL,'youth','Behavioral Health Dual Diagnosis','medicaid','active'),
  (1,'2020-02-10','2023-12-31','adult','Intellectual Disability Mild','private','discharged'),
  (4,'2021-07-01',NULL,'youth','Autism Spectrum Disorder','medicaid','active'),
  (5,'2022-11-01',NULL,'adult','Down Syndrome','medicaid','active'),
  (2,'2023-03-15',NULL,'adult','Traumatic Brain Injury','state_grant','active'),
  (3,'2021-05-20',NULL,'adult','Behavioral Health Dual Diagnosis','medicaid','active'),
  (4,'2022-08-10',NULL,'youth','Intellectual Disability Mild','state_grant','active'),
  (1,'2023-10-01',NULL,'adult','Autism Spectrum Disorder','medicaid','active');

