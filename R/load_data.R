# Reads REV's sample sales (made by scripts/export-sample-data.mjs) and gets
# them ready for the forecast. Shiny loads every file in R/ by itself, so
# app.R can use these functions without a source() line.

# All 180 rows: one per business per day.
load_sales <- function(path = "data/rev-sample-business.json") {
  sales <- jsonlite::fromJSON(path)
  sales$date <- as.Date(sales$date)
  sales
}

# The dropdown list: what people see = what the app uses.
# Gives c("Corner coffee shop" = "coffee", ...).
business_choices <- function(sales) {
  pairs <- unique(sales[, c("business", "name")])
  stats::setNames(pairs$business, pairs$name)
}

# The 60 days for one business, oldest first.
one_business <- function(sales, key) {
  sales |> 
    dplyr::filter(business == key) |> 
    dplyr::arrange(date)
}