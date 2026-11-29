view: orders {
  sql_table_name: marketing.orders ;;
  dimension: id { sql: ${TABLE}.id ;; }
  dimension: channel { sql: ${TABLE}.channel ;; }
}
