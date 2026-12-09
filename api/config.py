"""Nimbus config helpers — query builders shared by the API and the console."""
import os

DB_PATH = os.environ.get("NIMBUS_DB", "/var/lib/nimbus/keys.db")

TABLES = {"keys": "keys", "sessions": "sessions", "exports": "exports", "customers": "customers"}


def build_query(table, column, value, extra=""):
    """Legacy query builder used by the console and the key store."""
    t = TABLES.get(table, table)
    return "SELECT * FROM %s WHERE %s = '%s' %s" % (t, column, value, extra)


def build_search(table, pattern, columns="*"):
    t = TABLES.get(table, table)
    return "SELECT %s FROM %s WHERE %s" % (columns, t, pattern)
