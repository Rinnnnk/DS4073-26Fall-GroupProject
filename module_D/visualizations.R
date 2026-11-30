# D · Same borough, similar rent.
#
# The page answers one question: among tracts in the same borough whose median
# gross rent differs by no more than $100, how far apart can the late-night
# 311 rate, the NYPD report rate and the distance to rail still be?
#
# Every number on this page comes from the same set of tract pairs, so the
# widgets and the text below them cannot drift apart.

pair_gaps <- function(d, threshold = 100) {
  # Enumerate unordered tract pairs inside one borough and keep the ones whose
  # rents are within `threshold` dollars. Top-coded rents ($3,500+) are removed
  # because their true gap is unknown.
  p <- copy(d$profile)[!is_top_coded(rent) & !is.na(rent) & !is.na(night_rate) &
                         !is.na(nypd_rate) & !is.na(station_m),
                       .(GEOID, borough, label, rent, night_rate, nypd_rate, station_m)]
  left <- copy(p)
  right <- copy(p)
  setnames(left, c("GEOID", "label", "rent", "night_rate", "nypd_rate", "station_m"),
                 c("a", "a_label", "a_rent", "a_night", "a_nypd", "a_station"))
  setnames(right, c("GEOID", "label", "rent", "night_rate", "nypd_rate", "station_m"),
                  c("b", "b_label", "b_rent", "b_night", "b_nypd", "b_station"))
  pairs <- merge(left, right, by = "borough", allow.cartesian = TRUE)
  # One row per unordered pair: keep only a < b so each pair appears once.
  pairs <- pairs[a < b]
  pairs[, rent_gap := abs(a_rent - b_rent)]
  pairs <- pairs[rent_gap <= threshold]
  pairs[, `:=`(night_gap = abs(a_night - b_night),
               nypd_gap = abs(a_nypd - b_nypd),
               station_gap = abs(a_station - b_station))]
  pairs[]
}

ordinal <- function(x) {
  x <- as.integer(round(x))
  suffix <- if (x %% 100 %in% 11:13) "th" else c("th", "st", "nd", "rd")[x %% 10 + 1]
  paste0(x, suffix)
}

ecdf_points <- function(x, n = 180) {
  # A compact empirical CDF on a quantile grid keeps the self-contained HTML small.
  probs <- seq(0.01, 0.99, length.out = n)
  data.table(x = as.numeric(quantile(x, probs, type = 1)), y = probs)
}

pair_thresholds <- function(d, thresholds = c(50, 100, 150)) {
  rbindlist(lapply(thresholds, function(t) {
    p <- pair_gaps(d, t)
    data.table(threshold = t, pairs = nrow(p),
               night_median = median(p$night_gap),
               night_p75 = as.numeric(quantile(p$night_gap, .75)),
               night_p90 = as.numeric(quantile(p$night_gap, .9)),
               nypd_median = median(p$nypd_gap),
               station_median = median(p$station_gap))
  }))
}

pick_example <- function(p, target_quantile = .9) {
  # Representative, not extreme: the pair whose night-report gap sits closest to
  # the 90th percentile, with a rail-distance gap inside the middle half and both
  # rents in the ordinary range.
  target <- as.numeric(quantile(p$night_gap, target_quantile))
  band <- as.numeric(quantile(p$station_gap, c(.25, .75)))
  cand <- p[rent_gap <= 50 & station_gap >= band[1] & station_gap <= band[2] &
            pmin(a_rent, b_rent) >= 1200 & pmax(a_rent, b_rent) <= 2600]
  cand[order(abs(night_gap - target), a, b)][1]
}

pair_summary <- function(d) {
  p <- pair_gaps(d, 100)
  bands <- pair_thresholds(d)
  example <- pick_example(p)
  pct <- function(v, x) 100 * mean(v <= x)
  ex_rows <- d$profile[match(c(example$a, example$b), GEOID)]
  hour <- d$tract_hour[GEOID %in% ex_rows$GEOID]
  hour <- hour[CJ(GEOID = ex_rows$GEOID, hour = 0:23), on = .(GEOID, hour)]
  hour[is.na(N), N := 0L]
  hour[, rate := 1000 * N / ex_rows$population[match(GEOID, ex_rows$GEOID)]]
  wide <- dcast(hour, hour ~ GEOID, value.var = "rate")
  gap <- abs(wide[[2]] - wide[[3]])
  night_hours <- c(22L, 23L, 0:5)
  sweep <- data.table::rbindlist(lapply(seq(25, 250, by = 25), function(w) {
    q <- pair_gaps(d, w)$night_gap
    data.table::data.table(window = w, pairs = length(q), median = median(q),
      p75 = as.numeric(quantile(q, .75)), p90 = as.numeric(quantile(q, .9)))
  }))
  list(
    sweep = sweep,
    pairs = p, thresholds = bands, example = example, example_rows = ex_rows,
    n_pairs = nrow(p), tracts = uniqueN(c(p$a, p$b)),
    night_median = median(p$night_gap), night_p90 = as.numeric(quantile(p$night_gap, .9)),
    share_large = mean(p$night_gap >= 50), share_25 = mean(p$night_gap >= 25),
    nypd_median = median(p$nypd_gap), station_median = median(p$station_gap),
    gap_reach = c(night = as.numeric(quantile(p$night_gap, .9)) / median(p$night_gap),
                  nypd = as.numeric(quantile(p$nypd_gap, .9)) / median(p$nypd_gap),
                  rail = as.numeric(quantile(p$station_gap, .9)) / median(p$station_gap)),
    station_1km = mean(p$station_gap >= 1000), share_station_500 = mean(p$station_gap >= 500),
    max_pairs_tract = max(table(c(p$a, p$b))),
    example_night_pct = pct(p$night_gap, example$night_gap),
    example_nypd_pct = pct(p$nypd_gap, example$nypd_gap),
    example_station_pct = pct(p$station_gap, example$station_gap),
    example_hour = data.table(hour = wide$hour, gap = gap),
    night_share_of_gap = sum(gap[wide$hour %in% night_hours]) / sum(gap)
  )
}

# High-contrast palettes, matched to the slide deck.
quad_colors <- c(
  "Lower rent / fewer reports" = "#4A7BA7",
  "Lower rent / more reports" = "#C0552B",
  "Higher rent / fewer reports" = "#1E8449",
  "Higher rent / more reports" = "#7D3C98")
map_palette <- c("#FBEDE7", "#F0B79E", "#D97B4F", "#B5432B", "#7A2A18")

# High-contrast series colours, matched to the slide deck.
d_blue <- "#1B4F72"
d_orange <- "#C0552B"
d_green <- "#1E8449"
d_purple <- "#7D3C98"

tradeoff_widgets <- function(d) {
  s <- pair_summary(d)
  p <- copy(d$profile)
  p[, night_log := log1p(night_rate)]
  text <- paste0(p$label, "<br>", show_rent(p$rent), " gross rent<br>",
                 sprintf("%.1f late-night requests per 1,000", p$night_rate))
  quad <- points_by(p, "rent", "night_log", "quad", quad_colors, text)
  grid_ticks <- c(0, 5, 10, 25, 50, 100, 250, 500)
  quad <- finish(quad, "d-quadrant", "Median gross rent ($)", "Night requests / 1,000 (log scale)",
    TRUE, left = 80, y_options = list(tickvals = log1p(grid_ticks), ticktext = grid_ticks),
    shapes = list(
      list(type = "line", x0 = d$rent_cut, x1 = d$rent_cut, y0 = 0, y1 = 1, yref = "paper",
           line = list(color = muted, dash = "dash", width = 1)),
      list(type = "line", y0 = log1p(d$night_cut), y1 = log1p(d$night_cut), x0 = 0, x1 = 1, xref = "paper",
           line = list(color = muted, dash = "dash", width = 1))))
  fit <- stats::lowess(p$rent, p$night_log, f = 0.65)
  quad <- plotly::add_lines(quad, x = fit$x, y = fit$y, name = "Local fit",
    line = list(color = navy, width = 1.6, dash = "dash"), hoverinfo = "skip")
  # D1 map: for each tract, the largest night-report gap it reaches against a
  # same-borough tract with a rent within $100. This is the "locate" half of D1.
  mg <- rbind(s$pairs[, .(GEOID = a, partner = b_label, gap = night_gap)],
              s$pairs[, .(GEOID = b, partner = a_label, gap = night_gap)])
  mg <- mg[order(-gap)][, .SD[1L], by = GEOID]
  gap_value <- setNames(rep(NA_real_, nrow(d$shapes)), d$shapes$geoid)
  gap_value[mg$GEOID] <- mg$gap
  hit <- match(mg$GEOID, d$tr$GEOID)
  gap_label <- setNames(paste0(
    d$tr$label[hit], "<br>", show_rent(d$tr$rent[hit]), " gross rent<br>",
    sprintf("%.1f", d$tr$night_rate[hit]), " late-night requests per 1,000<br>",
    "Largest same-rent gap: ", sprintf("%.1f", mg$gap), " vs ", mg$partner), mg$GEOID)
  map <- geo_map(d, "d-quad-map", gap_value, "Largest late-night gap within a $100 rent band",
                 gap_label, bins = c(0, 10, 25, 50, 100, Inf), linked = "d-quadrant",
                 palette = map_palette)

  # D2 chart 1: how wide are the three gaps among same-borough, similar-rent pairs.
  # Requests per 1,000 and metres cannot share a raw axis, so each gap is divided
  # by that indicator's own median. 1x is then "the typical gap" for all three and
  # the curves can be compared on shape alone; the legend keeps the raw medians.
  measures <- list(
    list(name = "Night requests / 1,000", unit = "", values = s$pairs$night_gap,
         color = d_blue, raw = sprintf("%.1f", s$night_median)),
    list(name = "NYPD reports / 1,000", unit = "", values = s$pairs$nypd_gap,
         color = d_orange, raw = sprintf("%.1f", s$nypd_median)),
    list(name = "Rail distance (m)", unit = "", values = s$pairs$station_gap,
         color = d_green, raw = sprintf("%.0f", s$station_median)))
  gaps <- plotly::plot_ly()
  for (m in measures) {
    med <- median(m$values)
    pts <- ecdf_points(m$values)
    pts[, x := pmax(x / med, 0.02)]
    gaps <- plotly::add_lines(gaps, x = pts$x, y = pts$y,
      name = m$name,
      line = list(color = m$color, width = 2.4),
      hovertemplate = paste0(m$name, "<br>%{x:.1f}x the median (", m$raw, m$unit,
                             ")<br>%{y:.0%} of pairs<extra></extra>"))
  }
  reach <- rbindlist(lapply(measures, function(m) {
    data.table(x = as.numeric(quantile(m$values, .9)) / median(m$values),
               y = 0.9, label = paste0(sprintf("%.1f", as.numeric(quantile(m$values, .9)) / median(m$values)), "x"),
               color = m$color, name = m$name)
  }))
  gaps <- plotly::add_markers(gaps, x = reach$x, y = reach$y, showlegend = FALSE,
    hoverinfo = "skip",
    marker = list(color = reach$color, size = 9, line = list(color = "#FFFFFF", width = 1)))
  rug <- quantile(s$pairs$night_gap, probs = seq(0.005, 0.995, length.out = 320))
  rug <- pmax(rug, 0.02) / median(s$pairs$night_gap)
  gaps <- plotly::add_trace(gaps, x = rug, y = rep(0, length(rug)), type = "scatter",
    mode = "markers", showlegend = FALSE, hoverinfo = "skip",
    marker = list(color = "rgba(35,72,95,0.35)", size = 5, symbol = "line-ns-open"))
  gaps <- finish(gaps, "d-pair-gaps", "Gap within the pair, relative to the typical gap",
    "Share of pairs at or below", TRUE, left = 84, bottom = 74,
    x_options = list(type = "log", range = c(-1.8, 2.2),
                     tickvals = c(0.1, 0.25, 0.5, 1, 2, 4, 8, 16, 32),
                     ticktext = c("0.1x", "0.25x", "0.5x", "1x", "2x", "4x", "8x", "16x", "32x")),
    shapes = list(list(type = "line", x0 = 1, x1 = 1, y0 = 0, y1 = 1, yref = "paper",
                       line = list(color = muted, dash = "dot", width = 1.2)),
                  list(type = "line", x0 = 0, x1 = 1, xref = "paper", y0 = 0.9, y1 = 0.9,
                       line = list(color = muted, dash = "dot", width = 1.2))),
    annotations = list(list(x = 0.015, y = 0.93, xref = "paper", yref = "y",
      text = "90% of pairs", showarrow = FALSE, xanchor = "left",
      font = list(size = 10, color = muted)),
      list(x = 0.015, y = 0.47, xref = "paper", yref = "paper",
      text = "1x = the typical gap for that indicator", showarrow = FALSE,
      xanchor = "left", font = list(size = 10, color = muted))))

  # D2 chart 2: sweep the rent window from $25 to $250. The quantiles stay put while the
  # number of qualifying pairs grows, so the result does not depend on where the cut sits.
  sweep <- plotly::plot_ly(s$sweep, x = ~window)
  sweep <- plotly::add_bars(sweep, y = ~pairs / 1000, name = "Pairs (thousands)", yaxis = "y2",
    marker = list(color = "rgba(201,162,39,0.45)", line = list(width = 0)),
    hovertemplate = "$%{x} window<br>%{y:.0f} thousand pairs<extra></extra>")
  for (q in list(list(name = "90th percentile", at = "p90", color = d_blue),
                 list(name = "75th percentile", at = "p75", color = d_orange),
                 list(name = "Median", at = "median", color = d_green))) {
    sweep <- plotly::add_lines(sweep, y = s$sweep[[q$at]], name = q$name, yaxis = "y",
      line = list(color = q$color, width = 2.2),
      marker = list(color = q$color, size = 7, line = list(color = "#FFFFFF", width = 1.2)),
      hovertemplate = paste0(q$name, "<br>$%{x} window<br>%{y:.1f} requests per 1,000<extra></extra>"))
  }
  sweep <- finish(sweep, "d-pair-threshold", "Largest rent difference inside a pair ($)",
    "Night-report gap within the pair", TRUE, left = 76, bottom = 62,
    x_options = list(tickvals = seq(25, 250, 25), ticktext = paste0("$", seq(25, 250, 25))),
    yaxis2 = list(overlaying = "y", side = "right", title = "Pairs (thousands)",
                  showgrid = FALSE, rangemode = "tozero", automargin = TRUE))

  # D3 chart 1: put the chosen pair back into the full distribution.
  base <- ecdf_points(s$pairs$night_gap)
  base[, x := pmax(x, 0.05)]
  rank <- plotly::add_lines(plotly::plot_ly(), x = base$x, y = base$y, name = "All qualifying pairs",
    line = list(color = d_blue, width = 2.4), hoverinfo = "skip")
  rug <- quantile(s$pairs$night_gap, probs = seq(0.004, 0.996, length.out = 340))
  rank <- plotly::add_trace(rank, x = rug, y = rep(0, length(rug)), type = "scatter",
    mode = "markers", showlegend = FALSE, hoverinfo = "skip",
    marker = list(color = "rgba(33,111,112,0.32)", size = 5, symbol = "line-ns-open"))
  rank <- plotly::add_markers(rank, x = s$example$night_gap, y = s$example_night_pct / 100,
    name = "Illustrative pair", marker = list(color = d_orange, size = 13, symbol = "diamond",
    line = list(color = "#FFFFFF", width = 1.5)),
    hovertemplate = paste0(s$example$a, " vs ", s$example$b, "<br>gap %{x:.1f}<br>%{y:.0%} percentile<extra></extra>"))
  top <- max(base$x) * 1.15
  rank <- finish(rank, "d-pair-rank", "Night-report gap within the pair (log scale)",
    "Share of pairs at or below", TRUE, left = 84, bottom = 74,
    x_options = list(type = "log", range = c(-0.6, 3.2),
                     tickvals = c(0.5, 1, 2, 5, 10, 25, 50, 100),
                     ticktext = c("0.5", "1", "2", "5", "10", "25", "50", "100")),
    shapes = list(list(type = "line", x0 = s$example$night_gap, x1 = s$example$night_gap,
      y0 = 0, y1 = s$example_night_pct / 100, line = list(color = d_orange, dash = "dot", width = 1.4))),
    annotations = list(list(x = s$example$night_gap, y = s$example_night_pct / 100,
      text = paste(ordinal(s$example_night_pct), "percentile"), showarrow = FALSE,
      xanchor = "left", yanchor = "bottom", xshift = 8, font = list(size = 11, color = d_orange)),
      list(x = s$example$night_gap * 1.25, y = 0.30, text = sprintf("%.0f%% of pairs are wider",
       100 - s$example_night_pct), showarrow = FALSE, xanchor = "left",
       font = list(size = 10, color = muted))),
    shapes = list(list(type = "line", x0 = s$example$night_gap, x1 = s$example$night_gap,
      y0 = 0, y1 = s$example_night_pct / 100, line = list(color = d_orange, dash = "dot", width = 1.4)),
      list(type = "rect", x0 = s$example$night_gap, x1 = top, y0 = 0, y1 = 1,
        fillcolor = "rgba(179,95,73,0.07)", line = list(width = 0), layer = "below")))

  # D3 chart 2: where in the day the two tracts actually differ.
  rows <- s$example_rows
  hour <- d$tract_hour[GEOID %in% rows$GEOID]
  hour <- hour[CJ(GEOID = rows$GEOID, hour = 0:23), on = .(GEOID, hour)]
  hour[is.na(N), N := 0L]
  hour[, rate := 1000 * N / rows$population[match(GEOID, rows$GEOID)]]
  colors <- c(d_green, d_purple)
  wide <- dcast(hour, hour ~ GEOID, value.var = "rate")
  upper <- pmax(wide[[2]], wide[[3]])
  lower <- pmin(wide[[2]], wide[[3]])
  clock <- plotly::plot_ly()
  clock <- plotly::add_trace(clock, x = c(wide$hour, rev(wide$hour)),
    y = c(upper, rev(lower)), type = "scatter", mode = "lines", fill = "toself",
    fillcolor = "rgba(27,79,114,0.08)", line = list(width = 0),
    hoverinfo = "skip", showlegend = FALSE, name = "Differences")
  late <- wide$hour >= 22 | wide$hour < 6
  for (grp in c(TRUE, FALSE)) {
    idx <- which(late == grp)
    clock <- plotly::add_segments(clock, x = wide$hour[idx], xend = wide$hour[idx],
      y = lower[idx], yend = upper[idx], showlegend = FALSE, hoverinfo = "skip",
      line = list(color = if (grp) "rgba(125,60,152,0.65)" else "rgba(27,79,114,0.22)", width = 2.4))
  }
  peak <- wide[which.max(upper - lower)]
  clock <- plotly::add_annotations(clock, x = peak$hour, y = max(upper[peak$hour + 1], 0) * 1.03,
    text = sprintf("widest at %02d:00", peak$hour), showarrow = FALSE, yanchor = "bottom",
    font = list(size = 10, color = d_orange))
  for (i in seq_len(nrow(rows))) {
    sub <- hour[GEOID == rows$GEOID[i]][order(hour)]
    clock <- plotly::add_lines(clock, x = sub$hour, y = sub$rate,
      name = paste0(rows$label[i], " · ", show_rent(rows$rent[i])),
      line = list(color = colors[i], width = 2.6),
      hovertemplate = paste0(rows$label[i], "<br>%{x}:00<br>%{y:.1f} requests per 1,000<extra></extra>"))
  }
  clock <- finish(clock, "d-example-hour", "Local hour", "2024 late-night requests per 1,000 residents",
    TRUE, bottom = 93, x_options = list(dtick = 3), y_options = list(rangemode = "tozero"),
    shapes = list(
      list(type = "rect", x0 = 0, x1 = 6, y0 = 0, y1 = 1, yref = "paper", line = list(width = 0),
           fillcolor = "rgba(35,72,95,0.07)", layer = "below"),
      list(type = "rect", x0 = 22, x1 = 24, y0 = 0, y1 = 1, yref = "paper", line = list(width = 0),
           fillcolor = "rgba(35,72,95,0.07)", layer = "below")),
    annotations = list(list(x = 14, y = 1.02, yref = "paper", text = "Shaded: 22:00-05:59  ·  bars: hourly gap",
      showarrow = FALSE, font = list(size = 10.5, color = muted))))
  out <- list(quad, map, gaps, sweep, rank, clock)
  attr(out, "summary") <- s
  out
}
