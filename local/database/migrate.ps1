$SourceEndpoint = "furniture-db-instance-v2.cvu6woqssau2.eu-west-1.rds.amazonaws.com"
$TargetEndpoint = "furniture-db-instance-v3.cvu6woqssau2.eu-west-1.rds.amazonaws.com"
$Region = "eu-west-1"
$env:PGSSLMODE = "require"
$FurniturePublicTables = @(
    "public.brands",
    "public.crawl_logs",
    "public.matching_products",
    "public.minimized_pages",
    "public.page_classifications",
    "public.page_inferred_labels",
    "public.page_labels",
    "public.page_labels_corrections",
    "public.page_labels_with_llm",
    "public.pages",
    "public.product_price_history",
    "public.products_embeddings_finetuned_768_2",
    "public.structured_crawler_logs"
)

# if ($FurniturePublicTables.Count -eq 0) {
#     throw "The public-table allowlist is empty; refusing to drop tables."
# }
#
# $AllowedPublicNames = @()
# foreach ($QualifiedTable in $FurniturePublicTables) {
#     if ($QualifiedTable -match '^public\.([A-Za-z_][A-Za-z0-9_$]*)$') {
#         $AllowedPublicNames += $Matches[1]
#     }
#     else {
#         throw "Invalid table name in allowlist: $QualifiedTable"
#     }
# }
#
# $AllowedNamesSql = ($AllowedPublicNames | ForEach-Object { "'" + $_.Replace("'", "''") + "'" }) -join ", "
# $ListUnlistedSql = @"
# SELECT t.tablename
# FROM pg_tables t
# JOIN pg_namespace n ON n.nspname = t.schemaname
# JOIN pg_class c ON c.relnamespace = n.oid AND c.relname = t.tablename
# WHERE t.schemaname = 'public'
#   AND t.tablename <> ALL (ARRAY[$AllowedNamesSql]::text[])
#   AND NOT EXISTS (
#       SELECT 1
#       FROM pg_inherits i
#       JOIN pg_class parent ON parent.oid = i.inhparent
#       JOIN pg_namespace parent_schema ON parent_schema.oid = parent.relnamespace
#       WHERE i.inhrelid = c.oid
#         AND parent_schema.nspname = 'public'
#         AND parent.relkind = 'p'
#   )
# ORDER BY t.tablename;
# "@
# $env:PGPASSWORD = aws rds generate-db-auth-token --hostname $SourceEndpoint --port 5432 --region $Region --username terraform_user
# $UnlistedTables = @(& psql --host $SourceEndpoint --port 5432 --username terraform_user --dbname furniture --tuples-only --no-align --set ON_ERROR_STOP=1 --command $ListUnlistedSql)
# if ($LASTEXITCODE -ne 0) {
#     throw "Could not list furniture.public tables; no tables were dropped."
# }
# $UnlistedTables = @($UnlistedTables | ForEach-Object { $_.Trim() } | Where-Object { $_ })
#
# if ($UnlistedTables.Count -gt 0) {
#     $SelectedPartitionCheckSql = @"
# SELECT EXISTS (
#     SELECT 1
#     FROM pg_inherits i
#     JOIN pg_class parent ON parent.oid = i.inhparent
#     JOIN pg_namespace parent_schema ON parent_schema.oid = parent.relnamespace
#     JOIN pg_class child ON child.oid = i.inhrelid
#     JOIN pg_namespace child_schema ON child_schema.oid = child.relnamespace
#     WHERE parent.relkind = 'p'
#       AND parent_schema.nspname = 'public'
#       AND child_schema.nspname = 'public'
#       AND child.relname = ANY (ARRAY[$AllowedNamesSql]::text[])
#       AND parent.relname <> ALL (ARRAY[$AllowedNamesSql]::text[])
# );
# "@
#     $HasSelectedPartitionChild = @(& psql --host $SourceEndpoint --port 5432 --username terraform_user --dbname furniture --tuples-only --no-align --set ON_ERROR_STOP=1 --command $SelectedPartitionCheckSql)
#     if ($LASTEXITCODE -ne 0) {
#         throw "Could not check selected partition tables; no tables were dropped."
#     }
#     if (($HasSelectedPartitionChild -join "").Trim() -eq "t") {
#         throw "An allowlisted partition has an unallowlisted public parent. Add the parent to the allowlist; no tables were dropped."
#     }
#
#     $InheritanceCheckSql = @"
# SELECT EXISTS (
#     SELECT 1
#     FROM pg_inherits i
#     JOIN pg_class parent ON parent.oid = i.inhparent
#     JOIN pg_namespace parent_schema ON parent_schema.oid = parent.relnamespace
#     JOIN pg_class child ON child.oid = i.inhrelid
#     JOIN pg_namespace child_schema ON child_schema.oid = child.relnamespace
#     WHERE parent.relkind = 'r'
#       AND child.relkind = 'r'
#       AND (parent_schema.nspname = 'public' OR child_schema.nspname = 'public')
# );
# "@
#     $HasInheritedTables = @(& psql --host $SourceEndpoint --port 5432 --username terraform_user --dbname furniture --tuples-only --no-align --set ON_ERROR_STOP=1 --command $InheritanceCheckSql)
#     if ($LASTEXITCODE -ne 0) {
#         throw "Could not check inherited tables; no tables were dropped."
#     }
#     if (($HasInheritedTables -join "").Trim() -eq "t") {
#         throw "Non-partitioned inherited public tables detected. Review them manually; no tables were dropped."
#     }
#
#     Write-Host "The following tables will be permanently dropped from furniture.public on v2:"
#     $UnlistedTables | ForEach-Object { Write-Host "  $_" }
#     Write-Host "Dropping an unlisted partitioned parent also removes its child partitions."
#     Write-Host "CASCADE will also remove dependent views and other dependent objects."
#     $Confirmation = Read-Host "Type DROP UNLISTED PUBLIC TABLES AND DEPENDENCIES FROM V2 to continue"
#     if ($Confirmation -cne "DROP UNLISTED PUBLIC TABLES AND DEPENDENCIES FROM V2") {
#         throw "Drop cancelled; no tables were dropped."
#     }
#
#     $QuotedDropTables = $UnlistedTables | ForEach-Object { 'public."' + $_.Replace('"', '""') + '"' }
#     $DropSql = "DROP TABLE $($QuotedDropTables -join ', ') CASCADE;"
#     $env:PGPASSWORD = aws rds generate-db-auth-token --hostname $SourceEndpoint --port 5432 --region $Region --username terraform_user
#     & psql --host $SourceEndpoint --port 5432 --username terraform_user --dbname furniture --set ON_ERROR_STOP=1 --command $DropSql
#     if ($LASTEXITCODE -ne 0) {
#         throw "DROP TABLE CASCADE failed; resolve remaining dependencies manually. No dump was created."
#     }
# }
# else {
#     Write-Host "No unlisted furniture.public tables need to be dropped."
# }
#
# $env:PGPASSWORD = aws rds generate-db-auth-token --hostname $SourceEndpoint --port 5432 --region $Region --username terraform_user
# pg_dump --host $SourceEndpoint --port 5432 --username terraform_user --dbname furniture --format=custom --no-owner --no-acl --file furniture-full-after-prune.dump
# if ($LASTEXITCODE -ne 0) {
#     throw "pg_dump of furniture failed."
# }
#
# $env:PGPASSWORD = aws rds generate-db-auth-token --hostname $SourceEndpoint --port 5432 --region $Region --username terraform_user
# pg_dump --host $SourceEndpoint --port 5432 --username terraform_user --dbname metabase --schema public --format=custom --no-owner --no-acl --file metabase-public.dump
# if ($LASTEXITCODE -ne 0) {
#     throw "pg_dump of metabase.public failed."
# }

$MasterSecretJson = aws secretsmanager get-secret-value --region $Region --secret-id furniture_rds_master_credentials --query SecretString --output text
if ($LASTEXITCODE -ne 0) {
    throw "Could not retrieve the RDS master credentials; target databases were not changed."
}
$TargetMasterCredentials = $MasterSecretJson | ConvertFrom-Json
$TargetMasterUsername = [string]$TargetMasterCredentials.username
$TargetMasterPassword = [string]$TargetMasterCredentials.password
if ([string]::IsNullOrWhiteSpace($TargetMasterUsername) -or [string]::IsNullOrWhiteSpace($TargetMasterPassword)) {
    throw "The RDS master credentials secret is missing username or password; target databases were not changed."
}

$TargetRoleSetupSql = @'
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'terraform_user') THEN
        CREATE ROLE terraform_user LOGIN;
    END IF;
END
$$;
ALTER ROLE terraform_user CREATEDB;
GRANT rds_iam TO terraform_user;
'@
$env:PGPASSWORD = $TargetMasterPassword
# & psql --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname postgres --set ON_ERROR_STOP=1 --command $TargetRoleSetupSql
# $PsqlExitCode = $LASTEXITCODE
# Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
# if ($PsqlExitCode -ne 0) {
#     throw "Could not prepare terraform_user on v3; target databases were not reset."
# }
#
# $ResetConfirmation = Read-Host "Type RESET V3 FURNITURE DATABASE to discard the current target database"
# if ($ResetConfirmation -cne "RESET V3 FURNITURE DATABASE") {
#     throw "Target furniture reset cancelled."
# }
#
# $env:PGPASSWORD = $TargetMasterPassword
# & psql --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname postgres --set ON_ERROR_STOP=1 --command "DROP DATABASE IF EXISTS furniture WITH (FORCE);"
# $PsqlExitCode = $LASTEXITCODE
# Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
# if ($PsqlExitCode -ne 0) {
#     throw "Could not reset target furniture database."
# }
#
# $env:PGPASSWORD = $TargetMasterPassword
# & psql --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname postgres --set ON_ERROR_STOP=1 --command "CREATE DATABASE furniture;"
# $PsqlExitCode = $LASTEXITCODE
# Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
# if ($PsqlExitCode -ne 0) {
#     throw "Could not recreate target furniture database."
# }
#
# $env:PGPASSWORD = $TargetMasterPassword
# pg_restore --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname furniture --no-owner --no-acl --exit-on-error --verbose furniture-full-after-prune.dump
# $RestoreExitCode = $LASTEXITCODE
# Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
# if ($RestoreExitCode -ne 0) {
#     throw "pg_restore of furniture failed; inspect v3 before retrying."
# }
#
# $GrantFurnitureSql = @'
# GRANT CONNECT, CREATE, TEMPORARY ON DATABASE furniture TO terraform_user;
# DO $$
# DECLARE
#     s record;
# BEGIN
#     FOR s IN
#         SELECT nspname
#         FROM pg_namespace
#         WHERE nspname <> 'information_schema'
#           AND nspname NOT LIKE 'pg_%'
#     LOOP
#         EXECUTE format('GRANT ALL PRIVILEGES ON SCHEMA %I TO terraform_user', s.nspname);
#         EXECUTE format('GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA %I TO terraform_user', s.nspname);
#         EXECUTE format('GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA %I TO terraform_user', s.nspname);
#         EXECUTE format('GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA %I TO terraform_user', s.nspname);
#     END LOOP;
# END
# $$;
# '@
# $env:PGPASSWORD = $TargetMasterPassword
# & psql --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname furniture --set ON_ERROR_STOP=1 --command $GrantFurnitureSql
# $PsqlExitCode = $LASTEXITCODE
# Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
# if ($PsqlExitCode -ne 0) {
#     throw "Furniture restored, but granting terraform_user privileges failed."
# }

$MetabaseResetConfirmation = Read-Host "Type RESET V3 METABASE DATABASE to discard the current target database"
if ($MetabaseResetConfirmation -cne "RESET V3 METABASE DATABASE") {
    throw "Target metabase reset cancelled."
}

$env:PGPASSWORD = $TargetMasterPassword
& psql --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname postgres --set ON_ERROR_STOP=1 --command "DROP DATABASE IF EXISTS metabase WITH (FORCE);"
$PsqlExitCode = $LASTEXITCODE
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
if ($PsqlExitCode -ne 0) {
    throw "Could not reset target metabase database."
}

$env:PGPASSWORD = $TargetMasterPassword
& createdb --host $TargetEndpoint --port 5432 --username $TargetMasterUsername metabase
$CreatedbExitCode = $LASTEXITCODE
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
if ($CreatedbExitCode -ne 0) {
    throw "Could not recreate target metabase database."
}

$env:PGPASSWORD = $TargetMasterPassword
& psql --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname metabase --set ON_ERROR_STOP=1 --command "CREATE EXTENSION IF NOT EXISTS citext WITH SCHEMA public;"
$PsqlExitCode = $LASTEXITCODE
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
if ($PsqlExitCode -ne 0) {
    throw "Could not install citext in target metabase database."
}

$MetabaseRestoreListPath = Join-Path (Get-Location) "metabase-public-restore.list"
$MetabaseRestoreList = @(& pg_restore --list metabase-public.dump)
if ($LASTEXITCODE -ne 0) {
    throw "Could not read the Metabase archive TOC."
}
$MetabaseRestoreList = @(
    $MetabaseRestoreList | Where-Object {
        $_ -notmatch '^\s*\d+;\s+\d+\s+\d+\s+SCHEMA\s+-\s+public(?:\s|$)' -and
        $_ -notmatch '^\s*\d+;\s+\d+\s+\d+\s+EXTENSION\s+-\s+citext(?:\s|$)'
    }
)
[System.IO.File]::WriteAllLines($MetabaseRestoreListPath, $MetabaseRestoreList, [System.Text.UTF8Encoding]::new($false))

$env:PGPASSWORD = $TargetMasterPassword
pg_restore --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname metabase --no-owner --no-acl --exit-on-error --verbose --use-list $MetabaseRestoreListPath metabase-public.dump
$RestoreExitCode = $LASTEXITCODE
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
if ($RestoreExitCode -ne 0) {
    throw "pg_restore of metabase.public failed; inspect v3 before retrying."
}

$GrantMetabaseSql = @'
GRANT CONNECT, CREATE, TEMPORARY ON DATABASE metabase TO terraform_user;
DO $$
DECLARE
    s record;
BEGIN
    FOR s IN
        SELECT nspname
        FROM pg_namespace
        WHERE nspname <> 'information_schema'
          AND nspname NOT LIKE 'pg_%'
    LOOP
        EXECUTE format('GRANT ALL PRIVILEGES ON SCHEMA %I TO terraform_user', s.nspname);
        EXECUTE format('GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA %I TO terraform_user', s.nspname);
        EXECUTE format('GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA %I TO terraform_user', s.nspname);
        EXECUTE format('GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA %I TO terraform_user', s.nspname);
    END LOOP;
END
$$;
'@
$env:PGPASSWORD = $TargetMasterPassword
& psql --host $TargetEndpoint --port 5432 --username $TargetMasterUsername --dbname metabase --set ON_ERROR_STOP=1 --command $GrantMetabaseSql
$PsqlExitCode = $LASTEXITCODE
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
if ($PsqlExitCode -ne 0) {
    throw "Metabase restored, but granting terraform_user privileges failed."
}

$TargetMasterPassword = $null
$TargetMasterCredentials = $null
$MasterSecretJson = $null