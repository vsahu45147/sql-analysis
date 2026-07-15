import sqlite3
import pandas as pd

conn = sqlite3.connect('ipl.db')

matches = pd.read_csv('matches_for_sql.csv', parse_dates=['match_date'])
teams = pd.read_csv('teams_data.csv')
players = pd.read_csv('players-data-updated.csv')

matches.to_sql('matches', conn, if_exists='replace', index=False)
teams.to_sql('teams', conn, if_exists='replace', index=False)
players.to_sql('players', conn, if_exists='replace', index=False)

# --- Data-quality fix, found while writing the SQL queries below ---------
# 9 matches are marked result = 'no result' (rain-abandoned, no play possible),
# yet still carry a `match_winner` value in the source data. Logically, a match
# with no result cannot also have a winner. Cross-checking match_winner against
# toss_winner ruled out a simple copy-paste bug (they only coincidentally match
# 4/9 times), but the contradiction itself (no_result + a winner) is real, and
# it silently inflated team win totals in Week 2's pandas chart by up to 2 wins
# per team. We correct it here so every downstream query counts wins honestly.
cur = conn.cursor()
cur.execute("UPDATE matches SET match_winner = NULL WHERE result = 'no result'")
conn.commit()
print(f"Data-quality fix: nulled match_winner for {cur.rowcount} 'no result' matches")

# Helpful indexes for join performance
cur = conn.cursor()
cur.execute('CREATE INDEX IF NOT EXISTS idx_matches_winner ON matches(match_winner)')
cur.execute('CREATE INDEX IF NOT EXISTS idx_matches_toss_winner ON matches(toss_winner)')
cur.execute('CREATE INDEX IF NOT EXISTS idx_matches_team1 ON matches(team1)')
cur.execute('CREATE INDEX IF NOT EXISTS idx_matches_team2 ON matches(team2)')
cur.execute('CREATE INDEX IF NOT EXISTS idx_matches_venue ON matches(venue)')
cur.execute('CREATE INDEX IF NOT EXISTS idx_matches_potm ON matches(player_of_match)')
conn.commit()

print("Tables loaded:")
for t in ['matches', 'teams', 'players']:
    n = cur.execute(f'SELECT COUNT(*) FROM {t}').fetchone()[0]
    print(f"  {t}: {n} rows")

conn.close()
