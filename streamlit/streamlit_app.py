import os
import streamlit as st

st.set_page_config(page_title="Olist — Sierpień 2018", layout="wide")
st.title("Olist — Sierpień 2018 (Gold)")

# Połączenie z Snowflake (z nowego szablonu)
conn = st.connection("snowflake", ttl=os.getenv("SNOWFLAKE_CONNECTION_TTL"))
session = conn.session()

# Pobranie danych z tabeli Gold
df = session.table("PRAKTYKA.GOLD.MART_ZAMOWIENIE").to_pandas()
df["DATA_ZAKUPU"] = df["DATA_ZAKUPU"].astype(str)

# Filtr po stanie
stany = sorted(df["STAN"].dropna().unique())
wybrane_stany = st.multiselect("Stan klienta", stany, default=[])
if wybrane_stany:
    df = df[df["STAN"].isin(wybrane_stany)]

# KPI
c1, c2, c3, c4, c5 = st.columns(5)
c1.metric("Zamówienia", f"{len(df):,}")
c2.metric("GMV BRL", f"{df['GMV_BRL'].sum():,.2f}")
c3.metric("GMV PLN", f"{df['GMV_PLN'].sum():,.2f}")
c4.metric("GMV USD", f"{df['GMV_USD'].sum():,.2f}")
c5.metric("Na czas", f"{int(df['NA_CZAS'].sum()):,}")

# Wykresy
col_l, col_r = st.columns(2)
with col_l:
    st.subheader("GMV (BRL) po stanie")
    by_state = (
        df.groupby("STAN", as_index=False)["GMV_BRL"]
        .sum()
        .sort_values("GMV_BRL", ascending=False)
    )
    st.bar_chart(by_state, x="STAN", y="GMV_BRL")

with col_r:
    st.subheader("GMV (BRL) po typie płatności")
    by_pay = (
        df.groupby("TYP_PLATNOSCI", as_index=False)["GMV_BRL"]
        .sum()
        .sort_values("GMV_BRL", ascending=False)
    )
    st.bar_chart(by_pay, x="TYP_PLATNOSCI", y="GMV_BRL")

st.subheader("Sprzedaż dzień po dniu (BRL)")
by_day = (
    df.groupby("DATA_ZAKUPU", as_index=False)["GMV_BRL"]
    .sum()
    .sort_values("DATA_ZAKUPU")
)
st.line_chart(by_day, x="DATA_ZAKUPU", y="GMV_BRL")

st.subheader("Statusy zamówień")
by_status = (
    df.groupby("STATUS", as_index=False)
    .agg(liczba=("ORDER_ID", "count"), gmv_brl=("GMV_BRL", "sum"))
    .sort_values("liczba", ascending=False)
)
st.dataframe(by_status, use_container_width=True)

