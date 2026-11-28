# REV Forecast: the R Shiny dashboard guide

A step-by-step plan for building an R Shiny dashboard that **predicts the next 7 or 14 days of sales** for REV's three sample businesses, using the same numbers as the live React dashboard at rubyenigmavault.com/dashboard.

Written November 18, 2026. Status: **proposal. Nothing is coded yet.** Read parts 1 to 8, tell Claude what you agree with or want changed (the open questions are in part 11), and then you build it one file at a time (part 10).

---

## Part 1: The short version

| Decision | Recommendation |
| --- | --- |
| Replace the React dashboard or keep it separate? | **Separate showcase.** Link to it from `/dashboard`. |
| Where does the code live? | `Documents/REV/rev-shiny-forecast/` (this folder), with its own Git repo. |
| Data | A JSON snapshot of the exact 60 days the React dashboard uses (3 businesses x 60 days = 180 rows). |
| How it predicts | An **ETS** model from R's `forecast` package, with one-off sale days taken out first. Tested: off by 4 to 6% on a normal day. |
| Charts | 1. Sales + forecast with a "likely range" band. 2. "How accurate is this?" (predicted vs actual). 3. Next days, one bar each. |
| Filters | Business, forecast length (7 or 14 days), range (80% or 95%), and "Treat sales events as one-offs" (on/off). |
| Tooltips | Date, actual or forecast amount, and the likely range, in plain words. |
| Hosting | **Posit Connect Cloud** (free), deployed from a public GitHub repo. |
| Login (`shinymanager`) | **Added Nov 28.** A password sign-in, with the login kept in environment variables. See part 8. |

---

## Part 2: Replace the React dashboard, or a separate showcase?

**Recommendation: a separate showcase, linked from the React dashboard.**

| | Replace `/dashboard` with Shiny | Separate showcase (recommended) |
| --- | --- | --- |
| What visitors see | One dashboard | The React dashboard ("what happened") plus a Shiny one ("what happens next") |
| Risk before Nov 30 | High. The React page is live, passed QA (WAVE 0 errors, VoiceOver fixes, print), and is on the review. | Low. Nothing that works today changes. |
| Speed | Free Shiny hosting goes to sleep. The first visitor waits while it wakes up. | Same, but only people who click the link wait, and the link warns them. |
| Accessibility | You'd redo the work: plotly charts aren't keyboard-friendly like your Recharts arrow-key charts. | The React page stays the fully accessible one. The Shiny page adds tables and sentences as its accessible path. |
| What it proves to a client | One skill | Two skills: product dashboards in React, and statistical forecasting in R. That's the "dashboards that explain business numbers" pitch, plus predictions. |

The two dashboards answer different questions, so they belong side by side:

- **React dashboard:** "What happened in the last 7 or 30 days?"
- **Shiny dashboard:** "Based on that, what will the next 7 or 14 days look like, and how sure are we?"

The only change on the React side is a link at the bottom of `/dashboard`, something like: *"See what comes next: the forecast version, built in R Shiny (opens in a new tab, may take a few seconds to wake up)."*

---

## Part 3: The data

### Where the numbers come from

There's no JSON file in REV yet. The sample numbers are **made by code** in `client/src/data/sampleBusiness.js`:

- 3 pretend businesses: `coffee` (Corner coffee shop), `games` (Online game store), `bakery` (Neighborhood bakery).
- 60 days each, **Aug 27 to Oct 25, 2026**, with `date`, `revenue`, and `orders`.
- A fixed seed, so the numbers are identical every time. That's what makes a snapshot safe: it never goes stale.
- Built-in one-off events: the game store's **fall sale (Oct 10 to 13)** and the bakery's **catering order (Sat, Oct 17)**.
- The bakery is **closed on Mondays** (revenue 0).

### How it becomes JSON

1. **One word in REV (you type it):** in `sampleBusiness.js`, change `const HISTORIES = ...` to `export const HISTORIES = ...`. Right now the full 60-day history is private to that file. `export` lets another script read it. Nothing else in REV changes, the numbers stay the same, and the saved summaries still match.
2. **A small Node script in this folder** (`scripts/export-sample-data.mjs`) imports that file and writes `data/rev-sample-business.json`. Claude already tested that a script in this folder can import REV's file directly.

The JSON will look like this (one object per business per day):

```json
[
  { "business": "coffee", "name": "Corner coffee shop", "date": "2026-08-27",
    "revenue": 1395, "orders": 166, "event": null },
  { "business": "games", "name": "Online game store", "date": "2026-10-10",
    "revenue": 8628, "orders": 188, "event": "Fall sale" }
]
```

`event` is a short label for one-off days and `null` on normal days. The script copies it from the `events` list in `sampleBusiness.js`, so R never has to hard-code dates.

### Why a snapshot instead of a live API

You could add a route like `/api/sample/business` to the Express server and have Shiny fetch it. Not worth it now:

- The data never changes, so a live call adds nothing.
- Render's free tier sleeps too. Shiny waking up, then waiting for Render to wake up, is two slow starts in a row.
- It's one more public route to secure and test.

Save the live API for a real client, where the numbers change every day. That's a good v2 story: "same app, the data source just changes."

### Should the admin community data come too?

`sampleCommunity.js` has 180 days of discussions, reviews, and new members, which is actually better for forecasting (more history). But it's admin-only, and it doubles the work before Nov 30. **Recommendation: leave it out of v1** and add it as a second tab later if you want.

---

## Part 4: How the predictions work (tested)

### The method, in plain words

**ETS** (Error, Trend, Seasonality) looks at three things in the past days:

1. **Level:** what a normal day looks like right now.
2. **Trend:** is it slowly going up or down?
3. **Season:** the weekly pattern (Saturdays are busy, Mondays are slow).

It weighs recent days more than old ones, then rolls the pattern forward. R's `forecast` package picks the best version of ETS for each business automatically.

**Before fitting, take the one-off days out.** A 4-day sale isn't part of the normal week. If the model sees it, it thinks sales are higher than they really are. So event days are marked as missing and filled in with what a normal day would have looked like (`forecast::na.interp()`), then the model is fitted.

**Two safety rules:**

- **No negative sales.** Any prediction below $0 becomes $0.
- **Closed days stay closed.** If a weekday was $0 every single week (bakery Mondays), the forecast for that weekday is $0, with no range.

### The test Claude ran on your real sample data

Train on the first 46 days, predict the last 14, compare with what actually happened. Normal open days only (not the sale days). The simple guess repeats the last week before the test, so it never peeks at the answers:

| Business | ETS, events taken out | "Same as last week" (the simple guess to beat) |
| --- | --- | --- |
| Coffee shop | off by about **$83 a day (4.8%)** | off by $107 a day |
| Game store | off by about **$251 a day (6.6%)** | off by $1,329 a day |
| Bakery | off by about **$35 a day (3.6%)** | off by $43 a day |

Without taking the sale out, the game store forecast was off by **$2,423 a day (62%)**. That's the most useful lesson in this project, and the "Treat sales events as one-offs" switch in the app lets a visitor see it for themselves.

Claude also tried ARIMA and STL models. ETS was as good or better on all three businesses and is the easiest to explain, so it's the one to use.

### Honest limits (these go on the page too)

- **60 days is short.** A rule of thumb: don't predict further ahead than about a quarter of your history. That's why the longest option is **14 days**.
- The model can't know about **future** sales or holidays unless someone tells it.
- The range matters more than the single number. "About $2,114, likely between $2,001 and $2,227" is the honest answer.

---

## Part 5: What's on the page

Same shape as the React dashboard, so the two feel like siblings.

1. **Header:** title, one-line intro, "Sample data, same as the REV dashboard."
2. **Filters** (part 6).
3. **"What happens next" sentences:** three plain-English sentences, written by R from the numbers (rules, not AI, so it's free and always matches). For example: *"Over the next 14 days, Corner coffee shop should bring in about $24,000, about the same pace as the last two weeks."* (The real wording and numbers get worked out in Step 4.)
4. **Stat tiles (4):**
   - Forecast, next 7 days (total)
   - Forecast, next 14 days (total), or hidden when 7 is picked
   - Best day coming up (which day and how much)
   - Typical error: "off by about 5% on a normal day"
5. **Charts (3):**
   - **Chart 1, Sales and forecast (wide):** the 60 actual days as a solid line, the forecast as a dashed line, the likely range as a shaded band, and one-off event days as marked dots.
   - **Chart 2, How accurate is this?:** the last 14 days, predicted vs actual, so a client can see the model was tested, not trusted blindly.
   - **Chart 3, The days ahead:** one bar per forecast day, with a thin line showing the range.
6. **"Show as table" for every chart**, same idea as the React `ChartCard`. This is the accessible path (part 7).
7. **"About this forecast":** the method in two sentences, plus the honest limits from part 4.

---

## Part 6: Filters and tooltips

### Filters (4)

| Filter | Type | Options | Default |
| --- | --- | --- | --- |
| Business | Dropdown | Corner coffee shop, Online game store, Neighborhood bakery | Coffee shop |
| Forecast length | Two buttons (like REV's range picker) | 7 days, 14 days | 14 days |
| Likely range | Two buttons | 80%, 95% | 80% |
| Treat sales events as one-offs | Switch | on / off | on |

Every number, chart, sentence, and table updates together when one changes, like the React page.

### Tooltips (hovering over a chart)

| Point | Tooltip text (real coffee shop numbers) |
| --- | --- |
| Normal actual day | **Sat, Oct 24** · Sales $2,179 · 255 orders |
| Event day | **Sat, Oct 10** · Sales $8,628 · 188 orders · Fall sale (one-off, left out of the forecast) |
| Forecast day | **Sat, Oct 31 (forecast)** · About $2,114 · Likely $2,001 to $2,227 (80%) |
| Closed day | **Mon, Oct 26 (forecast)** · Closed, $0 |
| Accuracy chart | **Wed, Oct 21** · Predicted $1,522 · Actual $1,433 · Off by $89 (6%) |

Tooltips use plotly's `hovertemplate`, so you control every word. Money is whole dollars with commas, the same as the React dashboard.

---

## Part 7: Look and accessibility

- **REV's colors and fonts:** `bslib` (already installed) lets you set the theme from your `tokens.css` values: ruby `#d11b52`, the dark page `#101826`, Schibsted Grotesk for text, Gloock for headings. A light/dark switch is built into `bslib` (`input_dark_mode()`).
- **Series colors:** actual sales use `--series-1` (blue), the forecast uses ruby, and event dots use `--series-4` (amber). Line style (solid vs dashed) also shows actual vs forecast, so it never relies on color alone.
- **Plotly isn't keyboard-friendly** the way your Recharts arrow keys are. Be upfront about it: the **tables and sentences are the accessible version** of every chart, and each chart gets a text description.
- **Reduce Motion:** plotly doesn't animate unless told to, so nothing to switch off. Keep it that way.
- **Your accessibility bar still applies:** WAVE 0 errors, 4.5:1 contrast, `role="status"` on the sentences so screen readers hear updates when a filter changes, visible focus.
- **Widths:** test at 390px, **760 to 900px**, and desktop. `bslib::layout_columns()` stacks cards on small screens.

---

## Part 8: Hosting and login

### Where to host: Posit Connect Cloud (recommended)

Your roadmap says shinyapps.io. Posit (who make Shiny) is moving shinyapps.io users to **Connect Cloud**, and their docs say its free plan offers more than the old shinyapps.io free plan. Please check the current numbers on Posit's pricing page when you sign up, because they change.

| Option | Good | Not so good |
| --- | --- | --- |
| **Posit Connect Cloud (free)** | Deploys straight from GitHub. Updates when you push. Posit's current home for Shiny. | Free plan needs a **public** repo (fine: sample data, no secrets). Sleeps when idle. Monthly hour limit. |
| shinyapps.io (free) | What your roadmap names. 5 apps, 25 active hours a month. | Being folded into Connect Cloud. |
| Shinylive (runs in the visitor's browser, could live on rubyenigmavault.com) | No server, never sleeps, your own domain. | Big download on first visit (R itself runs in the browser). Not every package works. Riskier before Nov 30. A good v2 experiment. |

What Connect Cloud needs from this folder: `app.R`, the `R/` folder, the `data/` JSON, and a `manifest.json` file that lists your R packages. You make that file with one command, `rsconnect::writeManifest()`.

### Login (`shinymanager`): added Nov 28

The plan was to skip it, but a password sign-in shows clients their dashboards can be private, so it's in:

- **Where the login lives:** `REV_DASHBOARD_USER` and `REV_DASHBOARD_PASSWORD_HASH` are environment variables. On the Mac they're in the project's `.Renviron` (Git ignores it). On Connect Cloud they go in the app's encrypted variables. They are never in the code or on GitHub.
- **Only a hash is stored**, made with scrypt (N = 2^19, r = 8, p = 1, above OWASP's minimum). Make one in the Console with `scrypt::hashPassword(rstudioapi::askForPassword("Choose a dashboard password"))`.
- **It fails closed:** with no login set, the app refuses to start.
- **v2:** move to Argon2id like REV, inside the Next.js rebuild.

---

## Part 9: The folder

```text
Documents/REV/rev-shiny-forecast/
  GUIDE.md                        this file
  README.md                       what it is, how to run it (written last)
  .gitignore                      keeps junk and secrets out of Git
  scripts/
    export-sample-data.mjs        Node: REV's sample data → JSON
  data/
    rev-sample-business.json      made by the script, committed
  R/
    load_data.R                   read the JSON, fix types
    forecast_model.R              clean events, fit ETS, test accuracy
    summary_text.R                money format, the 3 sentences
    charts.R                      the 3 plotly charts and tooltips
  app.R                           the page (bslib) and what updates when
  www/
    rev.css                       small REV style touches
  tests/
    testthat/
      test-forecast.R             checks: no negatives, Mondays closed, etc.
  manifest.json                   made by rsconnect, for hosting
```

Shiny loads every file in `R/` automatically before it starts `app.R`. That's why the helpers can live in their own files without you writing `source()` lines.

---

## Part 10: The build, one file at a time

Each step: Claude gives you the code and explains it, you type it, run the check, and Claude reviews what you typed (exact lines for typos and wrong names). Claude tests every file before handing it over.

### Step 0: Set up (no code)

1. Open RStudio. In the **Console**, install the three missing packages (you already have `bslib`, `plotly`, `forecast`, `jsonlite`, and `dplyr`):

   ```r
   install.packages(c("shiny", "rsconnect", "testthat"))
   ```

2. In RStudio: **File → New Project → Existing Directory** → pick `Documents/REV/rev-shiny-forecast`. Turn on Git when it asks, or run `git init` in this folder.
3. In REV, type the one word from part 3 (`export const HISTORIES`). Then run REV's client tests (`npm test` in `client/`) to prove nothing broke.

### Step 1: `scripts/export-sample-data.mjs` (Node)

**You'll learn:** importing a module from another folder, formatting dates without time-zone surprises, writing a file with Node.
**Check:** `node scripts/export-sample-data.mjs`, then open the JSON: 180 rows, dates Aug 27 to Oct 25, five rows with an `event`.

### Step 2: `R/load_data.R`

**You'll learn:** `jsonlite::fromJSON()`, turning text into real dates, R functions, `dplyr::filter()` and `arrange()`.
**Check:** in the Console, `source("R/load_data.R")`, then look at one business with `head()`.

### Step 3: `R/forecast_model.R` (the heart of it)

**You'll learn:** time series objects (`ts()` with a 7-day week), `ets()`, `forecast()`, `na.interp()`, prediction ranges, and testing on held-back days.
**Check:** the accuracy numbers match part 4.

### Step 4: `R/summary_text.R`

**You'll learn:** `format()` for money, `sprintf()` for sentences, `if` rules for wording ("up" vs "down").
**Check:** print the three sentences for each business and read them aloud.

### Step 5: `R/charts.R`

**You'll learn:** plotly in R (`plot_ly()`, `add_lines()`, `add_ribbons()`), `hovertemplate` tooltips, REV colors.
**Check:** run each chart function in the Console and hover in RStudio's Viewer.

### Step 6: `app.R`

**You'll learn:** how Shiny works: **UI** (what's on the page), **server** (what happens), and `reactive()` (Shiny's version of React's `useMemo`: recalculate only when a filter changes). Also `bslib` cards and layout.
**Check:** click **Run App**. Change every filter. Try 390px, 760px, 900px, and desktop.

### Step 7: `www/rev.css`

**You'll learn:** how Shiny serves files from `www/`, matching REV's tokens, focus styles.
**Check:** light and dark both pass 4.5:1 contrast.

### Step 8: `tests/testthat/test-forecast.R`

**You'll learn:** R's version of your `node --test` tests.
**Check:** `testthat::test_dir("tests/testthat")` passes. Tests include: no negative forecasts, bakery Mondays are $0, 5 event days found, forecast length matches the filter.

### Step 9: Deploy and link

1. `rsconnect::writeManifest()`, commit, and push to a **new public** GitHub repo.
2. Before pushing, Claude checks the commits for anything sensitive (there shouldn't be any: no `.env`, no passwords).
3. Connect Cloud: publish from that repo.
4. In REV, add the link on `/dashboard` (a few lines of JSX, which you type), run the tests, deploy.
5. ChatGPT runs browser QA on the Shiny page (WAVE, widths, tooltips, tables) and writes the dated report in `qa-reports/`.

---

## Part 11: Open questions for you

1. **Separate showcase**, linked from `/dashboard`? (Recommended: yes.)
2. **Data:** business sales only for v1, community data later? (Recommended: yes.)
3. **Hosting:** Connect Cloud from a public GitHub repo, or stick with shinyapps.io as the roadmap says?
4. **Login:** decided Nov 28: add `shinymanager` with the login in environment variables.
5. **Folder name:** `rev-shiny-forecast` OK, or something else?
6. Anything to add or cut from the charts, filters, or tooltips in parts 5 and 6?

## Part 12: A schedule that fits Nov 30

| Dates | Work |
| --- | --- |
| Nov 18–19 | Agree on this plan. Step 0 and Step 1. |
| Nov 20 | Step 2 |
| Nov 21–22 | Step 3 (the biggest one) |
| Nov 23 | Step 4 |
| Nov 24–25 | Step 5 |
| Nov 26 | Steps 6 and 7 |
| Nov 27 | Step 8, deploy (Step 9) |
| Nov 28 | ChatGPT browser QA |
| Nov 29 | Fixes, then the link in REV goes live |
| Nov 30 | Review |

If time runs short, cut Chart 3 and the 95% option first. The forecast chart, the accuracy chart, and the sentences are the core.

---

### Sources (hosting)

- [shinyapps.io Free plan limits (Posit support)](https://support.posit.co/hc/en-us/articles/217592947-What-are-the-limits-of-the-shinyapps-io-Free-plan)
- [Migrating from shinyapps.io to Connect Cloud (Posit docs)](https://docs.posit.co/shinyapps.io/guide/migration/)
- [Publishing Shiny for R on Connect Cloud (Posit docs)](https://docs.posit.co/connect-cloud/how-to/r/shiny-r.html)
- [Connect Cloud beta plans (Posit)](https://docs.posit.co/connect-cloud/whats-new/posts/2024-12-01-connect-cloud-beta.html)
