import sqlite3
con = sqlite3.connect('agriai.db')
for table in ['prediction_history','severity_history','scheme_queries','market_queries','fertilizer_queries','chat_history']:
    rows = con.execute(f"SELECT * FROM {table}").fetchall()
    print(table, '->', len(rows), 'row(s)')
    for r in rows:
        print('  ', r)
