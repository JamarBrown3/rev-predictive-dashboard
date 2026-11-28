# REV Predictive Dashboard: predicts the next 7 or 14 days of sales for REV's three
# sample businesses. Shiny has already loaded everything in R/ before this
# file runs. Run it with the Run App button in RStudio.
library(shiny)
library(bslib)

sales <- load_sales()
credentials <- dashboard_credentials() # stops here if the login isn't set up

# Wording on the sign-in page.
shinymanager::set_labels(
  language = "en",
  "Please authenticate" = "Sign in to REV Predictive Dashboard",
  "Username:" = "Username",
  "Password:" = "Password",
  "Login" = "Sign in"
)

# REV's colors and fonts (from client/src/styles/tokens.css). These are the
# light ones; www/rev.css swaps in the dark ones when dark mode is on.
rev_theme <- bs_theme(
  version = 5,
  bg = "#ffffff",
  fg = "#121b28",
  primary = "#b0103f",
  base_font = font_google("Schibsted Grotesk", local = FALSE),
  heading_font = font_google("Gloock", local = FALSE)
)

# A "Show as a table" box that opens and closes, built into every browser.
table_toggle <- function(output_id) {
  tags$details(
    class = "mt-3",
    tags$summary("Show as a table"),
    tableOutput(output_id)
  )
}

# secure_app() shows a sign-in page first; the dashboard only loads after a
# correct username and password.
ui <- accessible_page(shinymanager::secure_app(
  theme = rev_theme,
  language = "en",
  # Hide shinymanager's floating "+" menu: keyboards can't reach it. The
  # "Sign out" button in the header does the same job.
  fab_position = "none",
  head_auth = tagList(
    tags$title("Sign in: REV Predictive Dashboard"), # the tab's name
    tags$link(rel = "stylesheet", href = "rev.css")
  ),
  page_sidebar(
  window_title = "REV Predictive Dashboard", # the browser tab's name
  title = div(
    class = "d-flex align-items-center justify-content-between w-100 gap-2",
    tags$h1(class = "rev-title", "REV Predictive Dashboard"),
    div(
      class = "d-flex align-items-center gap-2",
      # Light/dark switch. It starts with what the visitor's device prefers.
      input_dark_mode(id = "mode"),
      # shinymanager signs the visitor out when this button is pressed.
      actionButton(".shinymanager_logout", "Sign out",
                   class = "btn-sm btn-outline-secondary text-nowrap")
    )
  ),
  theme = rev_theme,
  fillable = FALSE, # let the page scroll instead of squeezing cards to fit
  # Shiny serves everything in www/, so the browser finds this at /rev.css.
  tags$head(tags$link(rel = "stylesheet", href = "rev.css")),
  sidebar = sidebar(
    # selectize = FALSE uses the browser's own menu: best for keyboards and phones.
    selectInput("business", "Business", choices = business_choices(sales),
                selectize = FALSE),
    radio_group("horizon", "Forecast length",
                 choices = c("7 days" = 7, "14 days" = 14), selected = 14, inline =
                   TRUE),
    input_switch("skip_events", "Treat sales events as one-offs", value = TRUE),
    p(class = "small text-body-secondary",
      "Sample data: the same 60 days (Aug 27 to Oct 25, 2026) as the REV sample dashboards.")
  ),

  card(
    card_header(tags$h2(class = "h5 m-0", "What happens next")),
    div(role = "status", `aria-live` = "polite", uiOutput("sentences"))
  ),

  layout_columns(
    col_widths = breakpoints(sm = 12, md = 6, xl = 3),
    value_box("Forecast total", textOutput("total"), p(textOutput("total_days",
                                                                  inline = TRUE))),
    value_box("Best day coming up", textOutput("best_amount"),
              p(textOutput("best_day", inline = TRUE))),
    value_box("Typical miss", textOutput("miss"), p("on a normal day, tested on the last 14 days")),
    value_box("\"Same as last week\" missed by", textOutput("last_week"), p("the simple guess to beat"))
  ),

  card(
    card_header(tags$h2(class = "h5 m-0", "Sales and forecast")),
    p(class = "small text-body-secondary",
      "Solid line: real sales. Dashed line: the forecast. Shaded: where sales will likely land."),
    plotly::plotlyOutput("forecast_chart", height = "360px"),
    table_toggle("forecast_table")
  ),

  card(
    card_header(tags$h2(class = "h5 m-0", "How accurate is this?")),
    p(class = "small text-body-secondary",
      "We hid the last 14 days, predicted them, then compared with what really happened."),
    plotly::plotlyOutput("accuracy_chart", height = "360px"),
    table_toggle("accuracy_table")
  ),

  card(
    card_header(tags$h2(class = "h5 m-0", "About this forecast")),
    p("The forecast uses ETS, a standard method that learns a business's normal level, its trend, and its weekly pattern, then rolls them forward. One-off days like a sale are left out first, because they aren't a normal week."),
    p("It has only 60 days to learn from, so it looks 14 days ahead at most. It can't know about future sales or holidays, so the likely range matters more than the single number.")
  )
)))

server <- function(input, output, session) {
  # Checks the sign-in. Nothing below runs for a visitor until it passes.
  shinymanager::secure_server(
    check_credentials = shinymanager::check_credentials(credentials)
  )

  # reactive() is like React's useMemo: it recalculates only when an input it
  # uses changes, and everything that uses it updates together.
  days <- reactive(one_business(sales, input$business))
  ahead <- reactive(make_forecast(days(), horizon = as.integer(input$horizon),
                                  skip_events = input$skip_events))
  accuracy <- reactive(check_accuracy(days(), skip_events = input$skip_events))
  error <- reactive(typical_error(accuracy()))
  # TRUE when the light/dark switch is on dark, so the charts can match.
  dark <- reactive(identical(input$mode, "dark"))

  output$sentences <- renderUI({
    sentences <- forecast_sentences(days()$name[1], days(), ahead(), error())
    tags$ul(class = "mb-0", lapply(sentences, tags$li))
  })

  output$total <- renderText(money(round(sum(ahead()$forecast), -2)))
  output$total_days <- renderText(paste("over the next", nrow(ahead()), "days"))

  best <- reactive(ahead()[which.max(ahead()$forecast), ])
  output$best_amount <- renderText(money(best()$forecast))
  output$best_day <- renderText(nice_date(best()$date))

  output$miss <- renderText(paste0(money(error()$dollars), " (", round(100 * error()$percent), "%)"))
  output$last_week <- renderText(money(error()$last_week_dollars))

  output$forecast_chart <- plotly::renderPlotly(forecast_chart(days(), ahead(),
                                                               input$skip_events, dark = dark()))
  output$accuracy_chart <- plotly::renderPlotly(accuracy_chart(accuracy(), dark = dark()))

  output$forecast_table <- renderTable(forecast_table(ahead()), align = "lrrr")
  output$accuracy_table <- renderTable(accuracy_table(accuracy()), align = "lrrrl")
}

shinyApp(ui, server)
