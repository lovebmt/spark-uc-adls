#!/usr/bin/env python3
"""
Test Unity Catalog API directly for schema and table operations
"""
import requests
import json
import os

def load_env_from_file():
    """Load environment variables from .env file if it exists"""
    env_file = '.env'
    if os.path.exists(env_file):
        with open(env_file, 'r') as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith('#') and '=' in line:
                    key, value = line.split('=', 1)
                    os.environ[key.strip()] = value.strip()

def test_unity_catalog_api():
    """Test Unity Catalog API endpoints directly"""
    
    # Load environment variables from .env file
    load_env_from_file()
    
    # Get configuration from environment variables
    pat_token = os.getenv('DATABRICKS_PAT')
    if not pat_token:
        print("❌ ERROR: DATABRICKS_PAT environment variable is not set")
        return
    
    # Get Unity Catalog API base URL from environment or use default
    base_url = os.getenv('DATABRICKS_UC_API_URL', 
                        "https://adb-3891337712071606.6.azuredatabricks.net/api/2.1/unity-catalog")
    
    # Get catalog name from environment or use default
    catalog_name = os.getenv('DATABRICKS_CATALOG', 'dev')
    schema_name = os.getenv('DATABRICKS_SCHEMA', 'raw')
    table_name = os.getenv('DATABRICKS_TABLE', 'transactions')
    
    headers = {
        'Authorization': f'Bearer {pat_token}',
        'Content-Type': 'application/json'
    }
    
    print("🔍 Testing Unity Catalog API directly...")
    print("=" * 60)
    print(f"📍 Base URL: {base_url}")
    print(f"📚 Catalog: {catalog_name}")
    print(f"🗂️  Schema: {schema_name}")
    print(f"📋 Table: {table_name}")
    print("=" * 60)
    
    try:
        # Test 1: List catalogs
        print("\n📚 Listing Catalogs:")
        response = requests.get(f"{base_url}/catalogs", headers=headers)
        if response.status_code == 200:
            catalogs = response.json()
            print("✅ Success!")
            for catalog in catalogs.get('catalogs', []):
                print(f"  - {catalog.get('name', 'Unknown')}")
        else:
            print(f"❌ Failed: {response.status_code} - {response.text}")
            
        # Test 2: List schemas in catalog
        print(f"\n🗂️  Listing Schemas in '{catalog_name}' catalog:")
        response = requests.get(f"{base_url}/schemas", headers=headers, params={'catalog_name': catalog_name})
        if response.status_code == 200:
            schemas = response.json()
            print("✅ Success!")
            for schema in schemas.get('schemas', []):
                print(f"  - {schema.get('name', 'Unknown')}")
        else:
            print(f"❌ Failed: {response.status_code} - {response.text}")
            
        # Test 3: List tables in schema
        print(f"\n📋 Listing Tables in '{catalog_name}.{schema_name}' schema:")
        response = requests.get(f"{base_url}/tables", headers=headers, params={
            'catalog_name': catalog_name,
            'schema_name': schema_name
        })
        if response.status_code == 200:
            tables = response.json()
            print("✅ Success!")
            for table in tables.get('tables', []):
                table_name = table.get('name', 'Unknown')
                table_type = table.get('table_type', 'Unknown')
                print(f"  - {table_name} (type: {table_type})")
        else:
            print(f"❌ Failed: {response.status_code} - {response.text}")
            
        # Test 4: Get table info for specific table
        full_table_name = f"{catalog_name}.{schema_name}.{table_name}"
        print(f"\n📊 Getting Table Info for '{full_table_name}':")
        response = requests.get(f"{base_url}/tables/{full_table_name}", headers=headers)
        if response.status_code == 200:
            table_info = response.json()
            print("✅ Success!")
            print(f"  Name: {table_info.get('name', 'Unknown')}")
            print(f"  Type: {table_info.get('table_type', 'Unknown')}")
            print(f"  Storage Location: {table_info.get('storage_location', 'Unknown')}")
            
            # List columns
            columns = table_info.get('columns', [])
            if columns:
                print("  Columns:")
                for col in columns:
                    col_name = col.get('name', 'Unknown')
                    col_type = col.get('type_name', 'Unknown')
                    print(f"    - {col_name}: {col_type}")
        else:
            print(f"❌ Failed: {response.status_code} - {response.text}")
            
    except Exception as e:
        print(f"❌ Error: {str(e)}")
    
    print("\n" + "=" * 60)
    print("🎯 Unity Catalog API test completed!")

if __name__ == "__main__":
    test_unity_catalog_api()
