# Rental Trade-offs in New York City

DS4073 · Group 6

## Files

- `Dashboard.html`: the complete offline dashboard, with A–E pages and interactive charts.
- `Dashboard.Rmd`: the complete analysis and plotting code, organized into A–E preparation and chart blocks.
- `dashboard.css`, `dashboard.js`, `budget.js`, `tract-link.js`: styling and browser interactions used by the Rmd.
- `data/`: processed data used to render the dashboard.
- `raw-events/`: monthly 2024 NYC 311 noise requests and NYPD complaint input snapshots.
- `source/`: ACS tables, original census tract boundaries, and the MTA station snapshot.
- Raw-data preparation code is included in the optional `prepare-raw-data` and `prepare-noise-data` chunks in `Dashboard.Rmd`.

## View the dashboard

Extract the entire folder and open `Dashboard.html` in a browser. Viewing the HTML does not require R or an internet connection.

## Render from R Markdown

Open `Dashboard.Rmd` in RStudio from this folder and click Knit, or run:

```r
install.packages(c("data.table", "sf", "units", "jsonlite", "rmarkdown", "knitr",
                   "flexdashboard", "plotly", "leaflet", "htmltools", "htmlwidgets", "cluster", "DT"))
rmarkdown::render("Dashboard.Rmd")
```

R Markdown requires Pandoc; RStudio includes it. Keep all subfolders in their original locations. If the local spatial library has a PROJ database configuration issue, the optional `NYC_PROJ_DIR` environment variable can point to a valid PROJ data directory.

By default, `rebuild_data: false` in the Rmd YAML uses the supplied `data/` folder. Normal Knit generates the dashboard without repeating raw-data processing.

To rebuild the main processed tables and noise audit from the raw snapshots, run from this folder:

```r
rmarkdown::render("Dashboard.Rmd", params = list(rebuild_data = TRUE))
```

This runs both preprocessing chunks before plotting and overwrites the corresponding files in `data/`. It requires more time for coordinate matching. The supplied ACS case extract and supplementary summary CSVs remain bundled inputs.

## Module navigation

| Module | Member | Topic |
|---|---|---|
| A | Wang Taohan · 2430026200 | Housing |
| B | Wang Tenghan · 2430026201 | Noise complaints |
| C | Zhang Jingchen · 2430026269 | NYPD reports and rail access |
| D | Wen Wing Hang · 2430026216 | Same-borough, similar-rent comparisons |
| E | Xu Weiye · 2430026242 | Tract profiles and preference scenarios |

## Data sources

- [U.S. Census ACS 2020–2024 five-year estimates](https://www.census.gov/programs-surveys/acs/data/summary-file.2024.html): B25064, B25070, B19013, and B01003.
- [NYC 311 service requests](https://data.cityofnewyork.us/d/erm2-nwe9): 2024 noise requests.
- [NYPD historic complaints](https://data.cityofnewyork.us/d/qgea-i56i): 2024 complaint occurrence dates.
- [MTA station complexes](https://data.ny.gov/d/5f5g-n3cz).
- [NYC DCP 2020 census tract boundaries](https://data.cityofnewyork.us/d/63ge-mke6).

Reporting rates describe recorded requests or complaints, not measured noise exposure or an individual's safety risk. Rail access is represented by straight-line distance to the nearest station complex.

The Rmd checks the PROJ database by testing a coordinate round trip before plotting or preprocessing. If the default database fails, it checks standard locations and installed sf/terra package data. No package installation files are modified.
