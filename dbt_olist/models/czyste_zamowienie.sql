with pozycje as (
    select
        order_id,
        sum(price)          as suma_cen,
        sum(freight_value)  as suma_frachtu,
        count(*)            as liczba_pozycji
    from {{ ref('stg_pozycje') }}
    group by order_id
),

platnosci as (
    select
        order_id,
        sum(payment_value) as gmv_brl,
        count(*)           as liczba_platnosci
    from {{ ref('stg_platnosci') }}
    group by order_id
),

glowna as (
    select
        order_id,
        payment_type as typ_platnosci
    from {{ ref('stg_platnosci') }}
    qualify row_number() over (
        partition by order_id
        order by payment_value desc, payment_sequential asc
    ) = 1
)

select
    z.order_id,
    z.customer_id,
    k.customer_state as stan,
    z.order_status as status,
    z.order_purchase_timestamp,
    cast(z.order_purchase_timestamp as date) as data_zakupu,
    z.order_delivered_customer_date,
    z.order_estimated_delivery_date,
    iff(
        z.order_delivered_customer_date is not null
        and z.order_estimated_delivery_date is not null
        and cast(z.order_delivered_customer_date as date)
            <= cast(z.order_estimated_delivery_date as date),
        1, 0
    ) as na_czas,
    coalesce(p.suma_cen, 0)          as suma_cen,
    coalesce(p.suma_frachtu, 0)      as suma_frachtu,
    coalesce(p.liczba_pozycji, 0)    as liczba_pozycji,
    coalesce(a.gmv_brl, 0)           as gmv_brl,
    coalesce(a.liczba_platnosci, 0)  as liczba_platnosci,
    g.typ_platnosci
from {{ source('bronze', 'zamowienia') }} as z
left join {{ ref('stg_klienci') }} as k
    on k.customer_id = z.customer_id
left join pozycje as p
    on p.order_id = z.order_id
left join platnosci as a
    on a.order_id = z.order_id
left join glowna as g
    on g.order_id = z.order_id