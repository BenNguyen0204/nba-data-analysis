# NBA Data Analysis: 2025-26 Season

I pulled every game from the 2025-26 NBA regular season (1,230 games), loaded it into PostgreSQL, calculated team and player metrics in SQL, and built a three-page Power BI dashboard on top. I also wrote a short [report](docs/insights_report.pdf) with what I found.

Stack: Python (`nba_api`, pandas), PostgreSQL, SQL, Power BI.

## Questions

I set this up as if I were an analyst working for a team, so I started from questions a coach or front office might actually ask:

- Does a team play worse on the second night of a back-to-back?
- How big is home court advantage?
- Which teams won more or fewer games than their point differential suggests?
- Which players are trending up or down over their last 10 games?
- Which players produce the most per minute?

The full requirements (user stories, KPI definitions, acceptance criteria) are in [docs/requirements.md](docs/requirements.md).

## Dashboard

**Team Overview:** net rating and ranks, actual vs expected win %, Four Factors, league table

![Team Overview](docs/img/team-overview.png)

**Player Form:** Game Score by game with a 10-game rolling average, top/bottom 5 in form, per-36 stats

![Player Form](docs/img/player-form.webp)

**Rest & Fatigue:** back-to-back vs rested games, home vs away, league-wide results by trip type

![Rest & Fatigue](docs/img/rest-fatigue.webp)

## What I found

- Home court was worth about 4 points per 100 possessions. Rested teams had a net rating of +2.2 at home and -1.7 on the road.
- Playing at home and then on the road had the lowest net rating of any back-to-back (-3.1). But the biggest drop was in home-then-home games: -1.2, against +2.2 for rested home games.
- Milwaukee won 39% of its games but its point differential only projected 31.8%, about 6 more wins than expected. Only the Lakers beat their projection by more (about 8 wins). Charlotte went the other way: 53.7% actual vs about 65% expected.
- Washington finished last mostly because of defence (worst in the league at 122.7). Their record matched their expected win %, so it wasn't bad luck.
- For Washington, Anthony Gill and Will Riley finished the season well above their usual level over their last 10 games. Alex Sarr was well below his, but his last 10 games include a four-week break.

The [report](docs/insights_report.pdf) has the numbers behind these, recommendations and limitations. The main caveats: it's only one season, some back-to-back groups are small, and box scores don't include lineups or positions.

## How it's built

```mermaid
flowchart LR
    A[NBA Stats API] -->|Python + pandas| B[(PostgreSQL)]
    B -->|SQL views| C[KPI tables]
    C --> D[Power BI dashboard]
    C --> E[Report]
```

- `ingestion/load_games.py` fetches team and player game logs and loads them into PostgreSQL. Re-running it replaces only that season. The SQL views don't split by season, so keep one season in the database at a time.
- `sql/01_*.sql` to `sql/07_*.sql` build the views: base tables first, then team KPIs (net rating, Four Factors, expected win %, home/away, back-to-backs) and player KPIs (rolling form, per-36).
- `sql/checks.sql` runs some data quality checks, e.g. every game has exactly two team rows.
- Team ratings were validated against Basketball-Reference: ORtg, DRtg and Pace match within 0.1 for all 30 teams.
- `powerbi/nba-data-analysis.pbix` reads from the views.
- `notebooks/explore.ipynb` is where I explored the data first.

## Running it

You need Python 3.12+, PostgreSQL and Power BI Desktop.

```bash
git clone https://github.com/BenNguyen0204/nba-data-analysis.git
cd nba-data-analysis
pip install -r requirements.txt
```

Create an empty database called `nba` (or use pgAdmin). Replace `postgres` with your own user if it's different:

```bash
createdb -U postgres nba
```

Copy `.env.example` to `.env` and fill in your database connection:

```
DATABASE_URL=postgresql://user:password@localhost:5432/nba
```

Then:

```bash
python ingestion/load_games.py --season 2025-26
```

Run the SQL files in `sql/` in order (01 to 07), then `checks.sql`:

```bash
psql -U postgres -d nba -f sql/01_team_game_base.sql -f sql/02_player_game_base.sql -f sql/03_team_season_kpis.sql -f sql/04_team_home_away.sql -f sql/05_team_back_to_back.sql -f sql/06_player_rolling_form.sql -f sql/07_player_season_kpis.sql -f sql/checks.sql
```

All checks should return 0 failures. After that, open the `.pbix` file in Power BI Desktop and refresh.
