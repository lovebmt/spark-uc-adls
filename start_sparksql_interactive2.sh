#!/bin/bash
set -e
# Load environment variables from .env file
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi
echo "🚀 Starting Spark SQL Interactive 2 with ADLS connection..."
echo "========================================================="

# Load environment variables from .env file
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

# Check if required environment variables are set
if [ -z "$CONTAINER_NAME" ]; then
    echo "❌ ERROR: CONTAINER_NAME environment variable is not set"
    exit 1
fi

if [ -z "$STORAGE_ACCOUNT" ]; then
    echo "❌ ERROR: STORAGE_ACCOUNT environment variable is not set"
    exit 1
fi

if [ -z "$SAS_TOKEN" ]; then
    echo "❌ ERROR: SAS_TOKEN environment variable is not set"
    exit 1
fi

echo "✅ ADLS configuration loaded"
echo "📦 Container: $CONTAINER_NAME"
echo "📦 Storage Account: $STORAGE_ACCOUNT"
echo "========================================================="

# Start Spark SQL with ADLS configuration
docker run -it --rm \
  --name "spark-sql-adls-interactive2" \
  -v "$(pwd)/jars:/opt/spark/extra-jars" \
  -e CONTAINER_NAME="${CONTAINER_NAME}" \
  -e STORAGE_ACCOUNT="${STORAGE_ACCOUNT}" \
  -e SAS_TOKEN="${SAS_TOKEN}" \
  spark-uc:latest \
  /opt/spark/bin/spark-sql \
  --master "local[*]" \
  --packages "io.delta:delta-spark_2.12:3.3.0,org.apache.spark:spark-sql-kafka-0-10_2.12:3.4.1,org.eclipse.jetty:jetty-http:9.3.24.v20180605,org.eclipse.jetty:jetty-io:9.3.24.v20180605,org.eclipse.jetty:jetty-security:9.3.24.v20180605,org.eclipse.jetty:jetty-server:9.3.24.v20180605,org.eclipse.jetty:jetty-servlet:9.3.24.v20180605,org.eclipse.jetty:jetty-xml:9.3.24.v20180605,org.apache.hadoop:hadoop-azure:3.3.3,com.microsoft.azure:azure-storage:8.6.6" \
  --driver-class-path "/azure-storage-file-datalake-12.14.1.jar:/hadoop-azure-3.3.3.jar:/hadoop-common-3.3.3.jar:/hadoop-azure-datalake-3.3.3.jar:/opt/Hao/package/azure-storage-8.6.6.jar:/jetty-util-ajax-9.3.24.v20180605.jar:org.eclipse.jetty_jetty-security-9.3.24.v20180605.jar:org.eclipse.jetty_jetty-server-9.3.24.v20180605.jar:org.eclipse.jetty_jetty-servlet-9.3.24.v20180605.jar:org.eclipse.jetty_jetty-xml-9.3.24.v20180605.jar:jetty-util-9.4.44.v20210927.jar" \
  --conf "spark.executor.extraClassPath=/azure-storage-file-datalake-12.14.1.jar:/hadoop-azure-3.3.3.jar:/hadoop-common-3.3.3.jar:/hadoop-azure-datalake-3.3.3.jar:/azure-storage-8.6.6.jar:/jetty-util-ajax-9.3.24.v20180605.jar:org.eclipse.jetty_jetty-security-9.3.24.v20180605.jar:org.eclipse.jetty_jetty-server-9.3.24.v20180605.jar:org.eclipse.jetty_jetty-servlet-9.3.24.v20180605.jar:org.eclipse.jetty_jetty-xml-9.3.24.v20180605.jar:package/jetty-util-9.4.44.v20210927.jar" \
  --conf "spark.sql.shuffle.partitions=200" \
  --conf "spark.sql.extensions=io.delta.sql.DeltaSparkSessionExtension" \
  --conf "spark.sql.catalog.spark_catalog=org.apache.spark.sql.delta.catalog.DeltaCatalog" \
  --conf "spark.hadoop.fs.azure.sas.${CONTAINER_NAME}.${STORAGE_ACCOUNT}.blob.core.windows.net=${SAS_TOKEN}"
