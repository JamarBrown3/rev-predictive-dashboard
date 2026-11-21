# Section #1 installing packages for Rev forecasting ----

# install.packages(c("shiny", "rsconnect", "testthat"))

## shiny is the web app

## rsconnect makes the manifest.json file that the hosting service needs.

## testthat is for tests, like your node --test tests on the REV server.

# Section #2 loading the installed packages ----

library(shiny)

library(rsconnect)

library(testthat)

