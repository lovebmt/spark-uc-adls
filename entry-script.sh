#!/bin/bash
set -e

echo "Starting Spark SQL with Unity Catalog and ADLS Gen2 support..."

# Check if required environment variables are set
if [ -z "$DATABRICKS_PAT" ]; then
    echo "ERROR: DATABRICKS_PAT environment variable is not set"
    exit 1
fi

if [ -z "$AZURE_CLIENT_ID" ]; then
    echo "ERROR: AZURE_CLIENT_ID environment variable is not set"
    exit 1
fi

if [ -z "$AZURE_CLIENT_SECRET" ]; then
    echo "ERROR: AZURE_CLIENT_SECRET environment variable is not set"
    exit 1
fi

if [ -z "$AZURE_TENANT_ID" ]; then
    echo "ERROR: AZURE_TENANT_ID environment variable is not set"
    exit 1
fi

echo "Environment variables configured successfully"
echo "JAR files available:"
ls -la /opt/spark/jars/*.jar | grep -E "(azure|delta|unity)" || echo "No Azure/Delta/Unity jars found"

echo "Starting Spark Shell with Unity Catalog dev catalog configuration..."

# Use spark-shell for interactive mode
exec ./bin/spark-shell \
  --name "uc-adls-test" \
  --master "local[*]" \
  --conf "spark.sql.extensions=io.delta.sql.DeltaSparkSessionExtension" \
  --conf "spark.sql.catalog.spark_catalog=org.apache.spark.sql.delta.catalog.DeltaCatalog" \
  --conf "spark.sql.catalog.dev=io.unitycatalog.spark.UCSingleCatalog" \
  --conf "spark.sql.catalog.dev.uri=https://adb-3891337712071606.6.azuredatabricks.net/api/2.1/unity-catalog" \
  --conf "spark.sql.catalog.dev.token=${DATABRICKS_PAT}" \
  --conf "spark.sql.defaultCatalog=dev" \
  --conf "spark.hadoop.fs.abfss.impl=org.apache.hadoop.fs.azurebfs.SecureAzureBlobFileSystem" \
  --conf "spark.hadoop.fs.AbstractFileSystem.abfss.impl=org.apache.hadoop.fs.azurebfs.Abfs" \
  --conf "spark.hadoop.fs.azure.account.auth.type.dbstorage6jxyeoxq6l4b4.dfs.core.windows.net=OAuth" \
  --conf "spark.hadoop.fs.azure.account.oauth.provider.type.dbstorage6jxyeoxq6l4b4.dfs.core.windows.net=org.apache.hadoop.fs.azurebfs.oauth2.ClientCredsTokenProvider" \
  --conf "spark.hadoop.fs.azure.account.oauth2.client.id.dbstorage6jxyeoxq6l4b4.dfs.core.windows.net=${AZURE_CLIENT_ID}" \
  --conf "spark.hadoop.fs.azure.account.oauth2.client.secret.dbstorage6jxyeoxq6l4b4.dfs.core.windows.net=${AZURE_CLIENT_SECRET}" \
  --conf "spark.hadoop.fs.azure.account.oauth2.client.endpoint.dbstorage6jxyeoxq6l4b4.dfs.core.windows.net=https://login.microsoftonline.com/${AZURE_TENANT_ID}/oauth2/token" \
  --conf "spark.databricks.delta.retentionDurationCheck.enabled=false" \
  --conf "spark.sql.adaptive.enabled=true" \
  --conf "spark.sql.adaptive.coalescePartitions.enabled=true"
