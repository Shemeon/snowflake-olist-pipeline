-- ============================================================================
-- Plik: 05_silver_kontrola_czyste_zamowienie.sql
-- Cel: Kontrola rekoncyliacyjna modelu praktyka.silver.czyste_zamowienie (Lab 3)
-- ============================================================================

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE praktyka_wh;
USE DATABASE praktyka;
USE SCHEMA praktyka.silver;

-- 1. Liczba zamówień oraz anomalie (oczekiwane: 99441, 775, 1)
SELECT
  COUNT(*)                       AS wszystkie_zamowienia,
  COUNT_IF(liczba_pozycji = 0)   AS bez_pozycji,
  COUNT_IF(liczba_platnosci = 0) AS bez_platnosci
FROM praktyka.silver.czyste_zamowienie;

-- 2. Rekoncyliacja GMV (oczekiwane: obie kwoty = 16008872.12)
SELECT
  (SELECT SUM(gmv_brl)       FROM praktyka.silver.czyste_zamowienie) AS gmv_z_modelu,
  (SELECT SUM(payment_value) FROM praktyka.bronze.platnosci)          AS gmv_z_brazu;

-- 3. Podgląd konkretnego zamówienia (oczekiwane: 298.90, 76.83, 375.73, 2, 2, credit_card)
SELECT
  order_id,
  suma_cen,
  suma_frachtu,
  gmv_brl,
  liczba_pozycji,
  liczba_platnosci,
  typ_platnosci
FROM praktyka.silver.czyste_zamowienie
WHERE order_id = '03ecec245220b63fd7f68c1737ba99ba';

-- 4. Dodatkowe sprawdzenie: różnica (suma_cen + suma_frachtu) vs gmv_brl > 0.05
SELECT
  COUNT(*) AS zamowienia_z_roznica_powyzej_5_gr
FROM praktyka.silver.czyste_zamowienie
WHERE ABS((suma_cen + suma_frachtu) - gmv_brl) > 0.05;
