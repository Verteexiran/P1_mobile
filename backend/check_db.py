import sqlite3

conn = sqlite3.connect('testp1.db')
print(conn.execute('SELECT * FROM sqlite_master').fetchall())