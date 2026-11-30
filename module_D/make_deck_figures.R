# ---- Part D slide figures ------------------------------------------------
# Static versions of the six Part D charts. The dashboard uses the interactive
# plotly and leaflet widgets defined in module_D/visualizations.R; the deck needs
# fixed images instead, so this script renders the same numbers as PNG files.
#
# Run from the repository root:
#   Rscript module_D/make_deck_figures.R
#
# Writes six PNGs into module_D/figures/. Needs data.table, ggplot2, scales and
# sf, plus the shared pipeline in scripts/.
.libPaths(c("D:/DATA/dsh/data/学习/大三/_Rlib", .libPaths()))
suppressPackageStartupMessages({
  library(data.table); library(ggplot2); library(scales); library(sf); library(grid)
})
OUT <- file.path("module_D", "figures")
dir.create(OUT, showWarnings = FALSE)
source("scripts/analysis.R"); source("scripts/widgets.R"); source("module_D/visualizations.R")
nyc <- load_analysis(); s <- pair_summary(nyc)

PAPER <- "#F6F3EA"; NAVY <- "#1B4F72"; TEAL <- "#C0552B"; CLAY <- "#7D3C98"; MUTED <- "#5A6B75"
GOLD <- "#C9A227"; INK <- "#152224"

PAPER <- "#F6F3EA"; NAVY <- "#1B4F72"; TEAL <- "#C0552B"; CLAY <- "#7D3C98"; MUTED <- "#5A6B75"
GOLD <- "#C9A227"; INK <- "#152224"
th <- theme_minimal(base_size = 10, base_family = "sans") +
  theme(plot.background = element_rect(fill = PAPER, colour = NA),
        panel.background = element_rect(fill = PAPER, colour = NA),
        panel.grid.minor = element_blank(),
        panel.grid.major = element_line(colour = "#E2DACA", linewidth = 0.35),
        axis.text = element_text(colour = MUTED, size = 8.5),
        axis.title = element_text(colour = MUTED, size = 9),
        plot.title = element_text(colour = INK, size = 11, face = "bold"),
        legend.position = "none", plot.margin = margin(8, 14, 6, 8))

# ================= D2 a: three ECDFs with rug and p90 labels
mk <- function(v, nm, col) data.table(x = pmax(v, 1e-3) / median(v), name = nm, col = col)
d <- rbind(mk(s$pairs$night_gap, "Late-night requests", NAVY),
           mk(s$pairs$nypd_gap, "NYPD reports", TEAL),
           mk(s$pairs$station_gap, "Rail distance", "#1E8449"))
p <- ggplot(d, aes(x, colour = name)) +
  stat_ecdf(linewidth = 0.9, geom = "line", pad = FALSE) +
  geom_segment(data = d[, .(x = quantile(x, .5)), by = name],
               aes(x = x, xend = x, y = -0.012, yend = 0.012, colour = name),
               linewidth = 0.5, alpha = 0.55) +
  annotate("segment", x = 1, xend = 1, y = 0, yend = 1, colour = MUTED, linetype = "12", linewidth = 0.45) +
  annotate("segment", x = 0, xend = 1, y = 0.9, yend = 0.9, colour = MUTED, linetype = "12", linewidth = 0.45) +
  annotate("text", x = 0.06, y = 0.93, label = "90% of pairs", hjust = 0, size = 2.8, colour = MUTED) +
  annotate("text", x = 1.3, y = 0.55, label = "1x = typical gap", hjust = 0, size = 2.8, colour = MUTED) +
  geom_point(data = d[, .(x = quantile(x, .9), y = 0.9), by = .(name, col)],
             aes(x, y, colour = name), size = 2.8, show.legend = FALSE) +
  annotate("text", x = 1.25, y = 0.20, hjust = 0, size = 2.8, colour = MUTED, lineheight = 1.0,
           label = "90th percentile\n4.0x  ·  4.4x  ·  5.9x") +
  scale_colour_manual(values = c("Late-night requests" = NAVY, "NYPD reports" = TEAL,
                                 "Rail distance" = "#1E8449")) +
  scale_x_log10(breaks = c(1, 3, 10, 30, 100),
                labels = c("1x", "3x", "10x", "30x", "100x")) +
  scale_y_continuous(labels = percent, limits = c(-0.03, 1.02), breaks = seq(0, 1, .25)) +
  labs(title = "How unequal pairs are, on three measures",
       x = "Gap inside the pair, relative to its typical size", y = "Share of pairs at or below") +
  th + theme(legend.position = c(0.03, 0.30), legend.justification = c(0, 0.5),
             legend.direction = "vertical", legend.title = element_blank(),
             legend.text = element_text(size = 8, colour = MUTED),
             legend.background = element_blank(), legend.key.size = unit(0.32, "cm"))
ggsave(file.path(OUT, "d2-gaps.png"), p, width = 5.6, height = 3.1, dpi = 200, bg = PAPER)

# ================= D3 a: percentile placement
base <- as.data.table(ecdf_points(s$pairs$night_gap, n = 260))
rug <- quantile(s$pairs$night_gap, probs = seq(0.004, 0.996, length.out = 260))
p3 <- ggplot(base, aes(x, y)) +
  annotate("rect", xmin = s$example$night_gap, xmax = max(base$x) * 1.35,
           ymin = 0, ymax = 1, fill = CLAY, alpha = 0.07) +
  geom_segment(data = data.table(x = rug), aes(x = x, xend = x, y = -0.025, yend = 0.025),
               colour = NAVY, alpha = 0.28, linewidth = 0.28, inherit.aes = FALSE) +
  geom_line(colour = NAVY, linewidth = 1.0) +
  geom_segment(aes(x = s$example$night_gap, xend = s$example$night_gap, y = 0, yend = 0.9),
               colour = CLAY, linetype = "22", linewidth = 0.5) +
  geom_point(aes(x = s$example$night_gap, y = 0.9), shape = 23, size = 3.0,
             fill = CLAY, colour = "white", stroke = 0.8) +
  annotate("text", x = s$example$night_gap * 0.72, y = 1.05, hjust = 1, vjust = 0.4,
           label = "Crown Heights South vs Canarsie", colour = "#B5432B", size = 2.8, fontface = "bold") +
  annotate("text", x = s$example$night_gap * 0.72, y = 0.95, hjust = 1,
           label = "61.7 per 1,000 = 90th percentile", colour = "#B5432B", size = 2.8) +
  annotate("text", x = s$example$night_gap * 1.12, y = 0.22, hjust = 0,
           label = "widest 10%\nof pairs", colour = "#B5432B", size = 2.7, lineheight = 0.9) +
  scale_x_log10(breaks = c(0.5, 1, 2, 5, 10, 25, 50, 100),
                labels = c("0.5", "1", "2", "5", "10", "25", "50", "100")) +
  scale_y_continuous(labels = percent, limits = c(-0.03, 1.10), breaks = seq(0, 1, .25)) +
  labs(title = "Where one pair sits among 88,183 same-rent pairs",
       x = "Night-report gap inside the pair (log scale)", y = "Share of pairs at or below") + th
ggsave(file.path(OUT, "d3-rank.png"), p3, width = 5.6, height = 3.1, dpi = 200, bg = PAPER)

# ================= D3 b: hourly curves + gap panel
rows <- s$example_rows
hour <- nyc$tract_hour[GEOID %in% rows$GEOID]
hour <- hour[CJ(GEOID = rows$GEOID, hour = 0:23), on = .(GEOID, hour)]
hour[is.na(N), N := 0L]
hour[, rate := 1000 * N / rows$population[match(GEOID, rows$GEOID)]]
hour[, tract := rows$label[match(GEOID, rows$GEOID)]]
w <- dcast(hour, hour ~ tract, value.var = "rate")
setnames(w, c("hour", "a", "b"))
w[, gap := a - b]
night <- data.table(xmin = c(-0.5, 21.5), xmax = c(5.5, 23.5))
peakh <- w[which.max(gap)]
top <- ggplot(w) +
  geom_rect(data = night, aes(xmin = xmin, xmax = xmax, ymin = -Inf, ymax = Inf),
            fill = NAVY, alpha = 0.06, inherit.aes = FALSE) +
  geom_ribbon(aes(hour, ymin = b, ymax = a), fill = CLAY, alpha = 0.13) +
  geom_segment(aes(x = hour, xend = hour, y = b, yend = a,
                   colour = hour >= 22 | hour < 6), linewidth = 0.4, alpha = 0.55) +
  geom_line(aes(hour, a), colour = "#1E8449", linewidth = 0.95) +
  geom_line(aes(hour, b), colour = CLAY, linewidth = 0.95) +
  scale_colour_manual(values = c(`FALSE` = NAVY, `TRUE` = CLAY)) +
  annotate("text", x = peakh$hour - 0.6, y = peakh$a + 1.2, label = "widest at 22:00",
           hjust = 1, colour = CLAY, size = 2.9, fontface = "bold") +
  annotate("text", x = 20.4, y = 24.2, label = "Crown Heights South  ·  375 m",
           hjust = 1, colour = "#1E8449", size = 2.8, fontface = "bold") +
  annotate("text", x = 1.2, y = 24.2, label = "Canarsie  ·  1,077 m",
           hjust = 0, colour = CLAY, size = 2.8, fontface = "bold") +
  scale_x_continuous(breaks = seq(0, 24, 3), limits = c(0, 23.4)) +
  scale_y_continuous(limits = c(0, 31), breaks = c(0, 10, 20, 30)) +
  labs(title = "Same rent, different hours", y = "Requests per 1,000") +
  th + theme(axis.title.x = element_blank(), axis.text.x = element_blank(),
             panel.grid.major.x = element_blank(), plot.margin = margin(8, 14, 0, 8))
bot <- ggplot(w) +
  geom_rect(data = night, aes(xmin = xmin, xmax = xmax, ymin = -Inf, ymax = Inf),
            fill = NAVY, alpha = 0.06, inherit.aes = FALSE) +
  geom_col(aes(hour, gap, fill = hour >= 22 | hour < 6), width = 0.72) +
  scale_fill_manual(values = c(`FALSE` = "#9CC3BE", `TRUE` = CLAY)) +
  scale_x_continuous(breaks = seq(0, 24, 3), limits = c(0, 23.4)) +
  labs(x = "Local hour", y = "Difference") +
  th + theme(panel.grid.major.x = element_blank(), plot.margin = margin(2, 14, 6, 8))
png(file.path(OUT, "d3-hour.png"), width = 1120, height = 620, res = 200, bg = PAPER)
grid.newpage()
pushViewport(viewport(layout = grid.layout(2, 1, heights = unit(c(0.63, 0.37), "npc"))))
print(top, vp = viewport(layout.pos.row = 1))
print(bot, vp = viewport(layout.pos.row = 2))
dev.off()
cat("written:", paste(list.files(OUT), collapse = ", "), "\n")

# ---- D2: how the answer moves when the rent window is swept ---------------
windows <- seq(25, 250, by = 25)
res <- data.table::rbindlist(lapply(windows, function(w) {
  q <- pair_gaps(nyc, w)$night_gap
  data.table::data.table(window = w, pairs = length(q), median = median(q),
    p75 = as.numeric(quantile(q, .75)), p90 = as.numeric(quantile(q, .9)))
}))
top <- ggplot(res) +
  geom_line(aes(window, p90), colour = NAVY, linewidth = 0.9) +
  geom_line(aes(window, p75), colour = TEAL, linewidth = 0.9) +
  geom_line(aes(window, median), colour = "#1E8449", linewidth = 0.9) +
  geom_point(aes(window, p90), colour = NAVY, size = 1.8) +
  geom_point(aes(window, p75), colour = TEAL, size = 1.8) +
  geom_point(aes(window, median), colour = "#1E8449", size = 1.8) +
  annotate("text", x = 250, y = 61.7, label = "90th percentile 61.7", hjust = 1.05,
           vjust = -0.8, size = 2.7, colour = NAVY) +
  annotate("text", x = 250, y = 35.4, label = "75th  35.4", hjust = 1.05, vjust = -0.8,
           size = 2.7, colour = TEAL) +
  annotate("text", x = 250, y = 16.9, label = "median 16.9", hjust = 1.05, vjust = 1.8,
           size = 2.7, colour = "#1E8449") +
  scale_y_continuous(limits = c(0, 74), breaks = seq(0, 60, 20)) +
  scale_x_continuous(limits = c(15, 265), breaks = windows) +
  labs(title = "The answer does not move with the rent window", y = "Night-report gap") +
  th + theme(axis.title.x = element_blank(), axis.text.x = element_blank(),
             panel.grid.major.x = element_blank())
bot <- ggplot(res) +
  geom_col(aes(window, pairs / 1000), width = 16, fill = GOLD, alpha = 0.55) +
  scale_x_continuous(limits = c(15, 265), breaks = windows) +
  labs(x = "Largest rent difference allowed inside a pair ($)", y = "Pairs (thousands)") +
  th + theme(panel.grid.major.x = element_blank())
png(file.path(OUT, "d2-sweep.png"), width = 1120, height = 620, res = 200, bg = PAPER)
grid.newpage()
pushViewport(viewport(layout = grid.layout(2, 1, heights = unit(c(0.58, 0.42), "npc"))))
print(top, vp = viewport(layout.pos.row = 1))
print(bot, vp = viewport(layout.pos.row = 2))
dev.off()

# ---- D1: rent against late-night reporting, and the gap each tract can reach ----
# The four quadrant colours come from scripts/analysis.R so the static scatter and
# the dashboard stay identical.
dp <- copy(nyc$profile)
dp[, night_log := log1p(night_rate)]
fit <- stats::lowess(dp$rent, dp$night_log, f = 0.65)
a <- ggplot(dp, aes(rent, night_log, colour = quad)) +
  geom_point(size = 0.8, alpha = 0.7) +
  geom_vline(xintercept = nyc$rent_cut, colour = MUTED, linetype = "22", linewidth = 0.45) +
  geom_hline(yintercept = log1p(nyc$night_cut), colour = MUTED, linetype = "22", linewidth = 0.45) +
  geom_line(data = data.table(x = fit$x, y = fit$y), aes(x, y), inherit.aes = FALSE,
            colour = NAVY, linewidth = 0.85, linetype = "22") +
  scale_colour_manual(values = quad_colors) +
  scale_y_continuous(breaks = log1p(c(0, 5, 10, 25, 50, 100, 250, 500)),
                     labels = c(0, 5, 10, 25, 50, 100, 250, 500)) +
  scale_x_continuous(labels = dollar_format(prefix = "$", accuracy = 1)) +
  labs(x = "Median gross rent ($)", y = "Night requests / 1,000 (log scale)") +
  th + theme(legend.position = "top", legend.key.size = unit(0.3, "cm"),
             legend.text = element_text(size = 7.6)) +
  guides(colour = guide_legend(nrow = 2, byrow = TRUE, title = NULL,
                               override.aes = list(size = 1.5, alpha = 1)))
ggsave(file.path(OUT, "d1-scatter.png"), a, width = 5.6, height = 3.1, dpi = 200, bg = PAPER)

pairs <- pair_gaps(nyc, 100)
mg <- rbind(pairs[, .(GEOID = a, gap = night_gap)], pairs[, .(GEOID = b, gap = night_gap)])
mg <- mg[, .(gap_value = max(gap)), by = GEOID]
shp <- nyc$shapes
shp$gap_value <- mg$gap_value[match(shp$geoid, mg$GEOID)]
shp$band <- as.character(cut(shp$gap_value, breaks = c(-Inf, 10, 25, 50, 100, Inf),
                             labels = c("0-10", "10-25", "25-50", "50-100", "100+")))
shp$band[is.na(shp$gap_value)] <- "Missing"
shp$band <- factor(shp$band, levels = c("0-10", "10-25", "25-50", "50-100", "100+", "Missing"))
b <- ggplot(shp) +
  geom_sf(aes(fill = band), colour = "#FFFFFF", linewidth = 0.12) +
  scale_fill_manual(values = c("0-10" = "#E5F2EE", "10-25" = "#B9D9CC", "25-50" = "#75AEA5",
                               "50-100" = "#327B7A", "100+" = "#13434F", "Missing" = "#E4E8E5"),
                    drop = FALSE, name = "Largest late-night gap\nwithin a $100 rent band") +
  guides(fill = guide_legend(ncol = 1)) +
  theme_void(base_size = 10) +
  theme(plot.background = element_rect(fill = PAPER, colour = NA),
        panel.background = element_rect(fill = PAPER, colour = NA),
        legend.position = "right", legend.justification = "center",
        legend.title = element_text(colour = MUTED, size = 9),
        legend.text = element_text(colour = MUTED, size = 8.5),
        legend.key.size = unit(0.42, "cm"), plot.margin = margin(6, 6, 6, 6))
ggsave(file.path(OUT, "d1-map.png"), b, width = 4.4, height = 3.1, dpi = 220, bg = PAPER)
cat("Part D slide figures written to", OUT, "\n")
