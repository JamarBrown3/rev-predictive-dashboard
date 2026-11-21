# Turns forecast numbers into words people read: money, dates, the three
# "what happens next" sentences, and the tables under each chart.

# 2114.4 -> "$2,114"
money <- function(amount) {
  paste0("$", format(round(amount), big.mark = ",", trim = TRUE))
}

# 2026-10-31 -> "Sat, Oct 31"
nice_date <- function(date) {
  paste0(format(date, "%a, %b "), as.integer(format(date, "%d")))
}

# Three plain-English sentences. Written by rules, not AI: free, instant,
# and always matching the numbers on the page.
forecast_sentences <- function(name, days, ahead, error) {
  horizon <- nrow(ahead)
  total <- sum(ahead$forecast)
  recent <- tail(days, horizon)
  change <- (total - sum(recent$revenue)) / sum(recent$revenue)

  if (abs(change) < 0.02) {
    compared <- "about the same as"
  } else if (change > 0) {
    compared <- paste0(round(100 * change), "% more than")
  } else {
    compared <- paste0(round(100 * abs(change)), "% less than")
  }

  # Say so when the days we compare with had a one-off event in them.
  had_event <- any(!is.na(recent$event))
  because <- if (had_event) paste0(" (which included the ",
                                   tolower(recent$event[!is.na(recent$event)][1]), ")") else ""

  best <- ahead[which.max(ahead$forecast), ]

  c(
    paste0("Over the next ", horizon, " days, ", name, " should bring in about ",
           money(round(total, -2)), ", ", compared, " the last ", horizon, " days",
           because, "."),
    paste0("The best day should be ", nice_date(best$date), " at about ",
           money(best$forecast),
           ", likely between ", money(best$low), " and ", money(best$high), "."),
    paste0("Tested on the last 14 days, this forecast was off by about ",
           money(error$dollars),
           " a day (", round(100 * error$percent), "%) on normal days. Guessing \"same as last week\" was off by ",
           money(error$last_week_dollars), ".")
  )
}

# The forecast as a table, for screen readers and anyone who prefers numbers.
forecast_table <- function(ahead) {
  data.frame(
    Day = nice_date(ahead$date),
    Forecast = ifelse(ahead$closed, "Closed", money(ahead$forecast)),
    `Likely low` = ifelse(ahead$closed, "", money(ahead$low)),
    `Likely high` = ifelse(ahead$closed, "", money(ahead$high)),
    check.names = FALSE # keep the spaces in the column names
  )
}

# The accuracy test as a table.
accuracy_table <- function(accuracy) {
  data.frame(
    Day = nice_date(accuracy$date),
    Predicted = money(accuracy$predicted),
    Actual = money(accuracy$actual),
    `Off by` = money(abs(accuracy$predicted - accuracy$actual)),
    Note = ifelse(is.na(accuracy$event), "", paste(accuracy$event, "(one-off)")),
    check.names = FALSE
  )
}
