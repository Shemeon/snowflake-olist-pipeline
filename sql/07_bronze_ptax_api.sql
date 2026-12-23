USE ROLE ACCOUNTADMIN;
USE WAREHOUSE praktyka_wh;
USE DATABASE praktyka;
USE SCHEMA praktyka.bronze;

CREATE OR REPLACE FILE FORMAT praktyka.bronze.json_dokument
  TYPE = JSON
  STRIP_OUTER_ARRAY = FALSE;

CREATE STAGE IF NOT EXISTS praktyka.bronze.stage_api
  FILE_FORMAT = praktyka.bronze.json_dokument;

CREATE OR REPLACE TABLE praktyka.bronze.ptax_surowe (
  v VARIANT,
  nazwa_pliku VARCHAR,
  ingest_ts TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE praktyka.bronze.ptax_usd (
  data_hora TIMESTAMP_NTZ NOT NULL,
  cotacao_compra NUMBER(12,4) NOT NULL,
  cotacao_venda NUMBER(12,4) NOT NULL,
  paridade_compra NUMBER(12,4),
  paridade_venda NUMBER(12,4),
  tipo_boletim VARCHAR NOT NULL,
  nazwa_pliku VARCHAR NOT NULL
);

COPY INTO praktyka.bronze.ptax_surowe (v, nazwa_pliku)
FROM (
  SELECT $1, METADATA$FILENAME
  FROM @praktyka.bronze.stage_api
)
PATTERN = '.*ptax_usd_2018-08-01_07\\.json(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.bronze.json_dokument')
ON_ERROR = ABORT_STATEMENT;

COPY INTO praktyka.bronze.ptax_surowe (v, nazwa_pliku)
FROM (
  SELECT $1, METADATA$FILENAME
  FROM @praktyka.bronze.stage_api
)
PATTERN = '.*ptax_usd_2018-08\\.json(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.bronze.json_dokument')
ON_ERROR = ABORT_STATEMENT;

COPY INTO praktyka.bronze.ptax_surowe (v, nazwa_pliku)
FROM (
  SELECT $1, METADATA$FILENAME
  FROM @praktyka.bronze.stage_api
)
PATTERN = '.*ptax_usd_2026-12-14_21\\.json(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.bronze.json_dokument')
ON_ERROR = ABORT_STATEMENT;

INSERT INTO praktyka.bronze.ptax_usd
SELECT
  TO_TIMESTAMP_NTZ(f.value:dataHoraCotacao::STRING),
  f.value:cotacaoCompra::NUMBER(12,4),
  f.value:cotacaoVenda::NUMBER(12,4),
  f.value:paridadeCompra::NUMBER(12,4),
  f.value:paridadeVenda::NUMBER(12,4),
  f.value:tipoBoletim::STRING,
  s.nazwa_pliku
FROM praktyka.bronze.ptax_surowe AS s,
LATERAL FLATTEN(input => s.v:value) AS f;

CREATE OR REPLACE VIEW praktyka.bronze.ptax_usd_zamkniecie AS
SELECT
  data_hora,
  CAST(data_hora AS DATE) AS data_cotacao,
  cotacao_compra,
  cotacao_venda,
  tipo_boletim,
  nazwa_pliku
FROM praktyka.bronze.ptax_usd
WHERE tipo_boletim = 'Fechamento';

-- Kontrola
SELECT nazwa_pliku, tipo_boletim, COUNT(*) AS n
FROM praktyka.bronze.ptax_usd
GROUP BY 1, 2
ORDER BY 1, 2;

SELECT COUNT(*) AS surowce_ptax FROM praktyka.bronze.ptax_surowe;

SELECT COUNT(*) AS zamkniecia_2018_08 FROM praktyka.bronze.ptax_usd_zamkniecie
WHERE nazwa_pliku LIKE '%ptax_usd_2018-08.json%';

SELECT COUNT(*) AS zamkniecia_tydzien FROM praktyka.bronze.ptax_usd_zamkniecie
WHERE nazwa_pliku LIKE '%2018-08-01_07%';

SELECT cotacao_venda
FROM praktyka.bronze.ptax_usd_zamkniecie
WHERE data_cotacao = DATE '2018-08-01'
  AND nazwa_pliku LIKE '%ptax_usd_2018-08.json%';
