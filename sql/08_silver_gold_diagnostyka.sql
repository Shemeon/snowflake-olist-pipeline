USE ROLE ACCOUNTADMIN;
USE WAREHOUSE praktyka_wh;
USE DATABASE praktyka;

CREATE SCHEMA IF NOT EXISTS praktyka.gold;

-- Lab 6a: SILVER.ZAMOWIENIE (99 441 wierszy, 18 kolumn)
CREATE OR REPLACE TABLE praktyka.silver.zamowienie AS
WITH nbp AS (
  SELECT effective_date, mid
  FROM praktyka.bronze.nbp_brl
  WHERE nazwa_pliku LIKE '%nbp_brl_2018-08.json%'
),
ptax AS (
  SELECT data_cotacao, cotacao_venda
  FROM praktyka.bronze.ptax_usd_zamkniecie
  WHERE nazwa_pliku LIKE '%ptax_usd_2018-08.json%'
),
nbp_asof AS (
  SELECT
    z.order_id,
    n.effective_date AS nbp_data,
    n.mid            AS nbp_mid
  FROM praktyka.silver.czyste_zamowienie AS z
  JOIN nbp AS n
    ON n.effective_date <= z.data_zakupu
   AND DATEDIFF('day', n.effective_date, z.data_zakupu) <= 5
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY z.order_id
    ORDER BY n.effective_date DESC
  ) = 1
),
ptax_asof AS (
  SELECT
    z.order_id,
    p.data_cotacao  AS ptax_data,
    p.cotacao_venda AS cotacao_venda
  FROM praktyka.silver.czyste_zamowienie AS z
  JOIN ptax AS p
    ON p.data_cotacao <= z.data_zakupu
   AND DATEDIFF('day', p.data_cotacao, z.data_zakupu) <= 5
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY z.order_id
    ORDER BY p.data_cotacao DESC
  ) = 1
)
SELECT
  z.order_id,
  z.customer_id,
  z.stan,
  z.status,
  z.data_zakupu,
  z.na_czas,
  z.gmv_brl,
  z.typ_platnosci,
  z.suma_cen,
  z.suma_frachtu,
  z.liczba_pozycji,
  z.liczba_platnosci,
  na.nbp_data,
  na.nbp_mid,
  ROUND(z.gmv_brl * na.nbp_mid, 2)       AS gmv_pln,
  pa.ptax_data,
  pa.cotacao_venda,
  ROUND(z.gmv_brl / pa.cotacao_venda, 2) AS gmv_usd
FROM praktyka.silver.czyste_zamowienie AS z
LEFT JOIN nbp_asof  AS na ON na.order_id = z.order_id
LEFT JOIN ptax_asof AS pa ON pa.order_id = z.order_id;

-- Kontrola Lab 6a
SELECT order_id, gmv_brl, nbp_mid, gmv_pln, cotacao_venda, gmv_usd
FROM praktyka.silver.zamowienie
WHERE order_id = '287c56aa824d8d1ea40246ad12013f62';

SELECT COUNT(*) AS zamowienia, COUNT(gmv_pln) AS z_kursem_pln, COUNT(gmv_usd) AS z_kursem_usd
FROM praktyka.silver.zamowienie;

-- Lab 6b: GOLD.MART_ZAMOWIENIE (6 512 wierszy, 9 kolumn)
CREATE OR REPLACE TABLE praktyka.gold.mart_zamowienie AS
SELECT
  order_id,
  stan,
  status,
  data_zakupu,
  gmv_brl,
  gmv_pln,
  gmv_usd,
  typ_platnosci,
  na_czas
FROM praktyka.silver.zamowienie
WHERE data_zakupu >= DATE '2018-08-01'
  AND data_zakupu <  DATE '2018-09-01';

-- Kontrola Lab 6b
SELECT COUNT(*) AS n, MIN(data_zakupu) AS od, MAX(data_zakupu) AS do,
       ROUND(SUM(gmv_brl), 2) AS gmv, SUM(na_czas) AS na_czas,
       COUNT(gmv_pln) AS ma_pln, COUNT(gmv_usd) AS ma_usd
FROM praktyka.gold.mart_zamowienie;

-- 5 pytań biznesowych
SELECT ROUND(SUM(gmv_brl), 2) AS gmv_sp FROM praktyka.gold.mart_zamowienie WHERE stan = 'SP';
SELECT COUNT(*) AS anulowane, ROUND(SUM(gmv_brl), 2) AS gmv_anulowane FROM praktyka.gold.mart_zamowienie WHERE status = 'canceled';
SELECT typ_platnosci, ROUND(SUM(gmv_brl), 2) AS gmv FROM praktyka.gold.mart_zamowienie GROUP BY 1 ORDER BY 2 DESC;
SELECT SUM(na_czas) AS na_czas FROM praktyka.gold.mart_zamowienie;
SELECT gmv_brl, gmv_pln, gmv_usd FROM praktyka.gold.mart_zamowienie WHERE order_id = '287c56aa824d8d1ea40246ad12013f62';

-- Lab 6c: EXPLAIN + uśpienie magazynu na sam koniec
EXPLAIN USING TEXT
SELECT stan, ROUND(SUM(gmv_brl), 2) AS gmv
FROM praktyka.gold.mart_zamowienie
WHERE stan = 'SP'
GROUP BY stan;

ALTER WAREHOUSE praktyka_wh SUSPEND;
