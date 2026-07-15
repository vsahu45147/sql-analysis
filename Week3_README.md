# Week 3 — SQL Analysis

## Files
- **`Week3_SQL_Analysis.sql`** — the 10 analytical queries, each with a comment stating the question it answers.
- **`sample_output.md`** — every query executed against `ipl.db`, with real result tables and a verification note against the Week 2 pandas/EDA findings.
- **`build_db.py`** — builds `ipl.db` (SQLite) from the Week 1 cleaned dataset.
- **`prep_data.py`** — re-applies the Week 1 cleaning logic but keeps team IDs (instead of names) so the SQL file can demonstrate real JOINs against a `teams` lookup table.
- **`matches_for_sql.csv`, `teams_data.csv`, `players-data-updated.csv`** — the three tables loaded into the database.

## How to reproduce
```bash
python3 prep_data.py     # builds matches_for_sql.csv from the raw IPL data
python3 build_db.py      # loads it into ipl.db (SQLite)
sqlite3 ipl.db < Week3_SQL_Analysis.sql   # or run queries individually
```

## Schema
```
matches(match_id, season_id, city, match_date, match_number, season, venue,
        toss_winner, team1, team2, toss_decision, match_winner,
        win_by_runs, win_by_wickets, result, player_of_match)
        -- toss_winner / team1 / team2 / match_winner -> teams.team_id
        -- player_of_match -> players.player_id
teams(team_id, team_name)
players(player_id, player_name, bat_style, bowl_style, field_pos, player_full_name)
```

## The 10 queries
| # | Question | Technique(s) |
|---|---|---|
| 1 | Matches played per season | GROUP BY |
| 2 | Teams with the most match wins | JOIN, GROUP BY |
| 3 | Does winning the toss predict winning the match? | Aggregation (CASE) |
| 4 | Has the toss decision (bat/field first) shifted over time? | GROUP BY, CASE aggregation |
| 5 | Win-margin stats (runs) per team, min 5 wins | JOIN, GROUP BY, HAVING subquery |
| 6 | Top 10 Player-of-the-Match winners | JOIN, GROUP BY |
| 7 | Busiest venue's team breakdown | Subquery, JOIN, GROUP BY |
| 8 | Each team's win rate | Subqueries, JOIN |
| 9 | Season with the tightest average winning margin | GROUP BY, ORDER BY |
| 10 | Most frequent head-to-head matchups | Self-JOINs, GROUP BY |

## Data-quality finding
While writing Q2/Q8, cross-checking win totals two different ways surfaced a real bug: 9
matches marked `result = 'no result'` (rain-abandoned) still carried a `match_winner` value in
the raw data — a contradiction, since a match with no result can't also have a winner. This had
silently inflated a few teams' win counts by 1-2 in the Week 2 pandas chart. It's fixed in
`build_db.py` (nulled for `no result` rows only; genuine Super Over-decided tie winners are kept),
and every query in this file now agrees on each team's win total. This is exactly the kind of
issue the brief's "verify against your pandas findings" tip is designed to catch.
