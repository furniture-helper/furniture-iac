resource "postgresql_role" "digest_generator_user" {
  name  = "digest_generator_user"
  login = true
  roles = ["rds_iam"]
}

resource "postgresql_grant" "digest_generator_user_connect" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.digest_generator_user.name
  object_type = "database"
  privileges  = ["CONNECT"]
}

resource "postgresql_grant" "digest_generator_user_schema_usage" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.digest_generator_user.name
  schema      = "public"
  object_type = "schema"
  privileges  = ["USAGE"]
}

resource "postgresql_grant" "digest_generator_user_tables_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.digest_generator_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["favourites", "page_inferred_labels", "product_price_history", "digest_preferences"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "digest_generator_user_notifications_delivery_ledger_insert" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.digest_generator_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["notifications_delivery_ledger"]
  privileges  = ["SELECT", "UPDATE", "INSERT"]
}
