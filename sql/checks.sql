-- Data quality checks (DQ-01, DQ-02, DQ-04 + sanity checks)
-- Run after loading data and creating views 01-07.
-- Every row should show failures = 0.

SELECT 'DQ-01' AS check_id, 'Games without exactly 2 team rows' AS description, COUNT(*) AS failures
FROM (
    SELECT game_id FROM team_games GROUP BY game_id HAVING COUNT(*) <> 2
) x

UNION ALL
SELECT 'DQ-01', 'Same player listed twice in one game', COUNT(*)
FROM (
    SELECT game_id, player_id FROM player_games GROUP BY game_id, player_id HAVING COUNT(*) > 1
) x

UNION ALL
SELECT 'DQ-01', 'Games without exactly one winner', COUNT(*)
FROM (
    SELECT game_id FROM team_game_base GROUP BY game_id HAVING SUM(is_win::int) <> 1
) x

UNION ALL
-- Neutral-site games have no home team, so is_home must be NULL for both teams
SELECT 'DQ-01', 'Games without one home and one away team (or both NULL)', COUNT(*)
FROM (
    SELECT game_id FROM team_game_base GROUP BY game_id
    HAVING NOT (COUNT(*) FILTER (WHERE is_home) = 1 AND COUNT(*) FILTER (WHERE NOT is_home) = 1)
       AND COUNT(is_home) > 0
) x

UNION ALL
SELECT 'DQ-02', 'Team PTS not equal to sum of player PTS', COUNT(*)
FROM (
    SELECT t.game_id, t.team_id
    FROM team_games AS t
    JOIN player_games AS p
      ON p.game_id = t.game_id
     AND p.team_id = t.team_id
    GROUP BY t.game_id, t.team_id, t.pts
    HAVING t.pts <> SUM(p.pts)
) x

UNION ALL
SELECT 'DQ-04', 'Team % KPIs outside 0-1', COUNT(*)
FROM team_season_kpis
WHERE win_pct NOT BETWEEN 0 AND 1
   OR efg_pct NOT BETWEEN 0 AND 1
   OR tov_pct NOT BETWEEN 0 AND 1
   OR orb_pct NOT BETWEEN 0 AND 1
   OR expected_win_pct NOT BETWEEN 0 AND 1

UNION ALL
-- TS% and eFG% can go up to 1.5 for a player who only makes 3s, so the limit is 1.5 here
SELECT 'DQ-04', 'Player KPIs out of range', COUNT(*)
FROM player_season_kpis
WHERE ts_pct NOT BETWEEN 0 AND 1.5
   OR efg_pct NOT BETWEEN 0 AND 1.5
   OR usg_pct NOT BETWEEN 0 AND 100

UNION ALL
SELECT 'Sanity', 'Number of teams is not 30', CASE WHEN COUNT(*) = 30 THEN 0 ELSE 1 END
FROM team_season_kpis

UNION ALL
SELECT 'Sanity', 'Teams that did not play 82 games', COUNT(*)
FROM team_season_kpis
WHERE games <> 82

UNION ALL
SELECT 'Sanity', 'Negative rest days', COUNT(*)
FROM team_game_base
WHERE rest_days < 0

UNION ALL
SELECT 'Sanity', 'Team pace outside 90-110', COUNT(*)
FROM team_season_kpis
WHERE pace NOT BETWEEN 90 AND 110;