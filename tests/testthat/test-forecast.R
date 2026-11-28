# Tests for the forecast. Run them with: testthat::test_dir("tests/testthat")
# Each test_that() is one check, like test() in your server's node --test.

# Load the app's functions and data. Tests run from inside tests/testthat,
# so test_path("..", "..") is the project folder.
for (file in list.files(test_path("..", "..", "R"), full.names = TRUE)) source(file)
sales <- load_sales(test_path("..", "..", "data", "rev-sample-business.json"))

test_that("the data has 3 businesses with 60 days each", {
  expect_equal(nrow(sales), 180)
  expect_equal(as.vector(table(sales$business)), c(60, 60, 60))
})

test_that("all 5 one-off event days are found", {
  expect_equal(sum(!is.na(sales$event)), 5)
})

test_that("the forecast is as long as the filter asks for", {
  coffee <- one_business(sales, "coffee")
  expect_equal(nrow(make_forecast(coffee, horizon = 7)), 7)
  expect_equal(nrow(make_forecast(coffee, horizon = 14)), 14)
})

test_that("no business is ever forecast to lose money", {
  for (key in unique(sales$business)) {
    ahead <- make_forecast(one_business(sales, key), horizon = 14)
    expect_true(all(ahead$forecast >= 0), info = key)
    expect_true(all(ahead$low >= 0), info = key)
  }
})

test_that("the bakery stays closed on Mondays", {
  ahead <- make_forecast(one_business(sales, "bakery"), horizon = 14)
  mondays <- ahead[format(ahead$date, "%u") == "1", ]
  expect_equal(nrow(mondays), 2)
  expect_true(all(mondays$closed))
  expect_equal(sum(mondays$forecast), 0)
  expect_equal(sum(mondays$high), 0) # no "likely range" on a closed day
})

test_that("the forecast beats guessing 'same as last week'", {
  for (key in unique(sales$business)) {
    error <- typical_error(check_accuracy(one_business(sales, key)))
    expect_lt(error$dollars, error$last_week_dollars)
  }
})

test_that("money and dates read the way people write them", {
  expect_equal(money(2114.43), "$2,114")
  expect_equal(nice_date(as.Date("2026-11-01")), "Sun, Nov 1")
})

test_that("the sentences explain a sale in the days we compare with", {
  games <- one_business(sales, "games")
  ahead <- make_forecast(games, horizon = 14)
  error <- typical_error(check_accuracy(games))
  sentences <- forecast_sentences("Online game store", games, ahead, error)
  expect_length(sentences, 3)
  expect_match(sentences[1], "which included the fall sale")
})

test_that("the app refuses to start when the login isn't set up", {
  withr::local_envvar(REV_DASHBOARD_USER = "", REV_DASHBOARD_PASSWORD_HASH = "")
  expect_error(dashboard_credentials(), "login isn't set up")
})

test_that("only the right password gets in", {
  # A made-up password that exists only inside this test.
  withr::local_envvar(
    REV_DASHBOARD_USER = "test-user",
    REV_DASHBOARD_PASSWORD_HASH = scrypt::hashPassword("test-only-password")
  )
  check <- shinymanager::check_credentials(dashboard_credentials())
  expect_true(check("test-user", "test-only-password")$result)
  expect_false(check("test-user", "wrong-password")$result)
  expect_false(check("someone-else", "test-only-password")$result)
})

test_that("every page says it's in English and drops shinymanager's hidden pickers", {
  fake_secured_ui <- function(request) {
    shiny::tagList(
      shiny::selectInput("shinymanager_where", NULL, choices = "application"),
      shiny::selectInput("shinymanager_language", NULL, choices = "en")
    )
  }
  page <- accessible_page(fake_secured_ui)(list())
  expect_equal(attr(page, "lang"), "en")
  expect_false(grepl("shinymanager_where|shinymanager_language", as.character(page)))
})

test_that("the radio group's title isn't an orphaned label", {
  html <- as.character(radio_group("horizon", "Forecast length", choices = c(7, 14)))
  expect_false(grepl("<label[^>]*for=\"horizon\"", html))
  expect_match(html, "<span[^>]*id=\"horizon-label\"")
})
