USE ROLE ACCOUNTADMIN;
USE WAREHOUSE praktyka_wh;
USE DATABASE praktyka;
USE SCHEMA praktyka.bronze;

CREATE OR REPLACE FILE FORMAT praktyka.bronze.json_dokument
  TYPE = JSON
  STRIP_OUTER_ARRAY = FALSE;

CREATE STAGE IF NOT EXISTS praktyka.bronze.stage_api
  FILE_FORMAT = praktyka.bronze.json_dokument;

CREATE OR REPLACE TABLE praktyka.bronze.nbp_surowe (
  v VARIANT,
  nazwa_pliku VARCHAR,
  ingest_ts TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE praktyka.bronze.nbp_brl (
  effective_date DATE NOT NULL,
  numer_tabeli VARCHAR NOT NULL,
  mid NUMBER(12,4) NOT NULL,
  nazwa_pliku VARCHAR NOT NULL
);

COPY INTO praktyka.bronze.nbp_surowe (v, nazwa_pliku)
FROM (
  SELECT $1, METADATA$FILENAME
  FROM @praktyka.bronze.stage_api
)
PATTERN = '.*nbp_brl_last5\\.json(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.bronze.json_dokument')
ON_ERROR = ABORT_STATEMENT;

COPY INTO praktyka.bronze.nbp_surowe (v, nazwa_pliku)
FROM (
  SELECT $1, METADATA$FILENAME
  FROM @praktyka.bronze.stage_api
)
PATTERN = '.*nbp_brl_2018-08\\.json(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.bronze.json_dokument')
ON_ERROR = ABORT_STATEMENT;

INSERT INTO praktyka.bronze.nbp_brl
SELECT
  TO_DATE(f.value:effectiveDate::STRING),
  f.value:no::STRING,
  f.value:mid::NUMBER(12,4),
  s.nazwa_pliku
FROM praktyka.bronze.nbp_surowe AS s,
LATERAL FLATTEN(input => s.v:rates) AS f;


----zapytania kontrolne
SELECT nazwa_pliku, COUNT(*) AS n, MIN(effective_date) AS od, MAX(effective_date) AS do
FROM praktyka.bronze.nbp_brl
GROUP BY nazwa_pliku
ORDER BY 1;

SELECT mid, numer_tabeli
FROM praktyka.bronze.nbp_brl
WHERE effective_date = DATE '2018-08-01';

SELECT COUNT(*) AS surowce_nbp FROM praktyka.bronze.nbp_surowe;

