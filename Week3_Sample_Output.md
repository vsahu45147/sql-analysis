# Week 3 — SQL Analysis: Sample Output

Run against `ipl.db` (SQLite), built from the Week 1 cleaned dataset.

Each result is cross-checked against the corresponding Week 2 pandas/EDA finding where applicable.


---

## Q1. How many matches were played each season?

```sql
SELECT
    season_id,
    season,
    COUNT(*) AS matches_played
FROM matches
GROUP BY season_id, season
ORDER BY season_id;
```

**Rows returned:** 19

|   season_id | season   |   matches_played |
|------------:|:---------|-----------------:|
|        2008 | 2008     |               58 |
|        2009 | 2009     |               57 |
|        2010 | 2010     |               60 |
|        2011 | 2011     |               73 |
|        2012 | 2012     |               74 |
|        2013 | 2013     |               76 |
|        2014 | 2014     |               60 |
|        2015 | 2015     |               59 |
|        2016 | 2016     |               60 |
|        2017 | 2017     |               59 |
|        2018 | 2018     |               60 |
|        2019 | 2019     |               60 |
|        2020 | 2020/21  |               60 |
|        2021 | 2021     |               60 |
|        2022 | 2022     |               74 |
|        2023 | 2023     |               74 |
|        2024 | 2024     |               71 |
|        2025 | 2025     |               74 |
|        2026 | 2026     |               43 |



**Verification:** Matches Week 2 Chart 1 season-by-season counts exactly (same GROUP BY).


---

## Q2. Which teams have won the most matches overall?

```sql
SELECT
    t.team_name,
    COUNT(*) AS total_wins
FROM matches m
JOIN teams t ON t.team_id = m.match_winner
GROUP BY t.team_name
ORDER BY total_wins DESC
LIMIT 10;
```

**Rows returned:** 10

| team_name                   |   total_wins |
|:----------------------------|-------------:|
| Mumbai Indians              |          155 |
| Chennai Super Kings         |          145 |
| Royal Challengers Bangalore |          139 |
| Kolkata Knight Riders       |          136 |
| Sunrisers Hyderabad         |          131 |
| Punjab Kings                |          129 |
| Delhi Capitals              |          124 |
| Rajasthan Royals            |          123 |
| Gujarat Titans              |           42 |
| Lucknow Super Giants        |           33 |



**Verification:** Matches Week 2 Chart 2 team win totals exactly.


---

## Q3. Overall, how often does winning the toss also mean winning the match?

```sql
SELECT
    SUM(CASE WHEN toss_winner = match_winner THEN 1 ELSE 0 END) AS toss_and_match_winner,
    COUNT(*) AS total_matches,
    ROUND(100.0 * SUM(CASE WHEN toss_winner = match_winner THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS toss_win_rate_pct
FROM matches
WHERE result = 'win';   -- exclude ties / no-result matches, which have no match_winner
```

**Rows returned:** 1

|   toss_and_match_winner |   total_matches |   toss_win_rate_pct |
|------------------------:|----------------:|--------------------:|
|                     613 |            1187 |                51.6 |



**Verification:** 613 / 1187 = 51.6% — matches the pandas toss_win_rate computed in Week 2 (0.5165) to the decimal.


---

## Q4. Has the toss decision (bat vs field first) shifted over the seasons?

```sql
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
```

**Rows returned:** 19

|   season_id | season   |   pct_chose_to_field |   pct_chose_to_bat |
|------------:|:---------|---------------------:|-------------------:|
|        2008 | 2008     |                 55.2 |               44.8 |
|        2009 | 2009     |                 38.6 |               61.4 |
|        2010 | 2010     |                 35   |               65   |
|        2011 | 2011     |                 65.8 |               34.2 |
|        2012 | 2012     |                 50   |               50   |
|        2013 | 2013     |                 40.8 |               59.2 |
|        2014 | 2014     |                 68.3 |               31.7 |
|        2015 | 2015     |                 57.6 |               42.4 |
|        2016 | 2016     |                 81.7 |               18.3 |
|        2017 | 2017     |                 81.4 |               18.6 |
|        2018 | 2018     |                 83.3 |               16.7 |
|        2019 | 2019     |                 83.3 |               16.7 |
|        2020 | 2020/21  |                 55   |               45   |
|        2021 | 2021     |                 73.3 |               26.7 |
|        2022 | 2022     |                 79.7 |               20.3 |
|        2023 | 2023     |                 71.6 |               28.4 |
|        2024 | 2024     |                 73.2 |               26.8 |
|        2025 | 2025     |                 81.1 |               18.9 |
|        2026 | 2026     |                 83.7 |               16.3 |



**Verification:** Matches Week 2 Chart 4's season-by-season % lines; confirms the shift toward fielding first from ~2016 onward.


---

## Q5. For teams with at least 5 wins batting first, what's their average, min, and max winning margin (in runs)?

```sql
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
```

**Rows returned:** 12

| team_name                   |   wins_batting_first |   avg_margin_runs |   min_margin_runs |   max_margin_runs |
|:----------------------------|---------------------:|------------------:|------------------:|------------------:|
| Chennai Super Kings         |                   75 |              36.3 |                 1 |               103 |
| Mumbai Indians              |                   77 |              34.9 |                 1 |               146 |
| Gujarat Titans              |                   16 |              34.3 |                 1 |                62 |
| Kolkata Knight Riders       |                   57 |              33.5 |                 1 |               140 |
| Royal Challengers Bangalore |                   64 |              33   |                 1 |               144 |
| Rajasthan Royals            |                   48 |              30.3 |                 2 |               105 |
| Sunrisers Hyderabad         |                   69 |              27.4 |                 1 |               118 |
| Delhi Capitals              |                   47 |              25.6 |                 1 |                97 |
| Rising Pune Supergiant      |                    7 |              25.1 |                 3 |                61 |
| Punjab Kings                |                   57 |              24.7 |                 1 |               111 |
| Pune Warriors               |                    6 |              23.2 |                 7 |                38 |
| Lucknow Super Giants        |                   20 |              22.1 |                 1 |                75 |



**Verification:** Complements Week 2 Chart 5 (league-wide runs-margin histogram) by breaking the same win_by_runs column down per team.


---

## Q6. Who are the top 10 Player-of-the-Match award winners?

```sql
SELECT
    p.player_name,
    COUNT(*) AS potm_awards
FROM matches m
JOIN players p ON p.player_id = m.player_of_match
GROUP BY p.player_name
ORDER BY potm_awards DESC
LIMIT 10;
```

**Rows returned:** 10

| player_name    |   potm_awards |
|:---------------|--------------:|
| AB de Villiers |            25 |
| CH Gayle       |            22 |
| RG Sharma      |            21 |
| V Kohli        |            20 |
| MS Dhoni       |            18 |
| DA Warner      |            18 |
| SP Narine      |            17 |
| RA Jadeja      |            17 |
| KL Rahul       |            17 |
| YK Pathan      |            16 |



**Verification:** Matches Week 2 Chart 7's top-10 Player of the Match list and ordering.


---

## Q7. Which venue has hosted the most matches, and which teams have played there most often?

```sql
SELECT
    t.team_name,
    COUNT(*) AS matches_at_venue
FROM matches m
JOIN teams t ON t.team_id = m.team1 OR t.team_id = m.team2
WHERE m.venue = (
    SELECT venue
    FROM matches
    GROUP BY venue
    ORDER BY COUNT(*) DESC
    LIMIT 1
)
GROUP BY t.team_name
ORDER BY matches_at_venue DESC;
```

**Rows returned:** 12

| team_name                   |   matches_at_venue |
|:----------------------------|-------------------:|
| Kolkata Knight Riders       |                 74 |
| Mumbai Indians              |                 13 |
| Sunrisers Hyderabad         |                 11 |
| Punjab Kings                |                 11 |
| Chennai Super Kings         |                 11 |
| Royal Challengers Bangalore |                 10 |
| Rajasthan Royals            |                  9 |
| Delhi Capitals              |                  9 |
| Rising Pune Supergiant      |                  2 |
| Gujarat Lions               |                  2 |
| Pune Warriors               |                  1 |
| Kochi Tuskers Kerala        |                  1 |



**Verification:** The busiest venue found here matches the #1 bar in Week 2 Chart 6.


---

## Q8. What is each team's overall win rate (wins / total matches played)?

```sql
SELECT
    t.team_name,
    played.total_played,
    IFNULL(wins.total_wins, 0) AS total_wins,
    ROUND(100.0 * IFNULL(wins.total_wins, 0) / played.total_played, 1) AS win_rate_pct
FROM teams t
JOIN (
    SELECT team_id, COUNT(*) AS total_played
    FROM (
        SELECT team1 AS team_id FROM matches
        UNION ALL
        SELECT team2 AS team_id FROM matches
    )
    GROUP BY team_id
) played ON played.team_id = t.team_id
LEFT JOIN (
    SELECT match_winner AS team_id, COUNT(*) AS total_wins
    FROM matches
    WHERE match_winner IS NOT NULL
    GROUP BY match_winner
) wins ON wins.team_id = t.team_id
ORDER BY win_rate_pct DESC;
```

**Rows returned:** 14

| team_name                   |   total_played |   total_wins |   win_rate_pct |
|:----------------------------|---------------:|-------------:|---------------:|
| Gujarat Titans              |             69 |           42 |           60.9 |
| Chennai Super Kings         |            260 |          145 |           55.8 |
| Mumbai Indians              |            285 |          155 |           54.4 |
| Rajasthan Royals            |            245 |          123 |           50.2 |
| Rising Pune Supergiant      |             30 |           15 |           50   |
| Kolkata Knight Riders       |            272 |          136 |           50   |
| Lucknow Super Giants        |             66 |           33 |           50   |
| Royal Challengers Bangalore |            279 |          139 |           49.8 |
| Punjab Kings                |            272 |          129 |           47.4 |
| Sunrisers Hyderabad         |            280 |          131 |           46.8 |
| Delhi Capitals              |            276 |          124 |           44.9 |
| Gujarat Lions               |             30 |           13 |           43.3 |
| Kochi Tuskers Kerala        |             14 |            6 |           42.9 |
| Pune Warriors               |             46 |           12 |           26.1 |



**Verification:** New metric (win rate) not computed in Week 2 — built specifically to correct the 'raw win count favors long-running teams' caveat noted in the Week 2 summary.


---

## Q9. Which season had the tightest (lowest average) winning margin in runs?

```sql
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
```

**Rows returned:** 5

|   season_id |   season |   avg_margin_runs |   wins_by_runs_count |
|------------:|---------:|------------------:|---------------------:|
|        2018 |     2018 |              24.1 |                   28 |
|        2021 |     2021 |              26.5 |                   22 |
|        2015 |     2015 |              26.6 |                   32 |
|        2022 |     2022 |              27.9 |                   37 |
|        2012 |     2012 |              28.2 |                   34 |



**Verification:** New angle on the Week 2 Chart 5 margin data, viewed by season instead of league-wide.


---

## Q10. Which head-to-head team pairings have played each other most often, and who leads the matchup?

```sql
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
```

**Rows returned:** 10

| team_a                      | team_b                      |   matches_played |   team_a_wins |   team_b_wins |
|:----------------------------|:----------------------------|-----------------:|--------------:|--------------:|
| Chennai Super Kings         | Mumbai Indians              |               40 |            19 |            21 |
| Kolkata Knight Riders       | Sunrisers Hyderabad         |               40 |            26 |            14 |
| Delhi Capitals              | Mumbai Indians              |               38 |            17 |            21 |
| Delhi Capitals              | Sunrisers Hyderabad         |               38 |            18 |            19 |
| Punjab Kings                | Royal Challengers Bangalore |               37 |            18 |            19 |
| Royal Challengers Bangalore | Sunrisers Hyderabad         |               37 |            18 |            19 |
| Delhi Capitals              | Punjab Kings                |               36 |            16 |            19 |
| Kolkata Knight Riders       | Mumbai Indians              |               36 |            11 |            25 |
| Kolkata Knight Riders       | Punjab Kings                |               36 |            21 |            13 |
| Mumbai Indians              | Sunrisers Hyderabad         |               36 |            20 |            16 |



**Verification:** New head-to-head breakdown; not computed in Week 2, extends the analysis using a self-join.
