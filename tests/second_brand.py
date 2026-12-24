# File: tests/second_brand.py
# Purpose: Made-up second brand for the brand/model filter, in a test database only:
#          a copy of the Canyon Aeroad CFR frame (sizes and factory parts) filed under
#          the brand "Webtest Brand", model "Webtest Speed", family "Speed".

NAME = "Webtest Brand"


def _copy(cur, table, key_col, old_key, new_key):
    cur.execute("""SELECT column_name FROM information_schema.columns
                   WHERE table_name = %s AND column_name NOT IN ('id', %s) ORDER BY ordinal_position""", (table, key_col))
    cols = [r[0] for r in cur.fetchall()]
    names = ", ".join(cols)
    cur.execute(f"INSERT INTO {table} ({key_col}, {names}) SELECT %s, {names} FROM {table} WHERE {key_col} = %s",
                (new_key, old_key))


def add(conn):
    remove(conn)
    with conn.cursor() as cur:
        cur.execute("INSERT INTO brands (name) VALUES (%s) RETURNING id", (NAME,))
        brand_id = cur.fetchone()[0]
        cur.execute("SELECT id FROM frames WHERE model = 'Aeroad CFR'")
        old = cur.fetchone()[0]
        cur.execute("""INSERT INTO frames (brand_id, model, model_year, family, category, type)
                       SELECT %s, 'Webtest Speed', model_year, 'Speed', category, type FROM frames WHERE id = %s
                       RETURNING id""", (brand_id, old))
        new = cur.fetchone()[0]
        _copy(cur, "frame_sizes", "frame_id", old, new)
        cur.execute("SELECT o.id, n.id FROM frame_sizes o JOIN frame_sizes n ON n.size = o.size "
                    "WHERE o.frame_id = %s AND n.frame_id = %s", (old, new))
        for o, n in cur.fetchall():
            _copy(cur, "factory_configurations", "frame_size_id", o, n)
    conn.commit()


def remove(conn):
    with conn.cursor() as cur:
        cur.execute("DELETE FROM frames WHERE brand_id IN (SELECT id FROM brands WHERE name = %s)", (NAME,))
        cur.execute("DELETE FROM brands WHERE name = %s", (NAME,))
    conn.commit()
