SET DEFINE OFF
DECLARE
  v_s1 screens.screen_id%TYPE;
  v_s2 screens.screen_id%TYPE;
  n PLS_INTEGER := 0;
  PROCEDURE add_movie(p_title VARCHAR2, p_genre VARCHAR2, p_min NUMBER,
                      p_color VARCHAR2, p_price NUMBER DEFAULT 500) IS
    v_count NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM movies WHERE title = p_title;
    IF v_count = 0 THEN
      INSERT INTO movies (movie_id, title, genre, duration_min, theme_color)
      VALUES (seq_movie.NEXTVAL, p_title, p_genre, p_min, p_color);
      INSERT INTO shows (show_id, movie_id, screen_id, show_time, price)
      VALUES (seq_show.NEXTVAL, seq_movie.CURRVAL,
              CASE MOD(n,2) WHEN 0 THEN v_s1 ELSE v_s2 END,
              TRUNC(SYSDATE) + 5 + TRUNC(n/8) + (12 + 3*MOD(TRUNC(n/2),4))/24,
              p_price);
      n := n + 1;
    END IF;
  END;
BEGIN
  SELECT screen_id INTO v_s1 FROM screens WHERE screen_name = 'Screen 1';
  SELECT screen_id INTO v_s2 FROM screens WHERE screen_name = 'Screen 2';
  -- Trending
  add_movie('Avengers: Doomsday','Superhero',165,'#1f9d55',800);
  add_movie('Dune: Part Three','Sci-Fi',160,'#d98e2b',800);
  add_movie('Spider-Man: Brand New Day','Superhero',140,'#d62828',800);
  add_movie('Jumanji: Open World','Adventure',120,'#2f9e44',700);
  add_movie('The Hunger Games: Sunrise on the Reaping','Action',137,'#e0a100',700);
  -- Marvel
  add_movie('Iron Man','Superhero',126,'#c1121f');
  add_movie('The Incredible Hulk','Superhero',112,'#4c9a2a');
  add_movie('Iron Man 2','Superhero',124,'#c1121f');
  add_movie('Thor','Superhero',115,'#3a86ff');
  add_movie('Captain America: The First Avenger','Superhero',124,'#1d4ed8');
  add_movie('The Avengers','Superhero',143,'#2563eb');
  add_movie('Iron Man 3','Superhero',130,'#c1121f');
  add_movie('Thor: The Dark World','Superhero',112,'#64748b');
  add_movie('Captain America: The Winter Soldier','Superhero',136,'#3b6ea5');
  add_movie('Guardians of the Galaxy','Superhero',121,'#9333ea');
  add_movie('Avengers: Age of Ultron','Superhero',141,'#dc2626');
  add_movie('Ant-Man','Superhero',117,'#b91c1c');
  add_movie('Captain America: Civil War','Superhero',147,'#1e40af');
  add_movie('Doctor Strange','Superhero',115,'#ea580c');
  add_movie('Guardians of the Galaxy Vol. 2','Superhero',136,'#db2777');
  add_movie('Spider-Man: Homecoming','Superhero',133,'#e11d48');
  add_movie('Thor: Ragnarok','Superhero',130,'#06b6d4');
  add_movie('Black Panther','Superhero',134,'#7c3aed');
  add_movie('Avengers: Infinity War','Superhero',149,'#8b5cf6');
  add_movie('Ant-Man and the Wasp','Superhero',118,'#eab308');
  add_movie('Captain Marvel','Superhero',123,'#f59e0b');
  add_movie('Avengers: Endgame','Superhero',181,'#6d28d9');
  add_movie('Spider-Man: Far From Home','Superhero',129,'#ef4444');
  add_movie('Black Widow','Superhero',134,'#991b1b');
  add_movie('Shang-Chi','Superhero',132,'#d97706');
  add_movie('Eternals','Superhero',156,'#ca8a04');
  add_movie('Spider-Man: No Way Home','Superhero',148,'#be123c');
  add_movie('Doctor Strange in the Multiverse of Madness','Superhero',126,'#a21caf');
  add_movie('Thor: Love and Thunder','Superhero',119,'#ec4899');
  add_movie('Black Panther: Wakanda Forever','Superhero',161,'#0891b2');
  add_movie('Ant-Man and the Wasp: Quantumania','Superhero',124,'#c026d3');
  add_movie('Guardians of the Galaxy Vol. 3','Superhero',150,'#ea580c');
  add_movie('The Marvels','Superhero',105,'#6366f1');
  add_movie('Deadpool & Wolverine','Superhero',128,'#facc15');
  add_movie('Captain America: Brave New World','Superhero',118,'#b91c1c');
  add_movie('Thunderbolts','Superhero',127,'#94a3b8');
  add_movie('The Fantastic Four: First Steps','Superhero',115,'#38bdf8');
  COMMIT;
END;
/
UPDATE movies SET theme_color = '#f5c451' WHERE theme_color IS NULL;
COMMIT;