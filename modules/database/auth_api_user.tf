resource "postgresql_role" "auth_api_user" {
  name  = "auth_api_user"
  login = true
  roles = ["rds_iam"]
}

resource "postgresql_grant" "auth_api_user_connect" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.auth_api_user.name
  object_type = "database"
  privileges  = ["CONNECT"]
}

resource "postgresql_grant" "auth_api_user_schema_usage" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.auth_api_user.name
  schema      = "auth"
  object_type = "schema"
  privileges  = ["USAGE"]
}

resource "postgresql_grant" "auth_api_user_roles_read" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.auth_api_user.name
  schema      = "auth"
  object_type = "table"
  objects     = ["roles"]
  privileges  = ["SELECT"]
}

resource "postgresql_grant" "auth_api_user_users_write" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.auth_api_user.name
  schema      = "auth"
  object_type = "table"
  objects     = ["users"]
  privileges  = ["SELECT", "INSERT", "UPDATE"]
}

resource "postgresql_grant" "auth_api_user_refresh_tokens_write" {
  database    = local.db_credentials.database_name
  role        = postgresql_role.auth_api_user.name
  schema      = "auth"
  object_type = "table"
  objects     = ["refresh_tokens"]
  privileges  = ["SELECT", "INSERT", "UPDATE"]
}
