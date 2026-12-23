USE ROLE ACCOUNTADMIN;
USE WAREHOUSE praktyka_wh;
USE DATABASE praktyka;
USE SCHEMA praktyka.bronze;

-- 1. klienci
CREATE OR REPLACE TABLE praktyka.bronze.klienci (
  customer_id              VARCHAR(32) NOT NULL,
  customer_unique_id       VARCHAR(32) NOT NULL,
  customer_zip_code_prefix VARCHAR(5)  NOT NULL,
  customer_city            VARCHAR     NOT NULL,
  customer_state           VARCHAR(2)  NOT NULL,
  CONSTRAINT pk_klienci PRIMARY KEY (customer_id)
);

INSERT INTO praktyka.bronze.klienci
SELECT
  customer_id,
  customer_unique_id,
  LPAD(customer_zip_code_prefix, 5, '0'),
  customer_city,
  customer_state
FROM praktyka.ladunek.klienci;

-- 2. zamowienia
CREATE OR REPLACE TABLE praktyka.bronze.zamowienia (
  order_id                      VARCHAR(32)  NOT NULL,
  customer_id                   VARCHAR(32)  NOT NULL,
  order_status                  VARCHAR(20)  NOT NULL,
  order_purchase_timestamp      TIMESTAMP_NTZ NOT NULL,
  order_approved_at             TIMESTAMP_NTZ,
  order_delivered_carrier_date  TIMESTAMP_NTZ,
  order_delivered_customer_date TIMESTAMP_NTZ,
  order_estimated_delivery_date TIMESTAMP_NTZ,
  CONSTRAINT pk_zamowienia PRIMARY KEY (order_id)
);

INSERT INTO praktyka.bronze.zamowienia
SELECT
  order_id,
  customer_id,
  order_status,
  TO_TIMESTAMP_NTZ(order_purchase_timestamp),
  TO_TIMESTAMP_NTZ(order_approved_at),
  TO_TIMESTAMP_NTZ(order_delivered_carrier_date),
  TO_TIMESTAMP_NTZ(order_delivered_customer_date),
  TO_TIMESTAMP_NTZ(order_estimated_delivery_date)
FROM praktyka.ladunek.zamowienia;

-- 3. pozycje
CREATE OR REPLACE TABLE praktyka.bronze.pozycje (
  order_id            VARCHAR(32)   NOT NULL,
  order_item_id       NUMBER(6,0)   NOT NULL,
  product_id          VARCHAR(32)   NOT NULL,
  seller_id           VARCHAR(32)   NOT NULL,
  shipping_limit_date TIMESTAMP_NTZ,
  price               NUMBER(12,2)  NOT NULL,
  freight_value       NUMBER(12,2)  NOT NULL,
  CONSTRAINT pk_pozycje PRIMARY KEY (order_id, order_item_id)
);

INSERT INTO praktyka.bronze.pozycje
SELECT
  order_id,
  TO_NUMBER(order_item_id),
  product_id,
  seller_id,
  TO_TIMESTAMP_NTZ(shipping_limit_date),
  TO_NUMBER(price, 12, 2),
  TO_NUMBER(freight_value, 12, 2)
FROM praktyka.ladunek.pozycje;

-- 4. platnosci
CREATE OR REPLACE TABLE praktyka.bronze.platnosci (
  order_id             VARCHAR(32)  NOT NULL,
  payment_sequential   NUMBER(6,0)  NOT NULL,
  payment_type         VARCHAR(20)  NOT NULL,
  payment_installments NUMBER(6,0)  NOT NULL,
  payment_value        NUMBER(12,2) NOT NULL,
  CONSTRAINT pk_platnosci PRIMARY KEY (order_id, payment_sequential)
);

INSERT INTO praktyka.bronze.platnosci
SELECT
  order_id,
  TO_NUMBER(payment_sequential),
  payment_type,
  TO_NUMBER(payment_installments),
  TO_NUMBER(payment_value, 12, 2)
FROM praktyka.ladunek.platnosci;

-- 5. produkty (uwaga: w ladunek.* jest *_lenght, w bronze.* poprawiamy na *_length)
CREATE OR REPLACE TABLE praktyka.bronze.produkty (
  product_id                 VARCHAR(32) NOT NULL,
  product_category_name      VARCHAR,
  product_name_length        NUMBER(6,0),
  product_description_length NUMBER(8,0),
  product_photos_qty         NUMBER(6,0),
  product_weight_g           NUMBER(10,0),
  product_length_cm          NUMBER(8,0),
  product_height_cm          NUMBER(8,0),
  product_width_cm           NUMBER(8,0),
  CONSTRAINT pk_produkty PRIMARY KEY (product_id)
);

INSERT INTO praktyka.bronze.produkty
SELECT
  product_id,
  product_category_name,
  TO_NUMBER(product_name_lenght),
  TO_NUMBER(product_description_lenght),
  TO_NUMBER(product_photos_qty),
  TO_NUMBER(product_weight_g),
  TO_NUMBER(product_length_cm),
  TO_NUMBER(product_height_cm),
  TO_NUMBER(product_width_cm)
FROM praktyka.ladunek.produkty;

-- 6. sprzedawcy
CREATE OR REPLACE TABLE praktyka.bronze.sprzedawcy (
  seller_id              VARCHAR(32) NOT NULL,
  seller_zip_code_prefix VARCHAR(5)  NOT NULL,
  seller_city            VARCHAR     NOT NULL,
  seller_state           VARCHAR(2)  NOT NULL,
  CONSTRAINT pk_sprzedawcy PRIMARY KEY (seller_id)
);

INSERT INTO praktyka.bronze.sprzedawcy
SELECT
  seller_id,
  LPAD(seller_zip_code_prefix, 5, '0'),
  seller_city,
  seller_state
FROM praktyka.ladunek.sprzedawcy;

-- 7. kategorie_tlumaczenie
CREATE OR REPLACE TABLE praktyka.bronze.kategorie_tlumaczenie (
  product_category_name         VARCHAR NOT NULL,
  product_category_name_english VARCHAR NOT NULL,
  CONSTRAINT pk_kategorie_tlumaczenie PRIMARY KEY (product_category_name)
);

INSERT INTO praktyka.bronze.kategorie_tlumaczenie
SELECT
  TRIM(product_category_name),
  TRIM(product_category_name_english)
FROM praktyka.ladunek.kategorie_tlumaczenie;




SELECT
  (SELECT COUNT(*) FROM praktyka.bronze.klienci)               AS klienci,
  (SELECT COUNT(*) FROM praktyka.bronze.zamowienia)            AS zamowienia,
  (SELECT COUNT(*) FROM praktyka.bronze.pozycje)               AS pozycje,
  (SELECT COUNT(*) FROM praktyka.bronze.platnosci)             AS platnosci,
  (SELECT COUNT(*) FROM praktyka.bronze.produkty)              AS produkty,
  (SELECT COUNT(*) FROM praktyka.bronze.sprzedawcy)            AS sprzedawcy,
  (SELECT COUNT(*) FROM praktyka.bronze.kategorie_tlumaczenie) AS kategorie_tlumaczenie;



-- 1. Kody pocztowe klientów (oczekiwane: kod_09790 = 19, krotsze_niz_5 = 0)
SELECT
  COUNT_IF(customer_zip_code_prefix = '09790') AS kod_09790,
  COUNT_IF(LENGTH(customer_zip_code_prefix) < 5) AS krotsze_niz_5
FROM praktyka.bronze.klienci;

-- 2. Zamówienia bez pozycji (oczekiwane: 775)
SELECT COUNT(*) AS zamowienia_bez_pozycji
FROM praktyka.bronze.zamowienia AS z
LEFT JOIN praktyka.bronze.pozycje AS p ON p.order_id = z.order_id
WHERE p.order_id IS NULL;

-- 3. Zamówienia bez płatności (oczekiwane: 1 rekord bfbd0f9bdef84302105ad712db648a6c)
SELECT order_id, order_status, order_purchase_timestamp
FROM praktyka.bronze.zamowienia AS z
WHERE NOT EXISTS (
  SELECT 1 FROM praktyka.bronze.platnosci AS p WHERE p.order_id = z.order_id
);

-- 4. Kategorie spoza słownika (oczekiwane: pc_gamer, portateis_cozinha_e_preparadores_de_alimentos)
SELECT product_category_name
FROM praktyka.bronze.produkty
WHERE product_category_name IS NOT NULL
  AND product_category_name NOT IN (
    SELECT product_category_name FROM praktyka.bronze.kategorie_tlumaczenie
  )
GROUP BY 1
ORDER BY 1;

-- 5. Produkty bez kategorii (oczekiwane: 610)
SELECT COUNT(*) AS produkty_bez_kategorii
FROM praktyka.bronze.produkty
WHERE product_category_name IS NULL;
