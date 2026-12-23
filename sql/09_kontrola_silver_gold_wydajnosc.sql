-- ============================================================================
-- Plik: 09_kontrola_silver_gold_wydajnosc.sql
-- Cel: Niezależna kontrola SILVER (Lab 6a), GOLD (Lab 6b) i wydajności (Lab 6c)
-- ============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE praktyka_wh;
USE DATABASE praktyka;

-- ============================================================================
-- CZĘŚĆ 1: KONTROLA SILVER (praktyka.silver.zamowienie)
-- ============================================================================

-- 1.1 Liczba wierszy i pokrycie kursami (oczekiwane: 99441 wierszy)
SELECT
  COUNT(*)        AS zamowienia,
  COUNT(gmv_pln)  AS z_kursem_pln,
  COUNT(gmv_usd)  AS z_kursem_usd
FROM praktyka.silver.zamowienie;

-- 1.2 Zamówienie kontrolne w 3 walutach (oczekiwane: 83.05, 0.9750, 80.97, 3.7491, 22.15)
SELECT
  order_id,
  gmv_brl,
  nbp_mid,
  gmv_pln,
  cotacao_venda,
  gmv_usd
FROM praktyka.silver.zamowienie
WHERE order_id = '287c56aa824d8d1ea40246ad12013f62';

-- ============================================================================
-- CZĘŚĆ 2: KONTROLA GOLD (praktyka.gold.mart_zamowienie)
-- ============================================================================

-- 2.1 Czy tabela istnieje i ma dokładnie 9 kolumn
SHOW TABLES IN SCHEMA praktyka.gold;
DESC TABLE praktyka.gold.mart_zamowienie;

-- 2.2 Metryki kontrolne (oczekiwane: 6512, 2018-08-01, 2018-08-31, 1022425.32, 5958, 6512, 6512)
SELECT
  COUNT(*)               AS n,
  MIN(data_zakupu)       AS od,
  MAX(data_zakupu)       AS do,
  ROUND(SUM(gmv_brl), 2) AS gmv_brl,
  SUM(na_czas)           AS na_czas,
  COUNT(gmv_pln)         AS ma_pln,
  COUNT(gmv_usd)         AS ma_usd
FROM praktyka.gold.mart_zamowienie;

-- 2.3 Rozkład po statusach (oczekiwane: delivered 6351, canceled 84, shipped 47, invoiced 23, unavailable 7)
SELECT
  status,
  COUNT(*)               AS n,
  ROUND(SUM(gmv_brl), 2) AS gmv_brl
FROM praktyka.gold.mart_zamowienie
GROUP BY 1
ORDER BY 2 DESC;

-- 2.4 Podgląd 15 wierszy
SELECT *
FROM praktyka.gold.mart_zamowienie
LIMIT 15;

-- ============================================================================
-- CZĘŚĆ 3: EKSPERYMENTY I WYDAJNOŚĆ (Lab 6c)
-- ============================================================================

-- 3.1 Eksperyment 1: Fan-out pozycje × platnosci (oczekiwane: 298.90 vs 597.80)
SELECT SUM(price) AS suma_prawdziwa
FROM praktyka.bronze.pozycje
WHERE order_id = '03ecec245220b63fd7f68c1737ba99ba';

SELECT SUM(i.price) AS suma_po_zlaczeniu
FROM praktyka.bronze.pozycje AS i
JOIN praktyka.bronze.platnosci AS p
  ON p.order_id = i.order_id
WHERE i.order_id = '03ecec245220b63fd7f68c1737ba99ba';

-- 3.2 Eksperyment 2: Pięć biuletynów PTAX (oczekiwane: 5 wierszy, 415.25 zamiast 83.05)
SELECT
  COUNT(*)         AS wiersze,
  SUM(z.gmv_brl)   AS suma_gmv_brl
FROM praktyka.silver.czyste_zamowienie AS z
JOIN praktyka.bronze.ptax_usd AS p
  ON CAST(p.data_hora AS DATE) = z.data_zakupu
WHERE z.order_id = '287c56aa824d8d1ea40246ad12013f62'
  AND p.nazwa_pliku LIKE '%ptax_usd_2018-08.json%';

-- 3.3 Eksperyment 3: Północ 00:00:00 vs DATE (oczekiwane: 5958 vs 5691)
SELECT
  SUM(IFF(
    order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL
    AND CAST(order_delivered_customer_date AS DATE)
        <= CAST(order_estimated_delivery_date AS DATE),
    1, 0)) AS po_dacie,
  SUM(IFF(
    order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL
    AND order_delivered_customer_date
        <= order_estimated_delivery_date,
    1, 0)) AS po_znaczniku
FROM praktyka.bronze.zamowienia
WHERE order_purchase_timestamp >= '2018-08-01'
  AND order_purchase_timestamp < '2018-09-01';

-- 3.4 Plan wykonania EXPLAIN na tabeli GOLD (oczekiwane: brak JOIN, tylko TableScan + Filter)
EXPLAIN USING TEXT
SELECT stan, ROUND(SUM(gmv_brl), 2) AS gmv
FROM praktyka.gold.mart_zamowienie
WHERE stan = 'SP'
GROUP BY stan;

-- 3.5 Na sam koniec: uśpienie magazynu, żeby nie palił kredytów
ALTER WAREHOUSE praktyka_wh SUSPEND;
