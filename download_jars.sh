#!/bin/bash
set -e

# Config versions
SPARK_VERSION=3.5.1
HADOOP_VERSION=3
JARS_DIR="./jars"
SPARK_HOME_LOCAL="./spark"

mkdir -p "$JARS_DIR"
mkdir -p "$SPARK_HOME_LOCAL"

# Function to get expected file size from Maven repository
get_expected_size() {
    local url="$1"
    local filename="$2"
    
    # Extract directory URL from file URL
    local dir_url=$(dirname "$url")
    
    # Get directory listing and extract file size
    local expected_size=$(curl -s "$dir_url/" | grep -o "${filename}.*[0-9]\{4,\}" | sed 's/.*[[:space:]]\([0-9]\{4,\}\)[[:space:]].*/\1/' | head -1)
    echo "$expected_size"
}

# Function to verify JAR integrity
verify_jar() {
    local filename="$1"
    local url="$2"
    
    # Check if file can be opened as ZIP/JAR
    if ! unzip -t "$filename" >/dev/null 2>&1; then
        echo "❌ $filename is corrupted (not a valid JAR)"
        return 1
    fi
    
    # Get SHA1 hash from Maven repo
    local sha1_url="${url}.sha1"
    local expected_sha1=$(curl -s "$sha1_url" | cut -d' ' -f1)
    
    if [ -n "$expected_sha1" ]; then
        local actual_sha1=$(sha1sum "$filename" | cut -d' ' -f1)
        if [ "$actual_sha1" = "$expected_sha1" ]; then
            echo "✅ SHA1 hash verified"
            return 0
        else
            echo "❌ SHA1 hash mismatch (expected: $expected_sha1, got: $actual_sha1)"
            return 1
        fi
    else
        echo "⚠️  Could not get SHA1 hash, skipping verification"
        return 0
    fi
}

# Enhanced function to check file and download if needed
check_and_download() {
    local url="$1"
    local filename="$2"
    local jar_name=$(basename "$filename")
    
    echo "🔍 Checking $jar_name..."
    
    # Get expected file size from Maven repository
    local expected_size=$(get_expected_size "$url" "$jar_name")
    
    if [ -f "$filename" ]; then
        local current_size=$(stat -c%s "$filename" 2>/dev/null || echo "0")
        
        # Check size match
        if [ -n "$expected_size" ] && [ "$current_size" -eq "$expected_size" ]; then
            echo "✅ $jar_name exists with correct size (${current_size} bytes)"
            
            # Verify JAR integrity
            if verify_jar "$filename" "$url"; then
                echo "✅ $jar_name verified - skipping download"
                return 0
            else
                echo "⚠️  $jar_name failed verification - re-downloading"
                rm -f "$filename"
            fi
        elif [ "$current_size" -gt 1000 ]; then
            echo "⚠️  $jar_name size mismatch (expected: ${expected_size:-unknown}, got: $current_size) - re-downloading"
            rm -f "$filename"
        else
            echo "⚠️  $jar_name too small or missing - downloading"
            rm -f "$filename"
        fi
    fi
    
    echo "📥 Downloading $jar_name..."
    if [ -n "$expected_size" ]; then
        echo "   Expected size: $expected_size bytes"
    fi
    
    # Download with progress bar
    if wget --progress=bar:force -O "$filename" "$url" 2>&1 | \
       sed -u 's/.*\s\([0-9]\+%\).*\s\([0-9.]\+[KMGT]\?\).*\s\([0-9hms]\+\).*/   Progress: \1 (\2\/s, ETA: \3)/'; then
        
        local new_size=$(stat -c%s "$filename" 2>/dev/null || echo "0")
        echo "✅ Downloaded $jar_name (${new_size} bytes)"
        
        # Verify downloaded file
        if verify_jar "$filename" "$url"; then
            echo "✅ $jar_name verified successfully"
            return 0
        else
            echo "❌ Downloaded $jar_name failed verification"
            rm -f "$filename"
            return 1
        fi
    else
        echo "❌ Failed to download $jar_name"
        return 1
    fi
}

echo "➡️ Downloading Spark ${SPARK_VERSION} with Hadoop ${HADOOP_VERSION}..."

# Spark tarball (skip if already exists)
if [ ! -f "spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}.tgz" ]; then
    echo "📥 Downloading Spark tarball..."
    wget -c "https://archive.apache.org/dist/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}.tgz"
else
    echo "✅ Spark tarball already exists - skipping"
fi

if [ ! -d "$SPARK_HOME_LOCAL" ]; then
    echo "📂 Extracting Spark..."
    tar -xzf "spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}.tgz"
    mv "spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}" "$SPARK_HOME_LOCAL"
else
    echo "✅ Spark directory already exists - skipping extraction"
fi

echo "➡️ Downloading required jars into $JARS_DIR ..."

# Core Delta Lake packages
echo "📦 Delta Lake packages..."
check_and_download "https://repo1.maven.org/maven2/io/delta/delta-spark_2.12/3.2.1/delta-spark_2.12-3.2.1.jar" \
  "$JARS_DIR/delta-spark_2.12-3.2.1.jar"

check_and_download "https://repo1.maven.org/maven2/io/delta/delta-storage/3.2.1/delta-storage-3.2.1.jar" \
  "$JARS_DIR/delta-storage-3.2.1.jar"

# Unity Catalog packages
echo "📦 Unity Catalog packages..."
check_and_download "https://repo1.maven.org/maven2/io/unitycatalog/unitycatalog-spark_2.12/0.2.0/unitycatalog-spark_2.12-0.2.0.jar" \
  "$JARS_DIR/unitycatalog-spark_2.12-0.2.0.jar"

check_and_download "https://repo1.maven.org/maven2/io/unitycatalog/unitycatalog-client/0.2.0/unitycatalog-client-0.2.0.jar" \
  "$JARS_DIR/unitycatalog-client-0.2.0.jar"

# ANTLR dependencies
echo "📦 ANTLR dependencies..."
check_and_download "https://repo1.maven.org/maven2/org/antlr/antlr4-runtime/4.9.3/antlr4-runtime-4.9.3.jar" \
  "$JARS_DIR/antlr4-runtime-4.9.3.jar"

check_and_download "https://repo1.maven.org/maven2/org/antlr/antlr4/4.9.3/antlr4-4.9.3.jar" \
  "$JARS_DIR/antlr4-4.9.3.jar"

check_and_download "https://repo1.maven.org/maven2/org/antlr/antlr-runtime/3.5.2/antlr-runtime-3.5.2.jar" \
  "$JARS_DIR/antlr-runtime-3.5.2.jar"

check_and_download "https://repo1.maven.org/maven2/org/antlr/ST4/4.3.1/ST4-4.3.1.jar" \
  "$JARS_DIR/ST4-4.3.1.jar"

# Logging dependencies
echo "📦 Logging dependencies..."
check_and_download "https://repo1.maven.org/maven2/org/slf4j/slf4j-api/2.0.13/slf4j-api-2.0.13.jar" \
  "$JARS_DIR/slf4j-api-2.0.13.jar"

check_and_download "https://repo1.maven.org/maven2/org/apache/logging/log4j/log4j-slf4j2-impl/2.23.1/log4j-slf4j2-impl-2.23.1.jar" \
  "$JARS_DIR/log4j-slf4j2-impl-2.23.1.jar"

check_and_download "https://repo1.maven.org/maven2/org/apache/logging/log4j/log4j-api/2.23.1/log4j-api-2.23.1.jar" \
  "$JARS_DIR/log4j-api-2.23.1.jar"

check_and_download "https://repo1.maven.org/maven2/org/apache/logging/log4j/log4j-core/2.23.1/log4j-core-2.23.1.jar" \
  "$JARS_DIR/log4j-core-2.23.1.jar"

# Jackson dependencies  
echo "📦 Jackson dependencies..."
check_and_download "https://repo1.maven.org/maven2/com/fasterxml/jackson/core/jackson-databind/2.15.0/jackson-databind-2.15.0.jar" \
  "$JARS_DIR/jackson-databind-2.15.0.jar"

check_and_download "https://repo1.maven.org/maven2/com/fasterxml/jackson/module/jackson-module-scala_2.12/2.15.0/jackson-module-scala_2.12-2.15.0.jar" \
  "$JARS_DIR/jackson-module-scala_2.12-2.15.0.jar"

check_and_download "https://repo1.maven.org/maven2/com/fasterxml/jackson/core/jackson-annotations/2.15.0/jackson-annotations-2.15.0.jar" \
  "$JARS_DIR/jackson-annotations-2.15.0.jar"

check_and_download "https://repo1.maven.org/maven2/com/fasterxml/jackson/core/jackson-core/2.15.0/jackson-core-2.15.0.jar" \
  "$JARS_DIR/jackson-core-2.15.0.jar"

check_and_download "https://repo1.maven.org/maven2/com/fasterxml/jackson/dataformat/jackson-dataformat-xml/2.15.0/jackson-dataformat-xml-2.15.0.jar" \
  "$JARS_DIR/jackson-dataformat-xml-2.15.0.jar"

check_and_download "https://repo1.maven.org/maven2/com/fasterxml/jackson/datatype/jackson-datatype-jsr310/2.17.0/jackson-datatype-jsr310-2.17.0.jar" \
  "$JARS_DIR/jackson-datatype-jsr310-2.17.0.jar"

check_and_download "https://repo1.maven.org/maven2/org/openapitools/jackson-databind-nullable/0.2.6/jackson-databind-nullable-0.2.6.jar" \
  "$JARS_DIR/jackson-databind-nullable-0.2.6.jar"

# Hadoop dependencies
echo "📦 Hadoop dependencies..."
check_and_download "https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-client-runtime/3.4.0/hadoop-client-runtime-3.4.0.jar" \
  "$JARS_DIR/hadoop-client-runtime-3.4.0.jar"

check_and_download "https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-client-api/3.4.0/hadoop-client-api-3.4.0.jar" \
  "$JARS_DIR/hadoop-client-api-3.4.0.jar"

# Azure Storage dependencies (existing)
echo "📦 Azure Storage dependencies..."
check_and_download "https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-azure/3.3.4/hadoop-azure-3.3.4.jar" \
  "$JARS_DIR/hadoop-azure-3.3.4.jar"

check_and_download "https://repo1.maven.org/maven2/com/azure/azure-storage-blob/12.19.0/azure-storage-blob-12.19.0.jar" \
  "$JARS_DIR/azure-storage-blob-12.19.0.jar"

# Additional dependencies
echo "📦 Additional dependencies..."
check_and_download "https://repo1.maven.org/maven2/com/google/code/findbugs/jsr305/3.0.2/jsr305-3.0.2.jar" \
  "$JARS_DIR/jsr305-3.0.2.jar"

check_and_download "https://repo1.maven.org/maven2/com/thoughtworks/paranamer/paranamer/2.8/paranamer-2.8.jar" \
  "$JARS_DIR/paranamer-2.8.jar"

check_and_download "https://repo1.maven.org/maven2/org/codehaus/woodstox/stax2-api/4.2.1/stax2-api-4.2.1.jar" \
  "$JARS_DIR/stax2-api-4.2.1.jar"

check_and_download "https://repo1.maven.org/maven2/com/fasterxml/woodstox/woodstox-core/6.5.1/woodstox-core-6.5.1.jar" \
  "$JARS_DIR/woodstox-core-6.5.1.jar"

check_and_download "https://repo1.maven.org/maven2/org/abego/treelayout/org.abego.treelayout.core/1.0.3/org.abego.treelayout.core-1.0.3.jar" \
  "$JARS_DIR/org.abego.treelayout.core-1.0.3.jar"

check_and_download "https://repo1.maven.org/maven2/org/glassfish/javax.json/1.0.4/javax.json-1.0.4.jar" \
  "$JARS_DIR/javax.json-1.0.4.jar"

check_and_download "https://repo1.maven.org/maven2/com/ibm/icu/icu4j/69.1/icu4j-69.1.jar" \
  "$JARS_DIR/icu4j-69.1.jar"

check_and_download "https://repo1.maven.org/maven2/org/xerial/snappy/snappy-java/1.1.10.4/snappy-java-1.1.10.4.jar" \
  "$JARS_DIR/snappy-java-1.1.10.4.jar"

check_and_download "https://repo1.maven.org/maven2/commons-logging/commons-logging/1.2/commons-logging-1.2.jar" \
  "$JARS_DIR/commons-logging-1.2.jar"

echo "✅ All Unity Catalog and Delta Lake dependencies downloaded!"
echo "📋 Total JARs in $JARS_DIR: $(ls -1 $JARS_DIR | wc -l)"
