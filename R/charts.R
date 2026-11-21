# The two plotly charts. Colors come from REV's tokens.css, light and dark.
# Solid vs dashed lines also tell actual from forecast, so color isn't the
# only clue.

# Each color has a light and a dark version, because a color that reads well
# on white can disappear on night blue. The names after # are REV's tokens.
chart_colors <- function(dark = FALSE) {
  if (dark) {
    list(
      actual = "#3987e5",                    # --series-1
      forecast = "#ff7a9c",                  # --ruby-text
      band = "rgba(255, 122, 156, 0.18)",    # the forecast color, see-through
      event = "#c98500",                     # --series-4
      text = "#b4c1d1",                      # --text-2
      grid = "#26354a",                      # --grid
      tip_bg = "#1e2b3d",                    # --surface-2
      tip_border = "#3b4d68",                # --axis
      tip_text = "#e9eef5"                   # --text
    )
  } else {
    list(
      actual = "#2a78d6",
      forecast = "#b0103f",
      band = "rgba(176, 16, 63, 0.15)",
      event = "#c98500",
      text = "#3d4b5c",
      grid = "#e3e8ee",
      tip_bg = "#ffffff",
      tip_border = "#c3ccd7",
      tip_text = "#121b28"
    )
  }
}

# Shared look for both charts: dollar axis, legend underneath, no toolbar.
rev_layout <- function(chart, colors) {
  chart |>
    plotly::layout(
      xaxis = list(title = "", tickformat = "%b %e", fixedrange = TRUE,
                   gridcolor = colors$grid),
      yaxis = list(title = "", tickprefix = "$", tickformat = ",.0f",
                   rangemode = "tozero", fixedrange = TRUE,
                   gridcolor = colors$grid, zerolinecolor = colors$grid),
      legend = list(orientation = "h", x = 0, y = -0.15),
      font = list(family = "Schibsted Grotesk, system-ui, sans-serif", color =
                    colors$text),
      hoverlabel = list(align = "left", bgcolor = colors$tip_bg,
                        bordercolor = colors$tip_border,
                        font = list(color = colors$tip_text)),
      paper_bgcolor = "rgba(0,0,0,0)",
      plot_bgcolor = "rgba(0,0,0,0)",
      margin = list(l = 10, r = 10, t = 10, b = 10)
    ) |>
    plotly::config(displayModeBar = FALSE)
}

# Chart 1: the 60 real days, then the forecast with its likely range.
forecast_chart <- function(days, ahead, skip_events = TRUE, level = 80, dark = FALSE) {
  colors <- chart_colors(dark)
  event_note <- if (skip_events) "one-off, left out of the forecast" else "counted in the forecast"

  days$tip <- paste0(
    "<b>", nice_date(days$date), "</b><br>",
    "Sales ", money(days$revenue), " · ", format(days$orders, big.mark = ","), " orders",
    ifelse(is.na(days$event), "", paste0("<br>", days$event, " (", event_note, ")"))
  )
  ahead$tip <- ifelse(
    ahead$closed,
    paste0("<b>", nice_date(ahead$date), " (forecast)</b><br>Closed, $0"),
    paste0("<b>", nice_date(ahead$date), " (forecast)</b><br>",
           "About ", money(ahead$forecast), "<br>",
           "Likely ", money(ahead$low), " to ", money(ahead$high), " (", level,
           "%)")
  )

  events <- days[!is.na(days$event), ]

  plotly::plot_ly() |>
    plotly::add_ribbons(
      data = ahead, x = ~date, ymin = ~low, ymax = ~high,
      name = paste0("Likely range (", level, "%)"),
      fillcolor = colors$band, line = list(width = 0),
      hoverinfo = "skip"
    ) |>
    plotly::add_lines(
      data = days, x = ~date, y = ~revenue, name = "Actual sales",
      line = list(color = colors$actual, width = 2),
      text = ~tip, hovertemplate = "%{text}<extra></extra>"
    ) |>
    plotly::add_lines(
      data = ahead, x = ~date, y = ~forecast, name = "Forecast",
      line = list(color = colors$forecast, width = 2, dash = "dash"),
      text = ~tip, hovertemplate = "%{text}<extra></extra>"
    ) |>
    plotly::add_markers(
      data = events, x = ~date, y = ~revenue, name = "One-off event",
      marker = list(color = colors$event, size = 10, symbol = "diamond"),
      text = ~tip, hovertemplate = "%{text}<extra></extra>"
    ) |>
    rev_layout(colors)
}

# Chart 2: the test. What the forecast said vs what really happened.
accuracy_chart <- function(accuracy, dark = FALSE) {
  colors <- chart_colors(dark)
  off_by <- abs(accuracy$predicted - accuracy$actual)
  share <- ifelse(accuracy$actual > 0, paste0(" (", round(100 * off_by /
                                                            accuracy$actual),
                                              "%)"), "")

  accuracy$tip <- paste0(
    "<b>", nice_date(accuracy$date), "</b><br>",
    "Predicted ", money(accuracy$predicted), " · Actual ", money(accuracy$actual), "<br>",
    "Off by ", money(off_by), share,
    ifelse(is.na(accuracy$event), "", paste0("<br>", accuracy$event, " (one-off)"))
  )

  plotly::plot_ly(accuracy, x = ~date, text = ~tip) |>
    plotly::add_lines(
      y = ~actual, name = "What really happened",
      line = list(color = colors$actual, width = 2),
      hovertemplate = "%{text}<extra></extra>"
    ) |>
    plotly::add_lines(
      y = ~predicted, name = "What the forecast said",
      line = list(color = colors$forecast, width = 2, dash = "dash"),
      hovertemplate = "%{text}<extra></extra>"
    ) |>
    rev_layout(colors)
}
