noise_monthly_summary <- function(time) {
  by_type <- time[borough == "All NYC",
    .(calls = sum(N), night = sum(N[hour >= 22L | hour < 6L])), by = .(month, type)]
  month_days <- tabulate(calendar$month)
  by_type[, rate := calls / month_days[month]]
  overall <- by_type[, .(calls = sum(calls), night = sum(night), rate = sum(rate)), by = month][order(month)]
  overall[, `:=`(night_share = night / calls, night_per_day = night / month_days[month])]
  by_borough <- time[borough %in% borough_order,
    .(calls = sum(N), night = sum(N[hour >= 22L | hour < 6L])), by = .(borough, month)][order(month)]
  by_borough[, `:=`(rate = calls / month_days[month], night_share = night / calls)]
  borough_shift <- by_borough[month %in% 8:9, .(share_change = diff(night_share)), by = borough]

  # Month-over-month changes are additive on the daily-rate scale.
  pair <- overall[month %in% 8:9]
  gain <- diff(pair$rate)
  contributions <- by_type[month %in% 8:9][order(month),
    .(change = diff(rate)), by = type][order(-change)]
  stopifnot(isTRUE(all.equal(sum(contributions$change), gain)))
  list(by_type = by_type, overall = overall, pair = pair, gain = gain,
       by_borough = by_borough, borough_shift = borough_shift,
       residential_share = contributions[type == "Residential", change] / gain)
}

noise_profile_data <- function(time, tr) {
  # One observation is a borough x noise-type pair; never sum All NYC twice.
  observations <- time[borough %in% borough_order]
  exposure <- calendar[, .N, by = month][order(month)]$N
  weekend_days <- calendar[weekday >= 6L, .N]
  weekday_days <- calendar[weekday < 6L, .N]
  population <- tr[, .(residents = sum(population, na.rm = TRUE)), by = borough]
  summary <- observations[, .(calls = sum(N),
    night = sum(N[hour >= 22L | hour < 6L]),
    day = sum(N[hour >= 6L & hour < 22L]),
    weekend = sum(N[weekday >= 6L]), weekday = sum(N[weekday < 6L])),
    by = .(borough, type)]
  months <- observations[, .(calls = sum(N)), by = .(borough, type, month)]
  months <- months[CJ(borough = borough_order, type = noise_types, month = 1:12),
                   on = .(borough, type, month)]
  months[is.na(calls), calls := 0]
  months[, daily := calls / exposure[month]]
  variation <- months[, .(monthly_cv = sd(daily) / mean(daily)), by = .(borough, type)]
  summary <- merge(merge(summary, population, by = "borough"), variation, by = c("borough", "type"))
  summary[, `:=`(annual_rate = calls / residents * 1000,
    night_multiplier = (night / 8) / (day / 16),
    weekend_multiplier = (weekend / weekend_days) / (weekday / weekday_days),
    color_id = match(type, noise_types) - 1L)]
  setorder(summary, color_id, borough)
  stopifnot(nrow(summary) == 25L, !anyDuplicated(summary[, .(borough, type)]),
    all(is.finite(as.matrix(summary[, .(annual_rate, night_multiplier, weekend_multiplier, monthly_cv)]))))
  summary
}

noise_bubble_labels <- function(profiles) {
  # Representative examples, not a ranking of the 25 groups.
  specs <- list(
    list(borough = "Bronx", type = "Residential", label = "Bronx · Residential", ax = 22, ay = 38),
    list(borough = "Queens", type = "Commercial", label = "Queens · Commercial", ax = -12, ay = 30),
    list(borough = "Staten Island", type = "Commercial", label = "Staten I. · Commercial", ax = -38, ay = -15),
    list(borough = "Manhattan", type = "Other noise", label = "Manhattan · Other noise", ax = 42, ay = 35))
  Filter(Negate(is.null), lapply(specs, function(spec) {
    row <- profiles[borough == spec$borough & type == spec$type]
    if (!nrow(row)) return(NULL)
    list(x = row$night_multiplier, y = row$weekend_multiplier, text = spec$label,
      showarrow = TRUE, ax = spec$ax, ay = spec$ay, arrowhead = 0, arrowwidth = 1,
      arrowcolor = noise_colors[[spec$type]], font = list(size = 10, color = noise_colors[[spec$type]]),
      bgcolor = "rgba(255,255,255,0.88)", borderpad = 2)
  }))
}

noise_widgets <- function(d, monthly_summary = noise_monthly_summary(d$time),
                          profiles = noise_profile_data(d$time, d$tr),
                          audit = noise_hotspot_summary(d$tr)) {
  pop <- d$tr[, .(residents = sum(population, na.rm = TRUE)), by = borough]
  mix <- d$time[borough != "All NYC", .(calls = sum(N)), by = .(borough, type)]
  mix[, share := calls / sum(calls), by = borough]
  mix[pop, rate := i.residents, on = "borough"]
  mix[, rate := calls / rate * 1000]
  stack <- plotly::plot_ly()
  for (label in noise_types) {
    sub <- mix[type == label][match(borough_order, borough)]
    stack <- plotly::add_bars(stack, x = sub$borough, y = sub$share, name = label,
      marker = list(color = noise_colors[[label]]), customdata = show_n(sub$calls),
      hovertemplate = "%{x}<br>%{y:.1%}<br>%{customdata} requests<extra>%{fullData.name}</extra>")
  }
  stack <- finish(stack, "b-noise-mix", "", "Share of 311 noise requests", TRUE, bottom = 80,
                  y_options = list(tickformat = ".0%"), barmode = "stack")
  # Bubble area, rather than radius, is proportional to annual reporting intensity.
  size_reference <- 2 * max(profiles$annual_rate) / 44^2
  rates <- plotly::plot_ly()
  for (label in noise_types) {
    sub <- profiles[type == label]
    detail <- paste0(sub$borough, " · ", sub$type,
      "<br>Night/day hourly ratio: ", sprintf("%.2f×", sub$night_multiplier),
      "<br>Weekend/weekday daily ratio: ", sprintf("%.2f×", sub$weekend_multiplier),
      "<br>Annual reports / 1,000: ", sprintf("%.1f", sub$annual_rate),
      "<br>Monthly CV: ", sprintf("%.3f", sub$monthly_cv),
      "<br>", show_n(sub$calls), " reports · ", show_n(sub$residents), " ACS residents")
    rates <- plotly::add_markers(rates, x = sub$night_multiplier, y = sub$weekend_multiplier,
      name = label, customdata = paste(sub$borough, sub$type, sep = "|"), text = detail,
      marker = list(size = sub$annual_rate, sizemode = "area", sizeref = size_reference,
        color = noise_colors[[label]], opacity = .78, line = list(color = "#FFFFFF", width = 1.2)),
      selected = list(marker = list(opacity = 1)), unselected = list(marker = list(opacity = .12)),
      hovertemplate = "%{text}<extra></extra>")
  }
  reference_lines <- list(
    list(type = "line", x0 = 1, x1 = 1, y0 = 0, y1 = 1, yref = "paper",
         line = list(color = "#A6B9BE", width = 1.2, dash = "dot")),
    list(type = "line", y0 = 1, y1 = 1, x0 = 0, x1 = 1, xref = "paper",
         line = list(color = "#A6B9BE", width = 1.2, dash = "dot")))
  rates <- finish(rates, "b-noise-bubble", "Night / day hourly ratio (×)",
    "Weekend / weekday daily ratio (×)", TRUE, left = 74, bottom = 65,
    x_options = list(range = c(0, 4.9), dtick = 1),
    y_options = list(range = c(.45, 3.2), dtick = .5), shapes = reference_lines,
    annotations = noise_bubble_labels(profiles), dragmode = "select")
  rates <- plotly::config(rates, modeBarButtonsToRemove = list("lasso2d"))
  tracts <- d$tr[is.finite(night_rate)]
  tracts[, borough_share := night_count / sum(night_count), by = borough]
  map_labels <- paste0(tracts$label, "<br>", tracts$NTA,
    "<br>", sprintf("%.1f", tracts$night_rate), " late-night reports per 1,000 residents",
    "<br>", show_n(tracts$night_count), " late-night reports in 2024",
    "<br>", show_n(tracts$population), " ACS residents",
    "<br>", sprintf("%.2f%%", 100 * tracts$borough_share), " of eligible borough night reports")
  noise_map <- geo_map(d, "b-noise-map", setNames(tracts$night_rate, tracts$GEOID),
    "Late-night reports / 1,000", setNames(map_labels, tracts$GEOID),
    bins = c(0, 10, 25, 50, 100, Inf),
    bin_colors = c("#12354A", "#146B9B", "#139FC5", "#2BD6CE", "#B6FA62"),
    missing_color = "#27303C", border_color = "#101923", highlight_color = "#FFFFFF",
    linked = list(plot = "b-noise-tract-box"))
  hotspot <- tracts[GEOID == "36005042000"]
  hotspot_geometry <- sf::st_transform(d$shapes[d$shapes$geoid == hotspot$GEOID, ], 2263)
  hotspot_point <- sf::st_coordinates(sf::st_transform(suppressWarnings(sf::st_point_on_surface(hotspot_geometry)),4326))
  noise_map <- leaflet::addCircleMarkers(noise_map,lng=hotspot_point[1,1],lat=hotspot_point[1,2],
    radius=8,color="#FFFFFF",weight=2,fill=FALSE,
    label=htmltools::HTML(paste0("Audited tract 042000<br>",show_n(hotspot$night_count),
      " night reports<br>",sprintf("%.1f%%",100*hotspot$night_count/sum(tracts[borough=="Bronx",night_count])),
      " of eligible Bronx night reports")))
  noise_map <- leaflet::addLabelOnlyMarkers(noise_map,
    lng = c(-73.882, -73.954, -73.970, -73.805, -74.155),
    lat = c(40.862, 40.647, 40.783, 40.744, 40.580), label = borough_order,
    labelOptions = leaflet::labelOptions(noHide = TRUE, direction = "center", textOnly = TRUE,
      className = "b-borough-map-label"))
  noise_map <- htmlwidgets::onRender(noise_map, "function(el, x) {
    this.eachLayer(layer => {
      if (layer instanceof L.CircleMarker && layer.options.radius === 8) {
        layer.on('click', () => document.dispatchEvent(new CustomEvent('nyc-tract-select',
          {detail: {id: '36005042000', map: el.id, plot: 'b-noise-tract-box'}})));
      }
    });
  }")
  tract_box <- plotly::plot_ly()
  for (borough_name in borough_order) {
    area <- tracts[borough == borough_name]
    color <- boro_colors[[borough_name]]
    tract_box <- plotly::add_boxplot(tract_box, x = area$borough, y = area$night_rate,
      name = borough_name, text = area$label, customdata = area$GEOID, boxpoints = "outliers",
      marker = list(color = color, size = 4, opacity = .65), line = list(color = color, width = 1.5),
      fillcolor = grDevices::adjustcolor(color, alpha.f = .19))
  }
  # A separate marker can show any map-selected tract, including non-outliers.
  tract_box <- plotly::add_markers(tract_box, x = hotspot$borough, y = hotspot$night_rate,
    customdata = hotspot$GEOID,
    text = paste0(hotspot$label, "<br>", show_n(hotspot$night_count), " night reports<br>",
      show_n(hotspot$population), " ACS residents<br>",
      sprintf("%.1f%%", 100 * hotspot$borough_share), " of eligible borough night reports"),
    name = "Selected tract", showlegend = FALSE,
    marker = list(symbol = "diamond-open", size = 14, color = "#E69A31", line = list(width = 2.5)),
    hovertemplate = "%{text}<br>%{y:.1f} reports / 1,000<extra></extra>", visible = FALSE)
  short_borough <- c("Bronx", "Brooklyn", "Manhattan", "Queens", "Staten Is.")
  tract_n <- tracts[, .N, by = borough][match(borough_order, borough), N]
  tract_box <- finish(tract_box, "b-noise-tract-box", "", "Late-night requests per 1,000",
    bottom = 70, x_options = list(categoryorder = "array", categoryarray = borough_order,
      tickmode = "array", tickvals = borough_order,
      ticktext = paste0(short_borough, "<br>n = ", tract_n), tickangle = 0),
    y_options = list(type = "log", tickvals = c(1, 5, 10, 50, 100, 500, 1000, 5000),
      ticktext = c("1", "5", "10", "50", "100", "500", "1,000", "5,000")))

  initial <- period_data(d, "All types")
  clock <- plotly::plot_ly(type = "heatmap", x = 0:23, y = 1:7,
    z = matrix(initial$rate, nrow = 7L, byrow = TRUE), colorscale = "YlGnBu", reversescale = TRUE, xgap = 1, ygap = 2,
    colorbar = list(title = list(text = "Reports/day", side = "top"), thickness = 10),
    hovertemplate = "%{x}:00<br>%{z:.1f} per day of this weekday<extra></extra>")
  clock <- finish(clock, "b-noise-clock", "Local hour", "Day of week",
    x_options = list(tickmode = "linear", dtick = 3, fixedrange = TRUE),
    y_options = list(tickvals = 1:7, ticktext = weekdays_short, range = c(7.5, .5), fixedrange = TRUE))
  hour <- plotly::plot_ly()
  for (period in c("Weekdays", "Weekend", "Selected day")) {
    day_idx <- if (period == "Weekend") 6:7 else 1:5
    weights <- calendar[, .N, by = weekday][match(1:7, weekday), N]
    ag <- initial[weekday %in% day_idx, .(rate = sum(calls) / sum(weights[day_idx])), by = hour][order(hour)]
    hour <- plotly::add_trace(hour, type = "scatter", mode = "lines", x = ag$hour, y = ag$rate, name = period,
      line = list(color = c(Weekdays = navy, Weekend = teal, `Selected day` = clay)[[period]], width = 2.5),
      visible = period != "Selected day",
      hovertemplate = "%{x}:00<br>%{y:.1f} requests<extra>%{fullData.name}</extra>")
  }
  night_bands <- lapply(list(c(-.5, 5.5), c(21.5, 23.5)), function(bounds) {
    list(type = "rect", x0 = bounds[1], x1 = bounds[2], y0 = 0, y1 = 1, yref = "paper",
      fillcolor = "#E8F3EF", layer = "below", line = list(width = 0))
  })
  hour <- finish(hour, "b-noise-hour", "Local hour", "Requests per calendar day", TRUE, bottom = 80,
    x_options = list(dtick = 3, range = c(-.5, 23.5)), y_options = list(rangemode = "tozero"),
    shapes = night_bands)
  annual <- monthly_summary$by_type
  overall <- monthly_summary$overall
  pair <- monthly_summary$pair
  gain <- monthly_summary$gain
  monthly <- plotly::plot_ly()
  night <- plotly::plot_ly()
  monthly <- plotly::add_lines(monthly, x = overall$month, y = overall$rate, name = "All requests",
    line = list(color = navy, width = 3.2),
    hovertemplate = "%{y:,.0f} per day<extra>All requests</extra>")
  night <- plotly::add_lines(night, x = overall$month, y = overall$night_share, name = "All requests",
    line = list(color = navy, width = 3.2),
    text = paste0("Excl. 042000: ", show_pct(audit$excluded_curve$night_share),
      " · ", show_n(audit$excluded_curve$night_per_day), " night reports/day"),
    hovertemplate = "%{y:.1%} at 22:00–05:59<br>%{text}<extra>All requests</extra>")
  for (label in noise_types) {
    ag <- annual[type == label][order(month)]
    monthly <- plotly::add_trace(monthly, type = "scatter", mode = "lines+markers", x = ag$month, y = ag$rate,
      name = label, customdata = ag$month, line = list(color = noise_colors[[label]], width = 2.4),
      marker = list(size = 5, color = noise_colors[[label]]),
      text = if (label == "Residential") paste0("Excl. 042000: ",
        sprintf("%.1f", audit$excluded_residential$rate), " residential reports/day") else rep("", 12),
      hovertemplate = "%{y:.1f} per day<br>%{text}<extra>%{fullData.name}</extra>")
    night <- plotly::add_trace(night, type = "scatter", mode = "lines+markers", x = ag$month, y = ag$night/ag$calls,
      name = label, customdata = ag$month, line = list(color = noise_colors[[label]], width = 2.4), marker = list(size = 5, color = noise_colors[[label]]),
      hovertemplate = "%{y:.1%} at 22:00–05:59<extra>%{fullData.name}</extra>")
  }
  excluded <- audit$excluded_curve
  monthly <- plotly::add_trace(monthly, type = "scatter", mode = "lines", x = excluded$month,
    y = excluded$rate, name = "Excl. 042000",
    line = list(color = "#6D737B", width = 2.8, dash = "dash"),
    hovertemplate = "%{y:,.0f} per day<extra>Excl. tract 042000</extra>")
  monthly <- plotly::add_markers(monthly, x = pair$month, y = pair$rate, name = "Aug–Sep",
    marker = list(color = navy, size = 9, line = list(color = paper, width = 1.5)),
    showlegend = FALSE, hoverinfo = "skip")
  night <- plotly::add_markers(night, x = pair$month, y = pair$night_share, name = "Aug–Sep",
    marker = list(color = navy, size = 9, line = list(color = paper, width = 1.5)),
    showlegend = FALSE, hoverinfo = "skip")

  ticks <- list(type = "linear", tickmode = "array", tickvals = 1:12, ticktext = month.abb,
                range = c(.7, 12.3))
  band <- list(type = "rect", x0 = 7.65, x1 = 9.35, y0 = 0, y1 = 1, yref = "paper",
    fillcolor = "#E8F3EF", layer = "below", line = list(width = 0))
  volume_label <- list(x = 9, y = pair[month == 9, rate], text = paste0("Sep · +", show_n(gain), "/day"),
    showarrow = TRUE, arrowcolor = navy, ax = 42, ay = -24, font = list(color = navy, size = 12))
  excluded_labels <- lapply(c(6L, 9L), function(month_value) {
    row <- excluded[month == month_value]
    list(x = month_value, y = row$rate,
      text = paste0("Excl. ", month.abb[month_value], ": ", formatC(row$rate, format = "f", digits = 1, big.mark = ","), "/day"),
      showarrow = TRUE, arrowcolor = "#6D737B", ax = c(-24, 30)[match(month_value, c(6L, 9L))],
      ay = c(-30, 27)[match(month_value, c(6L, 9L))],
      font = list(color = "#6D737B", size = 11), bgcolor = paper, borderpad = 2)
  })
  volume_range <- c(0, max(overall$rate) * 1.17)
  night_labels <- lapply(seq_len(nrow(pair)), function(i) {
    list(x = pair$month[i], y = pair$night_share[i],
      text = paste0(show_pct(pair$night_share[i]), "<br>", show_n(pair$night_per_day[i]), " per night"),
      showarrow = TRUE, arrowcolor = navy, ax = c(-23, 22)[i], ay = c(-33, 33)[i],
      font = list(color = navy, size = 12), bgcolor = paper, borderpad = 3)
  })

  monthly <- finish(monthly, "b-noise-month", "Month in 2024", "Requests per calendar day", TRUE,
    bottom = 79, x_options = ticks, y_options = list(range = volume_range, separatethousands = TRUE),
    shapes = list(band), annotations = c(list(volume_label), excluded_labels))
  night <- finish(night, "b-noise-night", "Month in 2024", "Late-night share of requests", TRUE, bottom = 82,
    x_options = ticks, y_options = list(tickformat = ".0%", range = c(0, 1)),
    shapes = list(band), annotations = night_labels)

  list(stack, rates, clock, hour, monthly, night, tract_box, noise_map)
}

# Sensitivity uses the same downloaded snapshot and includes unmatched events in city totals.
noise_hotspot_summary <- function(tr) {
  monthly <- fread('data/noise-tract-month-type.csv',colClasses=c(GEOID='character'))
  record_audit <- fread('data/noise-hotspot-record-audit.csv')
  scenarios <- list('All records' = monthly,
                    'Exclude tract 042000' = monthly[is.na(GEOID) | GEOID != '36005042000'])
  days <- tabulate(calendar$month)
  summary <- rbindlist(lapply(scenarios,function(x) {
    m <- x[,.(calls=sum(calls),night=sum(night)),by=month][order(month)]
    m[,`:=`(daily=calls/days[month],night_daily=night/days[month],share=night/calls)]
    p <- m[month%in%8:9]
    residential <- x[month%in%8:9 & type=='Residential',.(daily=sum(calls)/days[month[1]]),by=month][order(month)]
    data.table(peak=month.name[m[which.max(daily),month]],increase=diff(p$daily),
      residential_share=diff(residential$daily)/diff(p$daily),
      aug_night=p$night_daily[1],sep_night=p$night_daily[2],aug_share=p$share[1],sep_share=p$share[2])
  }),idcol='sample')
  excluded_curve <- scenarios[[2]][, .(calls = sum(calls), night = sum(night)), by = month][order(month)]
  excluded_curve[, `:=`(rate = calls / days[month], night_per_day = night / days[month],
                        night_share = night / calls)]
  excluded_residential <- scenarios[[2]][type == "Residential", .(calls = sum(calls)), by = month][order(month)]
  excluded_residential[, rate := calls / days[month]]
  excluded_borough <- scenarios[[2]][borough %in% borough_order,
    .(calls = sum(calls), night = sum(night)), by = .(borough, month)][order(borough, month)]
  excluded_borough[, `:=`(night_share = night / calls, night_per_day = night / days[month])]
  eligible <- tr[is.finite(night_rate)]
  hotspot <- eligible[GEOID=='36005042000']
  bronx <- eligible[borough=='Bronx']
  boro_table <- rbindlist(lapply(c(FALSE,TRUE),function(exclude) {
    x <- bronx[!exclude | GEOID!='36005042000']
    data.table(sample=if(exclude)'Exclude tract 042000' else 'All eligible Bronx tracts',tracts=nrow(x),
      reports=sum(x$night_count),residents=sum(x$population),
      rate=1000*sum(x$night_count)/sum(x$population),median=median(x$night_rate))
  }))
  ratios <- rbindlist(lapply(scenarios,function(x) {
    x[borough=='Bronx',.(night=sum(night),day=sum(calls-night)),by=type][,ratio:=2*night/day]
  }),idcol='sample')
  ratio_comparison <- dcast(ratios,type~sample,value.var='ratio')
  list(monthly=summary,excluded_curve=excluded_curve,excluded_residential=excluded_residential,
       excluded_borough=excluded_borough,bronx=boro_table,ratios=ratio_comparison,hotspot=hotspot,record_audit=record_audit,
       bronx_share=hotspot$night_count/sum(bronx$night_count),
       coordinate_share=record_audit[metric=='largest_coordinate_count',value]/record_audit[metric=='all_reports',value])
}
