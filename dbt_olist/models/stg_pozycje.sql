select
    order_id,
    order_item_id,
    price,
    freight_value
from {{ source('bronze', 'pozycje') }}