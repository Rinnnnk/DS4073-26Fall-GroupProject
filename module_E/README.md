# Module E: Tract Profiles & Same-Budget Preference Switching

Author: **Weiye Xu (Student ID: 2430026242)**

Module E examines multi-dimensional census tract profiles (`2,178` joint-analysis tracts) and measures how candidate rental pools shift when renters change priorities on the same rent budget.

## Structure (8 Plots + 1 DataTable)
- **Task E1** (3 plots): Interactive `leaflet` cluster map with profile layer controls and MTA station overlay (`e-cluster-map`), 100% stacked borough profile composition (`e-boro-mix`), and PCA biplot with feature loading vectors (`e-pca`).
- **Task E2** (3 plots): Standardized multi-indicator profile signature (`e-centers`), silhouette distribution with `0` and `0.10` blurry-zone thresholds (`e-fit`), and cross-profile blurry boundary pair diagnostic (`e-boundary`).
- **Task E3** (2 plots): Same-budget preference switching (`<= $1,800`, `<= $2,000`, `<= $2,400`, or borough-median budget tier) comparing Retained, Newly Entering, and Exiting tracts (`e-turnover`) and borough/metric shifts (`e-boro-shift`).
- **Candidate Turnover Explorer** (`DT::datatable`): Searchable, filterable table of all tracts entering any Top-100 shortlist under the `<= $2,000` benchmark budget (`turnover_explorer_table`).

Layout follows Module B: at most two charts per row, with `e-pca`, `e-boundary`, and the `DT::datatable` explorer each occupying a full-width row.


## Integrated display

The page title is `Weiye Xu · 2430026242`. The official page has eight plots (E1: three, E2: three, E3: two) and one searchable data table. It uses the shared green theme, no more than two plots per row, short subtitles and interaction controls. The PCA plot, blurry-boundary diagnostic and candidate table each occupy a full-width row. The removed custom-weight sandbox is not shown or bound by JavaScript.

E3's budget and shortlist dropdowns update both turnover plots. The candidate table is explicitly a fixed $2,000, Top-100 benchmark and does not follow those dropdowns. Profile map/PCA linkage, layer controls, station overlay and table filtering remain available.

Long explanations and model checks belong in the presentation/report rather than the Dashboard. See [analysis notes](ANALYSIS_NOTES.md). Original submitted page text is retained in the integration snapshot at `../integration_preview/20261130-E/incoming-snapshot.json`.
