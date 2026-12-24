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
        cur.execute("DELETE FROM factory_configurations WHERE frame_size_id IN (SELECT fs.id FROM frame_sizes fs "
                    "JOIN frames f ON f.id = fs.frame_id JOIN brands b ON b.id = f.brand_id WHERE b.name = %s)", (NAME,))
        cur.execute("DELETE FROM cockpits WHERE model = 'Webtest Cockpit'")
        cur.execute("DELETE FROM frames WHERE brand_id IN (SELECT id FROM brands WHERE name = %s)", (NAME,))
        cur.execute("DELETE FROM brands WHERE name = %s", (NAME,))
    conn.commit()


def use_defaults(conn):
    """Make the made-up bike lack its spacer information, and give it a one-piece cockpit with no
    angle and no height, so the default rules and the needs-measuring rule come into play."""
    with conn.cursor() as cur:
        cur.execute("SELECT id FROM brands WHERE name = %s", (NAME,))
        brand_id = cur.fetchone()[0]
        cur.execute("""UPDATE frame_sizes SET max_spacer_height_mm = NULL, stock_spacer_mm = NULL
                       WHERE frame_id IN (SELECT id FROM frames WHERE brand_id = %s)""", (brand_id,))
        cur.execute("""INSERT INTO cockpits (brand_id, model, length_mm) SELECT %s, 'Webtest Cockpit', l
                       FROM unnest(ARRAY[90.0, 100.0, 110.0, 120.0]) AS l RETURNING id""", (brand_id,))
        ids = [r[0] for r in cur.fetchall()]
        cur.execute("""UPDATE factory_configurations SET stem_id = NULL, handlebar_id = NULL, cockpit_id = %s
                       WHERE frame_size_id IN (SELECT fs.id FROM frame_sizes fs JOIN frames f ON f.id = fs.frame_id
                                               WHERE f.brand_id = %s)""", (ids[1], brand_id))
    conn.commit()
