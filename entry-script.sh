#!/bin/bash
set -e

echo "🚀 Starting Spark SQL with Unity Catalog credential vending..."

# Check if required environment variables are set
if [ -z "$DATABRICKS_PAT" ]; then
    echo "❌ ERROR: DATABRICKS_PAT environment variable is not set"
    exit 1
fi

echo "✅ DATABRICKS_PAT configured for UC credential vending"
echo "📦 Using pre-downloaded JARs (no download needed)..."
echo "JAR files available:"
ls -la /opt/spark/jars/*.jar | grep -E "(azure|delta|unity)" || echo "No Azure/Delta/Unity jars found"

echo "🔧 Starting Spark SQL standalone with UC credential vending configuration..."

# Create SQL test file following uc_credential_vending_test.py pattern
cat > /tmp/uc_test.sql << 'EOF'
-- 🔍 Test 1: List catalogs
SHOW CATALOGS;

-- 🔍 Test 2: List schemas in dev catalog  
SHOW SCHEMAS IN dev;

-- 🔍 Test 3: List tables in dev.raw
SHOW TABLES IN dev.raw;

-- 🔍 Test 4: Query transactions table (UC will vend credentials)
SELECT * FROM dev.raw.transactions LIMIT 5;

-- 🔍 Test 5: Count total records
SELECT COUNT(*) as total_records FROM dev.raw.transactions;

-- 🔍 Test 6: Describe table structure
DESCRIBE EXTENDED dev.raw.transactions;
EOF

echo "📋 Created SQL test file with UC credential vending tests..."
echo "🚀 Running Spark SQL standalone..."

# Use spark-sql for standalone SQL execution with UC credential vending
# UC will automatically vend Azure credentials - no manual Azure auth needed
exec ./bin/spark-sql \
  --name "uc-credential-vending-sql-test" \
  --master "local[*]" \
  --jars "/opt/spark/jars/*.jar" \
  --conf "spark.sql.extensions=io.delta.sql.DeltaSparkSessionExtension" \
  --conf "spark.sql.catalog.spark_catalog=org.apache.spark.sql.delta.catalog.DeltaCatalog" \
  --conf "spark.sql.catalog.dev=io.unitycatalog.spark.UCSingleCatalog" \
  --conf "spark.sql.catalog.dev.uri=https://adb-3891337712071606.6.azuredatabricks.net/api/2.1/unity-catalog" \
  --conf "spark.sql.catalog.dev.token=${DATABRICKS_PAT}" \
  --conf "spark.sql.defaultCatalog=dev" \
  --conf "spark.databricks.delta.retentionDurationCheck.enabled=false" \
  --conf "spark.sql.adaptive.enabled=true" \
  --conf "spark.sql.adaptive.coalescePartitions.enabled=true" \
  --conf "spark.sparkContext.logLevel=ERROR" \
  -f /tmp/uc_test.sql
