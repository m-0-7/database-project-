import os, pyodbc
from dotenv import load_dotenv
load_dotenv()
def get_connection():
    return pyodbc.connect(f"DRIVER={{{os.getenv('DB_DRIVER','ODBC Driver 17 for SQL Server')}}};SERVER={os.getenv('DB_SERVER',r'localhost\SQLEXPRESS')};DATABASE={os.getenv('DB_NAME','PerformanceGarageDB')};Trusted_Connection=yes;TrustServerCertificate=yes;")
