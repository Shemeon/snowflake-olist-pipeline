USE ROLE ACCOUNTADMIN;
USE WAREHOUSE praktyka_wh;
USE DATABASE praktyka;
USE SCHEMA praktyka.ladunek;

CREATE OR REPLACE TABLE praktyka.ladunek.klienci (
  customer_id            VARCHAR,
  customer_unique_id     VARCHAR,
  customer_zip_code_prefix VARCHAR,
  customer_city          VARCHAR,
  customer_state         VARCHAR
);

COPY INTO praktyka.ladunek.klienci
FROM @praktyka.ladunek.stage_olist
PATTERN = '.*olist_customers_dataset\\.csv(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.ladunek.csv_tekst')
ON_ERROR = ABORT_STATEMENT;

CREATE OR REPLACE TABLE praktyka.ladunek.zamowienia (
  order_id                      VARCHAR,
  customer_id                   VARCHAR,
  order_status                  VARCHAR,
  order_purchase_timestamp      VARCHAR,
  order_approved_at             VARCHAR,
  order_delivered_carrier_date  VARCHAR,
  order_delivered_customer_date VARCHAR,
  order_estimated_delivery_date VARCHAR
);

COPY INTO praktyka.ladunek.zamowienia
FROM @praktyka.ladunek.stage_olist
PATTERN = '.*olist_orders_dataset\\.csv(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.ladunek.csv_tekst')
ON_ERROR = ABORT_STATEMENT;

CREATE OR REPLACE TABLE praktyka.ladunek.pozycje (
  order_id            VARCHAR,
  order_item_id       VARCHAR,
  product_id          VARCHAR,
  seller_id           VARCHAR,
  shipping_limit_date VARCHAR,
  price               VARCHAR,
  freight_value       VARCHAR
);

COPY INTO praktyka.ladunek.pozycje
FROM @praktyka.ladunek.stage_olist
PATTERN = '.*olist_order_items_dataset\\.csv(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.ladunek.csv_tekst')
ON_ERROR = ABORT_STATEMENT;

CREATE OR REPLACE TABLE praktyka.ladunek.platnosci (
  order_id             VARCHAR,
  payment_sequential   VARCHAR,
  payment_type         VARCHAR,
  payment_installments VARCHAR,
  payment_value        VARCHAR
);

COPY INTO praktyka.ladunek.platnosci
FROM @praktyka.ladunek.stage_olist
PATTERN = '.*olist_order_payments_dataset\\.csv(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.ladunek.csv_tekst')
ON_ERROR = ABORT_STATEMENT;

CREATE OR REPLACE TABLE praktyka.ladunek.produkty (
  product_id                 VARCHAR,
  product_category_name      VARCHAR,
  product_name_lenght        VARCHAR,
  product_description_lenght VARCHAR,
  product_photos_qty         VARCHAR,
  product_weight_g           VARCHAR,
  product_length_cm          VARCHAR,
  product_height_cm          VARCHAR,
  product_width_cm           VARCHAR
);

COPY INTO praktyka.ladunek.produkty
FROM @praktyka.ladunek.stage_olist
PATTERN = '.*olist_products_dataset\\.csv(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.ladunek.csv_tekst')
ON_ERROR = ABORT_STATEMENT;

CREATE OR REPLACE TABLE praktyka.ladunek.sprzedawcy (
  seller_id              VARCHAR,
  seller_zip_code_prefix VARCHAR,
  seller_city            VARCHAR,
  seller_state           VARCHAR
);

COPY INTO praktyka.ladunek.sprzedawcy
FROM @praktyka.ladunek.stage_olist
PATTERN = '.*olist_sellers_dataset\\.csv(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.ladunek.csv_tekst')
ON_ERROR = ABORT_STATEMENT;

CREATE OR REPLACE TABLE praktyka.ladunek.kategorie_tlumaczenie (
  product_category_name         VARCHAR,
  product_category_name_english VARCHAR
);

COPY INTO praktyka.ladunek.kategorie_tlumaczenie
FROM @praktyka.ladunek.stage_olist
PATTERN = '.*product_category_name_translation\\.csv(\\.gz)?$'
FILE_FORMAT = (FORMAT_NAME = 'praktyka.ladunek.csv_tekst')
ON_ERROR = ABORT_STATEMENT;

SELECT 'klienci'               AS tabela, COUNT(*) AS wiersze FROM praktyka.ladunek.klienci
UNION ALL SELECT 'zamowienia',            COUNT(*) FROM praktyka.ladunek.zamowienia
UNION ALL SELECT 'pozycje',               COUNT(*) FROM praktyka.ladunek.pozycje
UNION ALL SELECT 'platnosci',             COUNT(*) FROM praktyka.ladunek.platnosci
UNION ALL SELECT 'produkty',              COUNT(*) FROM praktyka.ladunek.produkty
UNION ALL SELECT 'sprzedawcy',            COUNT(*) FROM praktyka.ladunek.sprzedawcy
UNION ALL SELECT 'kategorie_tlumaczenie', COUNT(*) FROM praktyka.ladunek.kategorie_tlumaczenie
ORDER BY 1;
