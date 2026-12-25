-- Movie Ticket Booking System | Ali Raza (9864) | DBMS Lab
-- Run as the project user. Then run movies.sql, then the poster UPDATE at the end of this file.

-- Clean old objects (errors here on the first run are normal)
DROP VIEW v_booking_details;
DROP TABLE booking_seats CASCADE CONSTRAINTS;
DROP TABLE bookings CASCADE CONSTRAINTS;
DROP TABLE shows CASCADE CONSTRAINTS;
DROP TABLE screens CASCADE CONSTRAINTS;
DROP TABLE movies CASCADE CONSTRAINTS;
DROP TABLE customers CASCADE CONSTRAINTS;
DROP SEQUENCE seq_customer;
DROP SEQUENCE seq_movie;
DROP SEQUENCE seq_screen;
DROP SEQUENCE seq_show;
DROP SEQUENCE seq_booking;

CREATE TABLE customers (
    customer_id NUMBER PRIMARY KEY,
    full_name   VARCHAR2(60) NOT NULL,
    phone       VARCHAR2(15) NOT NULL UNIQUE
);

CREATE TABLE movies (
    movie_id     NUMBER PRIMARY KEY,
    title        VARCHAR2(100) NOT NULL,
    genre        VARCHAR2(30),
    duration_min NUMBER(3) NOT NULL CHECK (duration_min > 0),
    theme_color  VARCHAR2(7),
    poster       VARCHAR2(60)
);

CREATE TABLE screens (
    screen_id     NUMBER PRIMARY KEY,
    screen_name   VARCHAR2(30) NOT NULL UNIQUE,
    total_rows    NUMBER(2) NOT NULL CHECK (total_rows BETWEEN 1 AND 26),
    seats_per_row NUMBER(2) NOT NULL CHECK (seats_per_row BETWEEN 1 AND 20)
);

CREATE TABLE shows (
    show_id   NUMBER PRIMARY KEY,
    movie_id  NUMBER NOT NULL REFERENCES movies(movie_id),
    screen_id NUMBER NOT NULL REFERENCES screens(screen_id),
    show_time DATE NOT NULL,
    price     NUMBER(8,2) NOT NULL CHECK (price > 0),
    CONSTRAINT uq_screen_time UNIQUE (screen_id, show_time)
);

CREATE TABLE bookings (
    booking_id   NUMBER PRIMARY KEY,
    customer_id  NUMBER NOT NULL REFERENCES customers(customer_id),
    show_id      NUMBER NOT NULL REFERENCES shows(show_id),
    booked_on    DATE DEFAULT SYSDATE NOT NULL,
    total_amount NUMBER(10,2) NOT NULL,
    status       VARCHAR2(10) DEFAULT 'CONFIRMED' NOT NULL
                 CHECK (status IN ('CONFIRMED','CANCELLED'))
);

CREATE TABLE booking_seats (
    booking_id NUMBER NOT NULL REFERENCES bookings(booking_id),
    show_id    NUMBER NOT NULL REFERENCES shows(show_id),
    seat_no    VARCHAR2(4) NOT NULL,
    PRIMARY KEY (booking_id, seat_no),
    CONSTRAINT uq_show_seat UNIQUE (show_id, seat_no)
);

CREATE SEQUENCE seq_customer;
CREATE SEQUENCE seq_movie;
CREATE SEQUENCE seq_screen;
CREATE SEQUENCE seq_show;
CREATE SEQUENCE seq_booking START WITH 1001;

CREATE VIEW v_booking_details AS
SELECT b.booking_id, c.full_name, c.phone, m.title, sc.screen_name,
       s.show_time, b.total_amount, b.status
FROM bookings b
JOIN customers c ON c.customer_id = b.customer_id
JOIN shows s     ON s.show_id = b.show_id
JOIN movies m    ON m.movie_id = s.movie_id
JOIN screens sc  ON sc.screen_id = s.screen_id;

-- Trigger: block booking once a show has started
CREATE OR REPLACE TRIGGER trg_no_past_booking
BEFORE INSERT ON bookings
FOR EACH ROW
DECLARE
    v_time DATE;
BEGIN
    SELECT show_time INTO v_time FROM shows WHERE show_id = :NEW.show_id;
    IF v_time <= SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20001, 'Show has already started');
    END IF;
END;
/

-- Procedure: cancel a booking and free its seats
CREATE OR REPLACE PROCEDURE cancel_booking(p_id IN NUMBER, p_phone IN VARCHAR2) AS
    v_count NUMBER;
BEGIN
    UPDATE bookings b SET status = 'CANCELLED'
    WHERE b.booking_id = p_id
      AND b.status = 'CONFIRMED'
      AND b.customer_id = (SELECT customer_id FROM customers WHERE phone = p_phone)
      AND EXISTS (SELECT 1 FROM shows s WHERE s.show_id = b.show_id AND s.show_time > SYSDATE);
    v_count := SQL%ROWCOUNT;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'No active upcoming booking found');
    END IF;
    DELETE FROM booking_seats WHERE booking_id = p_id;
END;
/

-- Sample data
INSERT INTO movies (movie_id, title, genre, duration_min) VALUES (seq_movie.NEXTVAL, 'Journey to Mars', 'Sci-Fi', 120);
INSERT INTO movies (movie_id, title, genre, duration_min) VALUES (seq_movie.NEXTVAL, 'The Mountain Rescue', 'Adventure', 105);
INSERT INTO movies (movie_id, title, genre, duration_min) VALUES (seq_movie.NEXTVAL, 'Ocean Secrets', 'Documentary', 90);
INSERT INTO screens VALUES (seq_screen.NEXTVAL, 'Screen 1', 6, 10);
INSERT INTO screens VALUES (seq_screen.NEXTVAL, 'Screen 2', 5, 8);
INSERT INTO shows
SELECT seq_show.NEXTVAL, m.movie_id, s.screen_id, TRUNC(SYSDATE)+3+15/24, 600
FROM movies m, screens s
WHERE m.title = 'Journey to Mars' AND s.screen_name = 'Screen 1';
INSERT INTO shows
SELECT seq_show.NEXTVAL, m.movie_id, s.screen_id, TRUNC(SYSDATE)+4+18/24, 500
FROM movies m, screens s
WHERE m.title = 'Ocean Secrets' AND s.screen_name = 'Screen 2';
COMMIT;

-- After movies.sql, run this to set poster file names:
-- UPDATE movies SET poster = LOWER(REGEXP_REPLACE(title, '[^A-Za-z0-9]+', '_')) || '.jpg'
-- WHERE poster IS NULL;
-- COMMIT;
