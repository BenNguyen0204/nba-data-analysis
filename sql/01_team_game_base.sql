-- Possessions, Rest Days, B2B flag

DROP VIEW IF EXISTS team_game_base CASCADE;

CREATE VIEW team_game_base AS
SELECT
    t.game_id,
    t.game_date::date AS game_date,
    t.team_abbreviation AS team,
    o.team_abbreviation AS opp,
    -- Neutral site: neither team has "vs." -> NULL
    CASE WHEN t.matchup LIKE '%vs.%' THEN true
         WHEN o.matchup LIKE '%vs.%' THEN false END AS is_home,
    t.wl = 'W' AS is_win,

    --Days of rest since last game (0 = back-to-backk, NULL = first game)
    t.game_date::date
        - LAG(t.game_date::date) OVER  (PARTITION BY t.team_id ORDER BY t.game_date)
        - 1 AS rest_days,

    -- Stats needed for KPIs
    t.min,
    t.pts,
    o.pts AS opp_pts,
    t.fgm, 
    t.fga,
    t.fg3m,
    t.fta,
    t.oreb,
    t.tov,
    o.dreb AS opp_dreb,

    -- Possessions (Basketball-Reference formula): average of both teams
    -- FGA + 0.4*FTA - 1.07 * ORB% * (FGA - FGM) + TOV, where ORB% = ORB / (ORB + Opp DRB)
    0.5 * (
        (t.fga + 0.4 * t.fta - 1.07 * (t.oreb::numeric / NULLIF(t.oreb + o.dreb, 0)) * (t.fga - t.fgm) + t.tov)
      + (o.fga + 0.4 * o.fta - 1.07 * (o.oreb::numeric / NULLIF(o.oreb + t.dreb, 0)) * (o.fga - o.fgm) + o.tov)
    ) AS poss

FROM team_games AS t
JOIN team_games AS o
ON o.game_id = t.game_id
AND o.team_id <> t.team_id;