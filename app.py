import secrets
from datetime import datetime
from functools import wraps

import oracledb
from flask import (Flask, abort, flash, redirect, render_template,
                   request, session, url_for)

from db import connect

app = Flask(__name__)
app.secret_key = secrets.token_hex(16)


def query(sql, **params):
    with connect() as con, con.cursor() as cur:
        cur.execute(sql, params)
        cols = [d[0].lower() for d in cur.description]
        return [dict(zip(cols, row)) for row in cur.fetchall()]


@app.before_request
def make_csrf():
    session.setdefault("csrf", secrets.token_hex(16))


def check_csrf():
    if request.form.get("csrf") != session.get("csrf"):
        abort(400)


def admin_only(view):
    @wraps(view)
    def wrapper(*args, **kwargs):
        if not session.get("admin"):
            return redirect(url_for("login"))
        return view(*args, **kwargs)
    return wrapper


@app.route("/")
def home():
    shows = query("""
        SELECT s.show_id, s.show_time, s.price, m.title, m.genre,
               m.duration_min, m.theme_color, m.poster, sc.screen_name
        FROM shows s
        JOIN movies m ON m.movie_id = s.movie_id
        JOIN screens sc ON sc.screen_id = s.screen_id
        WHERE s.show_time > SYSDATE
        ORDER BY s.show_time""")
    return render_template("home.html", shows=shows)


@app.route("/book/<int:show_id>", methods=["GET", "POST"])
def book(show_id):
    rows = query("""
        SELECT s.show_id, s.show_time, s.price, m.title,
               sc.screen_name, sc.total_rows, sc.seats_per_row
        FROM shows s
        JOIN movies m ON m.movie_id = s.movie_id
        JOIN screens sc ON sc.screen_id = s.screen_id
        WHERE s.show_id = :sid AND s.show_time > SYSDATE""", sid=show_id)
    if not rows:
        abort(404)
    show = rows[0]
    layout = [[f"{chr(65 + r)}{n}" for n in range(1, show["seats_per_row"] + 1)]
              for r in range(show["total_rows"])]

    if request.method == "POST":
        check_csrf()
        name = request.form.get("name", "").strip()
        phone = request.form.get("phone", "").strip()
        seats = sorted(set(request.form.getlist("seats")))
        valid = {seat for row in layout for seat in row}

        if not name or len(name) > 60 or not (phone.isdigit() and 10 <= len(phone) <= 15):
            flash("Enter a name and a 10-15 digit phone number.")
        elif not seats or not set(seats) <= valid:
            flash("Select at least one seat.")
        else:
            try:
                booking_id = save_booking(show, name, phone, seats)
                session["last_booking"] = booking_id
                return redirect(url_for("ticket", booking_id=booking_id))
            except oracledb.IntegrityError:
                flash("That seat was just booked. Pick another.")

    booked = {r["seat_no"] for r in query(
        "SELECT seat_no FROM booking_seats WHERE show_id = :sid", sid=show_id)}
    return render_template("book.html", show=show, layout=layout, booked=booked)


def save_booking(show, name, phone, seats):
    with connect() as con, con.cursor() as cur:
        try:
            cur.execute("SELECT customer_id FROM customers WHERE phone = :p", p=phone)
            found = cur.fetchone()
            if found:
                customer_id = found[0]
            else:
                new_id = cur.var(int)
                cur.execute("""INSERT INTO customers (customer_id, full_name, phone)
                               VALUES (seq_customer.NEXTVAL, :n, :p)
                               RETURNING customer_id INTO :new_id""",
                            n=name, p=phone, new_id=new_id)
                customer_id = new_id.getvalue()[0]

            bid = cur.var(int)
            cur.execute("""INSERT INTO bookings
                             (booking_id, customer_id, show_id, total_amount)
                           VALUES (seq_booking.NEXTVAL, :c, :s, :t)
                           RETURNING booking_id INTO :bid""",
                        c=customer_id, s=show["show_id"],
                        t=show["price"] * len(seats), bid=bid)
            booking_id = bid.getvalue()[0]

            cur.executemany(
                "INSERT INTO booking_seats (booking_id, show_id, seat_no) VALUES (:1, :2, :3)",
                [(booking_id, show["show_id"], seat) for seat in seats])
            con.commit()
            return booking_id
        except oracledb.Error:
            con.rollback()
            raise


@app.route("/ticket/<int:booking_id>")
def ticket(booking_id):
    if session.get("last_booking") != booking_id:
        abort(403)
    t = query("SELECT * FROM v_booking_details WHERE booking_id = :b", b=booking_id)[0]
    rows = query("SELECT seat_no FROM booking_seats WHERE booking_id = :b", b=booking_id)
    return render_template("ticket.html", t=t,
                           seats=", ".join(r["seat_no"] for r in rows))


@app.route("/cancel", methods=["GET", "POST"])
def cancel():
    if request.method == "POST":
        check_csrf()
        booking_id = request.form.get("booking_id", "")
        phone = request.form.get("phone", "").strip()
        try:
            with connect() as con, con.cursor() as cur:
                cur.callproc("cancel_booking", [int(booking_id), phone])
                con.commit()
            flash("Booking cancelled. Seats are free again.")
        except (ValueError, oracledb.DatabaseError):
            flash("No active booking matches that ID and phone.")
    return render_template("cancel.html")


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        check_csrf()
        if request.form.get("password") == "admin123":
            session["admin"] = True
            return redirect(url_for("admin"))
        flash("Wrong password.")
    return render_template("login.html")


@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("home"))


@app.route("/admin", methods=["GET", "POST"])
@admin_only
def admin():
    if request.method == "POST":
        check_csrf()
        f = request.form
        try:
            with connect() as con, con.cursor() as cur:
                cur.execute("""INSERT INTO shows (show_id, movie_id, screen_id, show_time, price)
                               VALUES (seq_show.NEXTVAL, :m, :s, :w, :p)""",
                            m=int(f["movie_id"]), s=int(f["screen_id"]),
                            w=datetime.strptime(f["show_time"], "%Y-%m-%dT%H:%M"),
                            p=float(f["price"]))
                con.commit()
            flash("Show added.")
        except (ValueError, KeyError, oracledb.DatabaseError) as e:
            flash(f"Could not save: {e}")
        return redirect(url_for("admin"))

    report = query("""
        SELECT m.title, COUNT(b.booking_id) AS bookings,
               SUM(b.total_amount) AS revenue
        FROM movies m
        JOIN shows s ON s.movie_id = m.movie_id
        JOIN bookings b ON b.show_id = s.show_id
        WHERE b.status = 'CONFIRMED'
        GROUP BY m.movie_id, m.title
        ORDER BY revenue DESC""")
    recent = query("""SELECT * FROM (SELECT * FROM v_booking_details
                      ORDER BY booking_id DESC) WHERE ROWNUM <= 10""")
    return render_template(
        "admin.html", report=report, recent=recent,
        movies=query("SELECT movie_id, title FROM movies ORDER BY title"),
        screens=query("SELECT screen_id, screen_name FROM screens ORDER BY screen_name"))


if __name__ == "__main__":
    app.run(debug=True)