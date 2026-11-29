view: orders {
  sql_table_name: finance.orders ;;
  dimension: id { sql: ${TABLE}.id ;; }
  dimension: amount { sql: ${TABLE}.amount ;; }
}
