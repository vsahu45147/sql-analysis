"""
Rebuilds the same cleaning logic as Week 1, but keeps team1/team2/toss_winner/match_winner
as IDs (instead of mapping to names) so that the SQL file can demonstrate real JOINs against
a teams lookup table -- exactly like a normalized production database would be structured.
"""
import pandas as pd

df = pd.read_csv('ipl_matches_data.csv')

# Drop constant, zero-information columns (see Week 1 for the verification of this)
single_value_cols = [c for c in df.columns if df[c].nunique(dropna=False) == 1]
df = df.drop(columns=single_value_cols)

# Fix data types
df['match_date'] = pd.to_datetime(df['match_date'], errors='coerce')

# Fill city using venue -> city mapping (UAE-hosted seasons), same reasoning as Week 1
venue_to_city = {
    'Dubai International Cricket Stadium': 'Dubai',
    'Sharjah Cricket Stadium': 'Sharjah',
}
df['city'] = df['city'].fillna(df['venue'].map(venue_to_city))

# Structural nulls (playoff match numbers, mutually exclusive win margins, no-result POTM)
# are left as-is, cast to nullable Int64 for clean typing
for c in ['match_number', 'win_by_runs', 'win_by_wickets', 'player_of_match']:
    df[c] = df[c].astype('Int64')

df.to_csv('matches_for_sql.csv', index=False)
print(f"Wrote matches_for_sql.csv -> {df.shape}")
print(df.dtypes)
