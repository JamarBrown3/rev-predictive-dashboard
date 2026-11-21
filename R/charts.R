# The two plotly charts. Colors come from REV's light theme in tokens.css.
# Solid vs dashed lines also tell actual from forecast, so color isn't the
# only clue.

REV_BLUE <- "#2a78d6" # --series-1: actual sales
REV_RUBY <- "#b0103f" # --ruby-text: the forecast
REV_AMBER <- "#c98500" # one-off event days
REV_TEXT <- "#3d4b5c" # --text-2: axis labels

# Shared look for both charts: dollar axis, legend underneath, no toolbar.
rev_layout <- function(chart) {
  chart |>
    plotly::layout(
      xaxis = list(title = "", tickformat = "%b %e", fixedrange = TRUE),
      yaxis = list(title = "", tickprefix = "$", tickformat = ",.0f",
                   rangemode = "tozero", fixedrange = TRUE),
      legend = list(orientation = "h", x = 0, y = -0.15),
      font = list(family = "Schibsted Grotesk, system-ui, sans-serif", color =
                    REV_TEXT),
      hoverlabel = list(align = "left"),
      paper_bgcolor = "rgba(0,0,0,0)",
      plot_bgcolor = "rgba(0,0,0,0)",
      margin = list(l = 10, r = 10, t = 10, b = 10)
    ) |>
    plotly::config(displayModeBar = FALSE)
}

# Chart 1: the 60 real days, then the forecast with its likely range.
forecast_chart <- function(days, ahead, skip_events = TRUE, level = 80) {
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
      fillcolor = "rgba(176, 16, 63, 0.15)", line = list(width = 0),
      hoverinfo = "skip"
    ) |>
    plotly::add_lines(
      data = days, x = ~date, y = ~revenue, name = "Actual sales",
      line = list(color = REV_BLUE, width = 2),
      text = ~tip, hovertemplate = "%{text}<extra></extra>"
    ) |>
    plotly::add_lines(
      data = ahead, x = ~date, y = ~forecast, name = "Forecast",
      line = list(color = REV_RUBY, width = 2, dash = "dash"),
      text = ~tip, hovertemplate = "%{text}<extra></extra>"
    ) |>
    plotly::add_markers(
      data = events, x = ~date, y = ~revenue, name = "One-off event",
      marker = list(color = REV_AMBER, size = 10, symbol = "diamond"),
      text = ~tip, hovertemplate = "%{text}<extra></extra>"
    ) |>
    rev_layout()
}

# Chart 2: the test. What the forecast said vs what really happened.
accuracy_chart <- function(accuracy) {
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
      line = list(color = REV_BLUE, width = 2),
      hovertemplate = "%{text}<extra></extra>"
    ) |>
    plotly::add_lines(
      y = ~predicted, name = "What the forecast said",
      line = list(color = REV_RUBY, width = 2, dash = "dash"),
      hovertemplate = "%{text}<extra></extra>"
    ) |>
    rev_layout()
}
