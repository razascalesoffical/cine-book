# CineBook - Movie Ticket Booking System
DBMS Lab Project by Ali Raza

**Stack:** Oracle 11g, Python Flask, HTML, CSS

## Features
- Now Showing page with posters
- Seat selection with double booking protection
- Booking, ticket and cancellation
- Admin panel: add shows, revenue report

## Database
Tables: customers, movies, screens, shows, bookings, booking_seats.
Also uses sequences, a view, a trigger and a stored procedure.

## Setup
1. Create an Oracle user `movie` / `movie123`
2. Run `schema.sql`, then `movies.sql`
3. Set poster names (query at the end of `schema.sql`)
4. `pip install flask "oracledb>=3.4,<4"`
5. Check the Oracle path in `db.py`
6. `python posters.py` (needs a free TMDB API key)
7. `python app.py` and open http://127.0.0.1:5000

This product uses the TMDB API but is not endorsed or certified by TMDB.
