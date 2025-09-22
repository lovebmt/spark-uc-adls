#!/bin/bash
set -e

# Config versions
SPARK_VERSION=3.5.1
HADOOP_VERSION=3
JARS_DIR="./jars"
SPARK_HOME_LOCAL="./spark"

mkdir -p "$JARS_DIR"
mkdir -p "$SPARK_HOME_LOCAL"

echo "➡️ Downloading Spark ${SPARK_VERSION} with Hadoop ${HADOOP_VERSION}..."

# Spark tarball
wget -c O- "https://archive.apache.org/dist/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}.tgz" 
mv "spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}" "$SPARK_HOME_LOCAL"

echo "➡️ Downloading required jars into $JARS_DIR ..."

# Delta Lake
wget -q -O "$JARS_DIR/delta-spark_2.12-3.2.1.jar" \
  https://repo1.maven.org/maven2/io/delta/delta-spark_2.12/3.2.1/delta-spark_2.12-3.2.1.jar

# Delta Storage (required for Delta Lake 3.2+)
wget -q -O "$JARS_DIR/delta-storage_2.12-3.2.1.jar" \
  https://repo1.maven.org/maven2/io/delta/delta-storage_2.12/3.2.1/delta-storage_2.12-3.2.1.jar

# Unity Catalog Spark Connector
wget -q -O "$JARS_DIR/unitycatalog-spark_2.12-0.2.0.jar" \
  https://repo1.maven.org/maven2/io/unitycatalog/unitycatalog-spark_2.12/0.2.0/unitycatalog-spark_2.12-0.2.0.jar

# Hadoop Azure connector
wget -q -O "$JARS_DIR/hadoop-azure-3.3.4.jar" \
  https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-azure/3.3.4/hadoop-azure-3.3.4.jar

# Azure Storage Blob SDK
wget -q -O "$JARS_DIR/azure-storage-blob-12.19.0.jar" \
  https://repo1.maven.org/maven2/com/azure/azure-storage-blob/12.19.0/azure-storage-blob-12.19.0.jar

echo "✅ Spark + JARs ready!"
