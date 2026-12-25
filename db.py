import oracledb

oracledb.init_oracle_client(
    lib_dir=r"C:\oraclexe\app\oracle\product\11.2.0\server\bin")

def connect():
    return oracledb.connect(user="movie", password="movie123",
                            dsn="localhost:1521/XE")

if __name__ == "__main__":
    with connect() as con, con.cursor() as cur:
        cur.execute("SELECT title FROM movies")
        for row in cur:
            print(row[0])