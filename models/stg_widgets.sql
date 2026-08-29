-- Instant. Exists so the run has a normal, fast model on either side of the
-- one that sleeps.
select
    widget_id,
    name,
    color
from {{ ref('widgets') }}
