# Snowflake Olist Data Pipeline

Kompleksowy, 4-warstwowy potok danych (`LADUNEK` -> `BRONZE` -> `SILVER` -> `GOLD`) zbudowany w **Snowflake**, z transformacjami w **dbt**, integracją kursów walut z zewnętrznych API (**NBP** oraz **PTAX / Banco Central do Brasil**) i warstwą wizualizacji w **Streamlit**.

## Architektura projektu

    CSV (Olist) + JSON (NBP / PTAX API)
            │
            ▼
      [ LADUNEK ]   Surowe pliki CSV ładowane przez Stage i COPY INTO (VARCHAR)
            │
            ▼
      [ BRONZE ]    Typowane tabele Olist + JSON w kolumnie VARIANT (LATERAL FLATTEN)
            │
            ▼
      [ SILVER ]    Modele dbt (staging, testy jakości) + złączenia AS-OF kursów walut
            │
            ▼
      [ GOLD ]      MART_ZAMOWIENIE (sierpień 2018) -> Dashboard w Streamlit

## Struktura repozytorium

* `sql/` — skrypty SQL ułożone w kolejności uruchamiania (`01_`–`09_`):
  * `01_setup_env_i_pat.sql` — konfiguracja warehouse'u (`PRAKTYKA_WH`), bazy i schematów.
  * `02_stage_i_formaty.sql` — formaty plików CSV/JSON oraz stage'e.
  * `03_ladunek_copy_into.sql` — ładowanie surowych plików Olist do warstwy `LADUNEK`.
  * `04_bronze_tabele_olist.sql` — typowanie i czyszczenie danych źródłowych w `BRONZE`.
  * `05_silver_kontrola_czyste_zamowienie.sql` — weryfikacja modelu `silver.czyste_zamowienie`.
  * `06_bronze_nbp_api.sql` — ingestja kursów NBP (`BRL -> PLN`) z użyciem `VARIANT` i `LATERAL FLATTEN`.
  * `07_bronze_ptax_api.sql` — ingestja kursów PTAX (`BRL -> USD`) i widok zamknięcia dnia (`Fechamento`).
  * `08_silver_gold_diagnostyka.sql` — złączenia `AS-OF`, budowa `silver.zamowienie` i `gold.mart_zamowienie`.
  * `09_kontrola_silver_gold_wydajnosc.sql` — testy kontrolne i analiza planu wykonania (`EXPLAIN`).
* `dbt_olist/` — projekt `dbt` (modele staging: klienci, pozycje, płatności; model końcowy `czyste_zamowienie`; testy `unique` i `not_null` w `schema.yml`).
* `streamlit/` — aplikacja `streamlit_app.py` prezentująca dane z warstwy `GOLD`.

## Kluczowe decyzje techniczne

* **Obsługa półstrukturalnych danych z API:** Dane JSON z API NBP i PTAX są składowane w kolumnie `VARIANT` wraz z metadanymi pliku (`METADATA$FILENAME`), a następnie spłaszczane w SQL przez `LATERAL FLATTEN`.
* **Kontrola ziarna i unikanie fan-outu:** Deduplikacja biuletynów PTAX (widok `ptax_usd_zamkniecie` filtrujący `Fechamento`) oraz użycie `QUALIFY ROW_NUMBER() = 1` przed złączeniami `AS-OF` gwarantuje stabilną liczbę wierszy (`99 441` w `silver.zamowienie` oraz `6 512` w `gold.mart_zamowienie`).
* **Synchronizacja kursów walut (`AS-OF` join):** Dopasowanie najnowszego kursu niepóźniejszego niż data zakupu w oknie do 5 dni wstecz (`DATEDIFF <= 5`).
* **Bezpieczeństwo i kontrola kosztów:** Plik `profiles.yml`, logi i artefakty `dbt` są wykluczone z repozytorium przez `.gitignore`. Magazyny Snowflake mają ustawiony `AUTO_SUSPEND = 60` oraz są ręcznie usypiane po zakończeniu pracy.

## Jak odtworzyć projekt

1. Uruchom skrypty `sql/01_`–`sql/04_` w Snowflake, a następnie załaduj pliki CSV (zbiór Olist z Kaggle) i JSON (NBP/PTAX) na utworzone stage'e.
2. Uruchom `sql/06_bronze_nbp_api.sql` oraz `sql/07_bronze_ptax_api.sql`.
3. Skonfiguruj lokalnie `~/.dbt/profiles.yml` (nie umieszczaj go w repozytorium), wejdź do `dbt_olist/` i wykonaj `dbt run && dbt test`.
4. Zweryfikuj wyniki skryptami `sql/05_`, `sql/08_` oraz `sql/09_`.
5. Utwórz aplikację Streamlit w Snowsight (`PRAKTYKA.GOLD`) i wklej kod z `streamlit/streamlit_app.py`.
