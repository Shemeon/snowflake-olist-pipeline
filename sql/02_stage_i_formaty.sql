USE ROLE ACCOUNTADMIN;
USE WAREHOUSE praktyka_wh;
USE DATABASE praktyka;

-- Formaty plików (zgodnie z Lab 1)
CREATE OR REPLACE FILE FORMAT praktyka.ladunek.csv_tekst
  TYPE = CSV
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  NULL_IF = ('')
  EMPTY_FIELD_AS_NULL = TRUE
  TRIM_SPACE = FALSE;

CREATE OR REPLACE FILE FORMAT praktyka.bronze.json_dokument
  TYPE = JSON
  STRIP_OUTER_ARRAY = FALSE;

-- Nazwane Stage'e pod GUI Snowsight (+ Files)
CREATE OR REPLACE STAGE praktyka.ladunek.stage_olist
  FILE_FORMAT = praktyka.ladunek.csv_tekst;

CREATE OR REPLACE STAGE praktyka.bronze.stage_api
  FILE_FORMAT = praktyka.bronze.json_dokument;

-- Weryfikacja
SHOW FILE FORMATS IN SCHEMA praktyka.ladunek;
SHOW FILE FORMATS IN SCHEMA praktyka.bronze;
LIST @praktyka.ladunek.stage_olist;
LIST @praktyka.bronze.stage_api;

