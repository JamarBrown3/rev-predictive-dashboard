# Section 1 ----
# Predicts the next days of sales for one business, and tests how good
# those predictions are. Uses ETS (Error, Trend, Seasonal) from the forecast package. It learns the
# normal level, the trend, and the weekly pattern, then rolls them forward.

# Section 2 ----
# ETS in depth Error (E): How wrong were the past predictions? It uses that to correct the future.

# Trend (T): Is the data going up, going down, or staying flat over time?

# Seasonal (S): Are there repeating patterns? (e.g., people buy more on Fridays, less on Mondays).

# Weekdays when the shop made $0 every single week (the bakery's Mondays)

closed_weekdays <- function(days) {
  weekday <- format(days$date, "%u") # "1" is Monday ... "7" is Sunday
  best_day <- tapply(days$revenue, weekday, max)
  names(best_day)[best_day == 0]
}

# The next `horizon` days: the forecast plus a likely low and high.
make_forecast <- function(days, horizon = 14, level = 80, skip_events = TRUE) {
  sales <- ts(days$revenue, frequency = 7) # frequency 7 = a weekly pattern

  # One-off days (a sale, a catering order) aren't a normal week, so we hide
  # them and let na.interp() fill in what a normal day would have looked like.
  if (skip_events) {
    sales[!is.na(days$event)] <- NA
    sales <- forecast::na.interp(sales)
  }

  model <- forecast::ets(sales)
  result <- forecast::forecast(model, h = horizon, level = level)

  ahead <- data.frame(
    date = max(days$date) + seq_len(horizon),
    forecast = pmax(as.numeric(result$mean), 0), # no negative sales
    low = pmax(as.numeric(result$lower), 0),
    high = pmax(as.numeric(result$upper), 0)
  )

  # Closed days stay closed: $0, with no range.
  ahead$closed <- format(ahead$date, "%u") %in% closed_weekdays(days)
  ahead[ahead$closed, c("forecast", "low", "high")] <- 0
  ahead
}

# Hide the last `test_days`, predict them from the days before, and compare
# with what really happened. Also compares with the simplest guess there is:
# "the same as the last week we saw", repeated.
check_accuracy <- function(days, test_days = 14, skip_events = TRUE) {
  first_test <- nrow(days) - test_days + 1
  train <- days[seq_len(first_test - 1), ]
  test <- days[first_test:nrow(days), ]

  predicted <- make_forecast(train, horizon = test_days, skip_events = skip_events)

  data.frame(
    date = test$date,
    actual = test$revenue,
    predicted = predicted$forecast,
    last_week = rep(tail(train$revenue, 7), length.out = test_days),
    event = test$event
  )
}

# The typical miss on a normal open day, in dollars and as a share of sales.
typical_error <- function(accuracy) {
  normal <- is.na(accuracy$event) & accuracy$actual > 0
  rows <- accuracy[normal, ]
  list(
    dollars = mean(abs(rows$predicted - rows$actual)),
    percent = mean(abs(rows$predicted - rows$actual) / rows$actual),
    last_week_dollars = mean(abs(rows$last_week - rows$actual))
  )
}
