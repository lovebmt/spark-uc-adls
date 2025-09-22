
# 🚀 Unity Catalog Credential Vending Test
import os
from pyspark.sql import SparkSession

print("🔧 Creating Spark session with UC credential vending...")
print("📦 Using pre-downloaded JARs (no download needed)...")

# Tạo Spark session với UC credential vending sử dụng local JARs
spark = SparkSession.builder \
    .appName("UC-CredentialVending-Test") \
    .config("spark.jars", "/opt/spark/jars/*.jar") \
    .config("spark.sql.extensions", "io.delta.sql.DeltaSparkSessionExtension") \
    .config("spark.sql.catalog.spark_catalog", "org.apache.spark.sql.delta.catalog.DeltaCatalog") \
    .config("spark.sql.catalog.dev", "io.unitycatalog.spark.UCSingleCatalog") \
    .config("spark.sql.catalog.dev.uri", "https://adb-3891337712071606.6.azuredatabricks.net/api/2.1/unity-catalog") \
    .config("spark.sql.catalog.dev.token", os.getenv("DATABRICKS_PAT")) \
    .config("spark.sql.defaultCatalog", "dev") \
    .getOrCreate()

# Giảm Spark logging để chỉ hiển thị Python prints
spark.sparkContext.setLogLevel("ERROR")

print("✅ Spark session created successfully!")

# Test 1: List catalogs
print("\n🔍 Test 1: Listing catalogs...")
try:
    catalogs = spark.sql("SHOW CATALOGS").collect()
    print(f"✅ Found {len(catalogs)} catalogs:")
    for catalog in catalogs:
        print(f"   📁 {catalog[0]}")
except Exception as e:
    print(f"❌ Error listing catalogs: {e}")

# Test 2: List schemas trong dev catalog
print("\n🔍 Test 2: Listing schemas in dev catalog...")
try:
    schemas = spark.sql("SHOW SCHEMAS IN dev").collect()
    print(f"✅ Found {len(schemas)} schemas in dev:")
    for schema in schemas:
        print(f"   📂 {schema[0]}")
except Exception as e:
    print(f"❌ Error listing schemas: {e}")

# Test 3: List tables trong dev.raw schema
print("\n🔍 Test 3: Listing tables in dev.raw...")
try:
    tables = spark.sql("SHOW TABLES IN dev.raw").collect()
    print(f"✅ Found {len(tables)} tables in dev.raw:")
    for table in tables:
        print(f"   📋 {table[1]}")  # table[1] is table name
except Exception as e:
    print(f"❌ Error listing tables: {e}")

# Test 4: Truy vấn bảng transactions với UC credential vending
print("\n🔍 Test 4: Querying dev.raw.transactions (UC will vend credentials)...")
try:
    df = spark.sql("SELECT * FROM dev.raw.transactions LIMIT 5")
    print("✅ Query executed successfully!")
    print(f"📊 Schema: {df.schema}")
    print("📋 Sample data:")
    df.show(truncate=False)
    print(f"🔢 Total rows: {spark.sql('SELECT COUNT(*) FROM dev.raw.transactions').collect()[0][0]}")
except Exception as e:
    print(f"❌ Error querying table: {e}")
    print("🔍 This might indicate UC credential vending issue or permission problem")

# Test 5: Describe table
print("\n🔍 Test 5: Describing table structure...")
try:
    desc = spark.sql("DESCRIBE EXTENDED dev.raw.transactions").collect()
    print("✅ Table description:")
    for row in desc:
        if row[0] and row[1]:  # Only show non-empty rows
            print(f"   {row[0]}: {row[1]}")
except Exception as e:
    print(f"❌ Error describing table: {e}")

print("\n🎯 TEST SUMMARY:")
print("================")
print("✅ Nếu tất cả tests pass → UC credential vending hoạt động!")
print("❌ Nếu có lỗi → Cần check Databricks PAT permission hoặc UC config")

spark.stop()
