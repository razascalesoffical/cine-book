# CineBook - Movie Ticket Booking System
DBMS Lab Project by Ali Raza (9864)

**Stack:** Oracle 11g, Python Flask, HTML/CSS

## Features
- Seat selection with double booking protection
- Ticket booking and cancellation
- Admin panel with revenue report

## Database
Tables: customers, movies, screens, shows, bookings, booking_seats
Also: sequences, a view, a trigger and a stored procedure.

## Run
1. Create an Oracle user, then run `schema.sql` and `movies.sql`
2. `pip install flask "oracledb>=3.4,<4"`
3. `python app.py`, open http://127.0.0.1:5000

Posters: This product uses the TMDB API but is not endorsed or certified by TMDB.