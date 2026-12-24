# File: bikefit/db.py
# Purpose: Connect to the PostgreSQL database.

import os

import psycopg
from dotenv import load_dotenv

load_dotenv()


def get_connection():
    return psycopg.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=os.getenv("DB_PORT", "5433"),
        dbname=os.getenv("DB_NAME", "bike_fit"),
        user=os.getenv("DB_USER", "bike_fit"),
        password=os.getenv("DB_PASSWORD", "bike_fit_dev"),
    )

DB_DOWN_MESSAGE = ("Can't reach the database. Start it with `docker compose up -d` "
                   "(Docker Desktop must be running), wait a few seconds, then try again.")


def check_connection():
    """None if the database answers, otherwise a short plain message."""
    try:
        get_connection().close()
    except psycopg.OperationalError:
        return DB_DOWN_MESSAGE
    return None
