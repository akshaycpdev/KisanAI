import sqlite3
con = sqlite3.connect('agriai.db')
tables = con.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()
print(tables)
