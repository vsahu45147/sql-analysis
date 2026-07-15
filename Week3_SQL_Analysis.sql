-- ============================================================================
-- Week 3 — SQL Analysis
-- Dataset : IPL matches (2008-2026), cleaned in Week 1 / explored in Week 2
-- Engine  : SQLite (ipl.db, built by build_db.py from matches_for_sql.csv,
--           teams_data.csv, players-data-updated.csv)
--
-- Schema
--   matches(match_id, season_id, city, match_date, match_number, season,
--           venue, toss_winner, team1, team2, toss_decision, match_winner,
--           win_by_runs, win_by_wickets, result, player_of_match)
--           -- toss_winner / team1 / team2 / match_winner are team_id FKs -> teams
--           -- player_of_match is a player_id FK -> players
--   teams(team_id, team_name)
--   players(player_id, player_name, bat_style, bowl_style, field_pos, player_full_name)
--
-- Every query below states the question it answers and, where it repeats a
-- Week 2 pandas finding, notes what result to check it against.
--
-- DATA-QUALITY FIX (found while writing these queries, applied in build_db.py):
-- 9 matches marked result = 'no result' still had a match_winner value in the
-- raw data -- a logical contradiction, since a rained-off match with no play
-- can't also have a winner. This was nulled out before loading. It had
-- silently inflated a few teams' win totals by 1-2 wins in the Week 2 pandas
-- chart. Genuine winners from tied matches (decided by Super Over) were kept.
-- ============================================================================


-- ----------------------------------------------------------------------------
-- Q1. How many matches were played each season?
-- (GROUP BY)  Verify against Week 2, Chart 1 "Matches per Season".
-- ----------------------------------------------------------------------------
SELECT
    season_id,
    season,
    COUNT(*) AS matches_played
FROM matches
GROUP BY season_id, season
ORDER BY season_id;


-- ----------------------------------------------------------------------------
-- Q2. Which teams have won the most matches overall?
-- (JOIN + GROUP BY + ORDER BY)  Verify against Week 2, Chart 2 "Wins by Team".
-- ----------------------------------------------------------------------------
SELECT
    t.team_name,
    COUNT(*) AS total_wins
FROM matches m
JOIN teams t ON t.team_id = m.match_winner
GROUP BY t.team_name
ORDER BY total_wins DESC
LIMIT 10;


-- ----------------------------------------------------------------------------
-- Q3. Overall, how often does winning the toss also mean winning the match?
-- (Aggregation with CASE)  Verify against Week 2, Chart 3 (~51-52%).
-- ----------------------------------------------------------------------------
SELECT
    SUM(CASE WHEN toss_winner = match_winner THEN 1 ELSE 0 END) AS toss_and_match_winner,
    COUNT(*) AS total_matches,
    ROUND(100.0 * SUM(CASE WHEN toss_winner = match_winner THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS toss_win_rate_pct
FROM matches
WHERE result = 'win';   -- exclude ties / no-result matches, which have no match_winner


-- ----------------------------------------------------------------------------
-- Q4. Has the toss decision (bat vs field first) shifted over the seasons?
-- (GROUP BY + CASE aggregation)  Verify against Week 2, Chart 4
-- (should show a jump toward "field" from ~2016 onward).
-- ----------------------------------------------------------------------------
SELECT
    season_id,
    season,
    ROUND(100.0 * SUM(CASE WHEN toss_decision = 'field' THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS pct_chose_to_field,
    ROUND(100.0 * SUM(CASE WHEN toss_decision = 'bat' THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS pct_chose_to_bat
FROM matches
GROUP BY season_id, season
ORDER BY season_id;


-- ----------------------------------------------------------------------------
-- Q5. For teams with at least 5 wins batting first, what's their average, min, and max winning margin (in runs)?
-- (JOIN + GROUP BY + HAVING subquery)  Cross-checks the runs histogram in Week 2, Chart 5, broken down by team.
-- ----------------------------------------------------------------------------
SELECT
    t.team_name,
    COUNT(*)                AS wins_batting_first,
    ROUND(AVG(m.win_by_runs), 1) AS avg_margin_runs,
    MIN(m.win_by_runs)      AS min_margin_runs,
    MAX(m.win_by_runs)      AS max_margin_runs
FROM matches m
JOIN teams t ON t.team_id = m.match_winner
WHERE m.win_by_runs IS NOT NULL
GROUP BY t.team_name
HAVING COUNT(*) >= (SELECT 5)          -- subquery: minimum sample-size threshold
ORDER BY avg_margin_runs DESC;


-- ----------------------------------------------------------------------------
-- Q6. Who are the top 10 Player-of-the-Match award winners?
-- (JOIN)  Verify against Week 2, Chart 7.
-- ----------------------------------------------------------------------------
SELECT
    p.player_name,
    COUNT(*) AS potm_awards
FROM matches m
JOIN players p ON p.player_id = m.player_of_match
GROUP BY p.player_name
ORDER BY potm_awards DESC
LIMIT 10;


-- ----------------------------------------------------------------------------
-- Q7. Which venue has hosted the most matches, and which teams have played there most often?
-- (Subquery to find the busiest venue, then JOIN + GROUP BY to break it down)
-- Verify against Week 2, Chart 6 (busiest venue should match the #1 bar).
-- ----------------------------------------------------------------------------
SELECT
    t.team_name,
    COUNT(*) AS matches_at_venue
FROM matches m
JOIN teams t ON t.team_id = m.team1 OR t.team_id = m.team2
WHERE m.venue = (
    -- subquery: find the single venue with the most matches played
    SELECT venue
    FROM matches
    GROUP BY venue
    ORDER BY COUNT(*) DESC
    LIMIT 1
)
GROUP BY t.team_name
ORDER BY matches_at_venue DESC;


-- ----------------------------------------------------------------------------
-- Q8. What is each team's overall win rate (wins / total matches played)?
-- (Subquery for total matches played + JOIN + GROUP BY)
-- A team "plays" a match if it appears as team1 OR team2.
-- ----------------------------------------------------------------------------
SELECT
    t.team_name,
    played.total_played,
    IFNULL(wins.total_wins, 0) AS total_wins,
    ROUND(100.0 * IFNULL(wins.total_wins, 0) / played.total_played, 1) AS win_rate_pct
FROM teams t
JOIN (
    -- subquery: how many matches each team appeared in, home or away
    SELECT team_id, COUNT(*) AS total_played
    FROM (
        SELECT team1 AS team_id FROM matches
        UNION ALL
        SELECT team2 AS team_id FROM matches
    )
    GROUP BY team_id
) played ON played.team_id = t.team_id
LEFT JOIN (
    -- match_winner is populated for both 'win' and 'tie' (Super Over) results;
    -- it's been nulled for 'no result' matches during DB load, so
    -- "match_winner IS NOT NULL" alone correctly captures every genuine win
    SELECT match_winner AS team_id, COUNT(*) AS total_wins
    FROM matches
    WHERE match_winner IS NOT NULL
    GROUP BY match_winner
) wins ON wins.team_id = t.team_id
ORDER BY win_rate_pct DESC;


-- ----------------------------------------------------------------------------
-- Q9. Which season had the tightest (lowest average) winning margin in runs?
-- (GROUP BY + ORDER BY)  A "closest games" companion to Week 2, Chart 5.
-- ----------------------------------------------------------------------------
SELECT
    season_id,
    season,
    ROUND(AVG(win_by_runs), 1) AS avg_margin_runs,
    COUNT(*) AS wins_by_runs_count
FROM matches
WHERE win_by_runs IS NOT NULL
GROUP BY season_id, season
ORDER BY avg_margin_runs ASC
LIMIT 5;


-- ----------------------------------------------------------------------------
-- Q10. Which head-to-head team pairings have played each other most often, and who leads the matchup?
-- (Self-referencing JOINs to teams + GROUP BY on a normalized pair)
-- ----------------------------------------------------------------------------
SELECT
    CASE WHEN t1.team_name < t2.team_name THEN t1.team_name ELSE t2.team_name END AS team_a,
    CASE WHEN t1.team_name < t2.team_name THEN t2.team_name ELSE t1.team_name END AS team_b,
    COUNT(*) AS matches_played,
    SUM(CASE WHEN tw.team_name = CASE WHEN t1.team_name < t2.team_name THEN t1.team_name ELSE t2.team_name END
             THEN 1 ELSE 0 END) AS team_a_wins,
    SUM(CASE WHEN tw.team_name = CASE WHEN t1.team_name < t2.team_name THEN t2.team_name ELSE t1.team_name END
             THEN 1 ELSE 0 END) AS team_b_wins
FROM matches m
JOIN teams t1 ON t1.team_id = m.team1
JOIN teams t2 ON t2.team_id = m.team2
LEFT JOIN teams tw ON tw.team_id = m.match_winner
GROUP BY team_a, team_b
ORDER BY matches_played DESC
LIMIT 10;
