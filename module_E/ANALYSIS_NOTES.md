# E · Analysis and presentation notes

Author: Weiye Xu · 2430026242. Based on the 2026-11-30 submission (`7b2511a`).

## E1 · Spatial and multivariate profiles

The joint sample contains 2,178 tracts. Four exploratory clusters summarize standardized rent, log1p night-report rates, log1p NYPD-report rates, log1p station distance and log1p population density. Use the map to locate groups, the 100% stacked bars to compare within-borough composition and PCA positions/loading arrows to inspect multivariate separation. PC1 and PC2 describe a projection of the inputs, so their variance coverage appears in the live subtitle. Map/PCA selection identifies the same tract. The map's layers can show individual profiles or MTA station complexes.

## E2 · Group characteristics and overlap

Standardized center lines compare indicator profiles on a common SD scale; hover gives cluster medians in original units. Silhouette distributions show separation and overlap using reference lines at 0 and 0.10. The blurry-boundary chart summarizes tracts below 0.10 by their own and nearest alternative profile. A low silhouette is a warning about ambiguous grouping, not proof of erroneous data or a real-world categorical boundary.

Model fitting uses seed 4073, 25 starts and up to 100 iterations. The $3,500+ rent category is represented at its published lower bound in the model. The shared analysis also refits four groups after sample exclusions; adjusted Rand index summarizes agreement for the retained tracts.

The model and sensitivity tables removed from the Dashboard remain reproducible from the repository root:

```r
source("scripts/analysis.R")
nyc <- load_analysis()
nyc$model_check
nyc$stability_check
nyc$centers
nyc$profile[, .(tracts = .N, mean_silhouette = mean(silhouette)), by = cluster]
```

## E3 · Same-budget preference switching

Hold the rent budget and shortlist length fixed. Balanced weights give noise, NYPD and rail equal one-third weight; each priority scenario gives the chosen indicator 70% and the other two 15% each. Rent enters as eligibility for a budget cap rather than as another weighted score in these comparisons. Ties are ordered by GEOID. The turnover plot counts retained, entering and exiting tracts relative to Balanced. The companion stacked bars show borough composition, with indicator medians in hover. Budget and shortlist controls update both figures.

The searchable candidate table is a separate fixed $2,000, Top-100 benchmark. It contains tracts appearing in at least one of the four benchmark shortlists and their ranks under each preference. Changing the E3 dropdowns does not change this fixed table.

## Interpretation

The groups and rankings describe these supplied tract-level indicators and preference weights. They do not establish an optimal rental decision, individual exposure, causal relationships or stable natural neighborhood types. 311 and NYPD records describe reporting activity; nearest-station distance is a straight-line measure. Use the current computed values when discussing borough composition or blurry-boundary counts; static numbers from an older rendering can be stale.
