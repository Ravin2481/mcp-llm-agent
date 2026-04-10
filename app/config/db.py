# app/config/db.py

import psycopg2

def get_connection():
    return psycopg2.connect(
        dbname="local_supabase",
        user="postgres",
        password="102030",
        host="localhost",
        port="5432"
    )