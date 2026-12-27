resource "postgresql_role" "search_api_user" {
  name  = "search_api_user"
  login = true
  roles = ["rds_iam"]
}

resource "postgresql_grant" "search_api_user_connect" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  object_type = "database"
  privileges  = ["CONNECT"]
}

resource "postgresql_grant" "search_api_user_schema_usage" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "schema"
  privileges  = ["USAGE"]
}

resource "postgresql_grant" "search_api_user_analytics_schema_usage" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "analytics"
  object_type = "schema"
  privileges  = ["USAGE"]
}

resource "postgresql_grant" "search_api_user_auth_schema_usage" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "auth"
  object_type = "schema"
  privileges  = ["USAGE"]
}

resource "postgresql_grant" "search_api_user_auth_users_user_id_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "auth"
  object_type = "column"
  objects     = ["users"]
  columns     = ["user_id"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_product_metadata_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "analytics"
  object_type = "table"
  objects     = ["product_metadata_snapshot", "product_metadata_history"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_price_drops_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "analytics"
  object_type = "table"
  objects     = ["top_product_price_drops_relative", "top_product_price_drops_absolute"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_page_inferred_labels_table_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["page_inferred_labels"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_page_classifications_table_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["page_classifications"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_product_price_history_table_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["product_price_history"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_products_embeddings_finetuned_768_2_table_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["products_embeddings_finetuned_768_2"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_pages_table_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["pages"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_minimized_pages_table_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["minimized_pages"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "search_api_user_favourites_table_write" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["favourites"]
  privileges  = ["SELECT", "INSERT", "UPDATE"]
}

resource "postgresql_grant" "search_api_user_digest_preferences_table_write" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["digest_preferences"]
  privileges  = ["SELECT", "INSERT", "UPDATE"]
}

resource "postgresql_grant" "search_api_user_matching_products_table_write" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["matching_products"]
  privileges  = ["SELECT", "INSERT", "UPDATE"]
}

resource "postgresql_grant" "search_api_user_corrections_table_write" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["page_labels_corrections"]
  privileges  = ["SELECT", "INSERT", "UPDATE"]
}

resource "postgresql_grant" "search_api_user_product_similarity_labels_table_write" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.search_api_user.name
  schema      = "public"
  object_type = "table"
  objects     = ["product_similarity_labels"]
  privileges  = ["SELECT", "INSERT", "UPDATE"]
}
