#!/bin/bash
set -e
# Load environment variables from .env file
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi
echo "🚀 Starting Spark SQL Interactive with Unity Catalog credential vending..."
echo "======================================================================"

# Check if required environment variables are set
if [ -z "$DATABRICKS_PAT" ]; then
    echo "❌ ERROR: DATABRICKS_PAT environment variable is not set"
    exit 1
fi

echo "✅ DATABRICKS_PAT configured for UC credential vending"
echo "📦 Using pre-downloaded JARs (no download needed)..."
echo "======================================================================"

# Start Spark SQL standalone with UC credential vending
# UC will automatically vend Azure credentials - no manual Azure auth needed
docker run -it --rm \
  --name "spark-sql-uc-credential-vending" \
  -v "$(pwd)/jars:/opt/spark/extra-jars" \
  -e DATABRICKS_PAT="${DATABRICKS_PAT}" \
  spark-uc:latest \
  /opt/spark/bin/spark-sql \
  --master "local[*]" \
  --jars "/opt/spark/extra-jars/*.jar" \
  --conf "spark.sql.extensions=io.delta.sql.DeltaSparkSessionExtension" \
  --conf "spark.sql.catalog.spark_catalog=org.apache.spark.sql.delta.catalog.DeltaCatalog" \
  --conf "spark.sql.catalog.dev=io.unitycatalog.spark.UCSingleCatalog" \
  --conf "spark.sql.catalog.dev.uri=https://adb-3891337712071606.6.azuredatabricks.net/api/2.1/unity-catalog" \
  --conf "spark.sql.catalog.dev.token=${DATABRICKS_PAT}" \
  --conf "spark.sql.defaultCatalog=dev" \
  --conf "spark.databricks.delta.retentionDurationCheck.enabled=false" \
  --conf "spark.sql.adaptive.enabled=true" \
  --conf "spark.sql.adaptive.coalescePartitions.enabled=true"
