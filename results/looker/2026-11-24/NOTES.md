# Looker check, 2026-11-24

- Looker version: `26.24.0`
- Edition: Looker 26.24.0, BigQuery Standard SQL connection
- Adapter commit: `ff2a991a56c2229ac7f38b008f43a28516122359`

## Stage 1

| Step | Result |
| --- | --- |
| 1.1 r04 | pass, `FROM from_a AS orders` |
| 1.2 control (`s4-r04-swapped`) | `FROM from_b AS orders`, 0 validator messages |
| 1.3 commit | equal (`b9f2c1a51eca623d22e2bfd52d4f5c17af3e35a5`) |
| 1.4 UI | verified via Looker API 4.0 generated SQL and explore metadata |

## Provisional cases and variants

### r06 (`r06_refinement_included_before_its_base`)
- SQL: `FROM refined AS orders` (`dump/r06_refinement_included_before_its_base/sql__m__orders__orders.sql`; identical on `exchange-1`)
- Validator: `[error] Could not find a view named "orders" to extend, possible missing include in view file. (lookml_check/r.view.lkml:1)`
- Conclusion: expectation holds. Refinement applies even when included before its base view.

### r07 (`r07_field_refinement_keeps_unset_parameters`)
- SQL: `FROM raw.orders AS orders`, `SELECT orders.id AS orders_id` (`dump/r07_field_refinement_keeps_unset_parameters/sql__m__orders__orders.sql`)
- Explore metadata (`explore__m__orders.json`): `orders.id` has `label_short: "Order ID"`, `type: "number"`, `sql: "${TABLE}.id"`
- Validator: none
- Conclusion: expectation holds. Field refinement keeps unset parameters (`type`, `sql`).

### r10 (`r10_final_refinement_blocks_later_ones`)
- SQL: none; Looker rejected `explore: orders` (`HTTP 404`) in both file-order layouts (`dump/r10_final_refinement_blocks_later_ones/`)
- Validator:
  - `[error] Refinement not applied to view 'orders' because it was marked final (lookml_check/r_later.view.lkml:2)`
  - `[error] Finalized view 'orders' did not allow further refinement (lookml_check/r_final.view.lkml:2)`
- Conclusion: expectation holds (`invalid_in_looker: true`). Looker rejects the explore with explicit errors.

### s4-r10b (variant: `r_later` before `r_final`)
- SQL: `FROM a.final AS orders` (`dump/s4-r10b/sql__m__orders__orders.sql`)
- Validator: none
- Conclusion: `final: yes` only blocks refinements applied after it, not refinements applied before it.

### r11 (`r11_derived_table_refined_parameter_by_parameter`)
- Base fixture (`dump/r11_derived_table_refined_parameter_by_parameter/`): validator reported `[fatal] Invalid datagroup_trigger daily declared for derived table orders (lookml_check/orders.view.lkml:2)` because the minimal model does not declare `datagroup: daily`, confirming that the refinement's `datagroup_trigger: daily` merged onto `orders`'s `derived_table`.
- Follow-up probe (`dump/s4-r11-dg/`, adding `datagroup: daily { max_cache_age: "24 hours" }` to `m.model.lkml`): Looker generated PDT SQL `SELECT id FROM raw.orders` and reported `[warning] No trigger mechanism for datagroup daily in model m declared as datagroup_trigger. Regeneration of table orders will not be automatically triggered (lookml_check/orders.view.lkml:2)`.
- Conclusion: expectation holds. Refining `derived_table` with `datagroup_trigger` merges parameter by parameter and keeps the base `sql`.

### r12 (`r12_refinement_without_a_base_view`)
- SQL: none; Looker rejected `explore: orders` (`HTTP 404`) (`dump/r12_refinement_without_a_base_view/`)
- Validator:
  - `[error] Undefined view 'ghost' referenced in refinement (lookml_check/r.view.lkml:1)`
  - `[error] Could not find a view named "ghost" to extend, possible missing include in view file. (lookml_check/r.view.lkml:1)`
- Conclusion: expectation holds (`ghost` / `+ghost` are not created), and the case is marked `invalid_in_looker: true` because Looker rejects the explore when a model includes an undefined refinement.

### s4-r12b (variant: `+ghost` plus `explore: ghost {}`)
- SQL: none; Looker rejected `explore: ghost` (`dump/s4-r12b/`)
- Validator: `[error] Unknown view "ghost".`, `[warning] Unknown view "ghost" referenced by explore "ghost"`, `[error] Undefined view 'ghost' referenced in refinement`, `[error] Explore name must match a view name, or the explore must provide a 'from:' or 'view_name:' property`, `[error] Could not find a view named "ghost" to extend, possible missing include in view file.`
- Conclusion: confirms a lone refinement cannot create a view.

### i01 (`i01_wildcard_include_applies_in_path_order`)
- SQL: `FROM from_b AS orders` (`dump/i01_wildcard_include_applies_in_path_order/sql__m__orders__orders.sql`)
- Validator: none
- Conclusion: expectation holds.

### s4-i01b (variant: `b_r.view.lkml` renamed to `B_r.view.lkml`)
- SQL: `FROM from_a AS orders` (`dump/s4-i01b/sql__m__orders__orders.sql`)
- Validator: none
- Conclusion: Looker applies wildcard matches in byte-lexical (case-sensitive ASCII) order (`B_r` sorts before `a_r`, so `a_r` applies last). Sharpened `i01`'s rule text accordingly.

### i02 (`i02_nested_include_expands_in_place`)
- SQL: `m1` reads `FROM a AS orders`, `m2` reads `FROM c AS orders` (`dump/i02_nested_include_expands_in_place/`; identical on `exchange-1` and `exchange-2`)
- Validator: none
- Conclusion: expectation holds. Nested includes expand in place before the including file's own declarations.

### i03 (`i03_file_included_twice_keeps_first_position`)
- SQL: `FROM a AS orders` (`dump/i03_file_included_twice_keeps_first_position/sql__m__orders__orders.sql`; identical on `exchange-1`)
- Validator: none
- Conclusion: expectation holds. Including a file a second time keeps its first position.

### i08 (`i08_include_cycle_terminates`)
- SQL: `FROM b AS orders` (`dump/i08_include_cycle_terminates/sql__m__orders__orders.sql`; identical on `exchange-1`)
- Validator: none
- Conclusion: expectation holds. Looker terminates include cycles without errors or warnings.

### e01 (`e01_extends_inherits_the_refined_base`)
- SQL: `orders` and `orders_ext` both read `FROM analytics.orders_clean` (`dump/e01_extends_inherits_the_refined_base/`; identical on `exchange-1`)
- Explore metadata (`explore__main__orders_ext.json`): fields `extra` and `id` present
- Validator: none
- Conclusion: expectation holds.

### s4-e01b (variant: refinement included after `ext.view.lkml`)
- SQL: `orders_ext` reads `FROM analytics.orders_clean AS orders_ext` (`dump/s4-e01b/sql__main__orders_ext__orders_ext.sql`)
- Validator: none
- Conclusion: `extends` inherits refinements on the base view even when the refinement is included after the extending view.

### p01 (`p01_single_semicolon_inside_sql_block`)
- SQL: `WITH orders AS (SELECT id FROM raw.orders WHERE note != ';' ) SELECT REGEXP_REPLACE(orders.note, ';', '') AS orders_cleaned FROM orders` (`dump/p01_single_semicolon_inside_sql_block/sql__m__orders__orders.sql`)
- Validator: none
- Conclusion: expectation holds. Single `;` inside `;;` blocks is preserved verbatim.
