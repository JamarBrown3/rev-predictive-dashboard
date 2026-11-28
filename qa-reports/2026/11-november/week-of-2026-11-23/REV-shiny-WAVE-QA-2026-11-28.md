# REV Shiny dashboard accessibility QA | November 28, 2026

Tested the live [REV Predictive Dashboard](https://01a2234b-b136-0b8b-bcbc-2ba2021d9731.share.connect.posit.cloud/) in Google Chrome on macOS using the installed WAVE extension. Jah had already signed in. Both dashboard themes reported **3 WAVE errors, 0 contrast errors, and 5 alerts**. Keyboard operation worked for the tested controls. Phone checks used Chrome device emulation at 390px wide.

The three errors comprise two empty form labels marked visually hidden and one missing or invalid document language. The five alerts comprise three select elements missing labels (marked visually hidden), one orphaned form label, and one missing first-level heading. These findings describe the authenticated dashboard, not an independently completed scan of the sign-in page.

## Test results

| Test # | What I did | Expected | What happened | Pass/Fail |
| --- | --- | --- | --- | --- |
| 1.1 | Open the public share URL in the existing Chrome tab | Reach the intended app | REV Predictive Dashboard was already signed in and showing Corner coffee shop, 14 days, with the one-off switch on. | Pass |
| 1.2 | Run WAVE on the dark dashboard | No accessibility errors | 3 errors, 0 contrast errors, 5 alerts. AIM score 9/10. | Fail |
| 1.3 | Switch to light mode and run WAVE again | No accessibility errors | Same 3 errors, 0 contrast errors, 5 alerts. | Fail |
| 1.4 | Compare WAVE contrast results across themes | No detected contrast failures | WAVE reported 0 contrast errors in both scans. | Pass |
| 1.5 | Review errors and alerts | Labels, page language, and heading structure identify their purpose | Two hidden empty labels and missing/invalid language are errors. Alerts identify three hidden unlabeled selects, an orphaned Forecast length label, and no h1. | Fail |
| 2.1 | Tab from the theme control into the dashboard | Meaningful controls receive focus | First Show as a table, second Show as a table, Business, selected forecast-length radio, and one-off switch were reached. | Pass |
| 2.2 | Use Enter on the first Show as a table disclosure | Forecast table opens | Table exposed Day, Forecast, Likely low, and Likely high headers and forecast rows. Focus stayed on the disclosure. | Pass |
| 2.3 | Use Space to close the first table, then Tab and Enter for the second | Both disclosures support keyboard operation | First table closed and the accuracy table opened with table/header semantics in the accessibility tree. | Pass |
| 2.4 | Shift-Tab back to the theme button, then Enter and Space | Theme changes and accessible name tracks the action | Enter switched dark to light. Space switched back. The name changed between Switch from dark to light mode and Switch from light to dark mode. A visible focus ring was captured. | Pass |
| 2.5 | Use keyboard arrows and Enter on Business | Selection changes without a mouse | Switched from Corner coffee shop to Online game store and later restored Corner coffee shop. | Pass |
| 2.6 | Use Left/Right in the forecast-length group | Radio selection and forecast update | Left selected 7 days and summary changed to next 7 days. Right restored 14 days. | Pass |
| 2.7 | Use Space on the one-off switch twice | Switch toggles and can be restored | Accessibility state changed off, then on. | Pass |
| 2.8 | Continue Tab beyond the filters | Focus can leave the dashboard | After the one-off switch, Tab reached Chrome's browser controls. No trap was observed in this path. | Pass |
| 3.1 | Inspect the upper dashboard at 390px in light and dark themes | Text wraps and cards stack within the phone view | Upper summary and statistic cards stacked and remained readable in both themes. | Pass |
| 3.2 | Focus the forecast disclosure at 390px and open its table | Table remains usable with visible focus | The captured phone view shows the forecast table's four columns, wrapping dates, and a pink focus outline on the disclosure. | Pass |
| 3.3 | Tab down to the filters at 390px | Filters remain reachable in the phone layout | Business, forecast-length radios, and the one-off switch appeared below the content and were reachable by Tab. | Pass |
| 4.1 | Open a separate tab for a signed-out scan | Obtain a distinct sign-in WAVE result | Sign-in heading and labeled Username/Password fields appeared initially. The tab changed to the signed-in dashboard before a guest WAVE result was captured. | Not tested |

## Bugs and reproduction steps

### SHINY-A11Y-01 | Missing or invalid document language

1. Sign in privately and open the dashboard.
2. Run the Chrome WAVE extension in either theme.
3. Inspect Errors. WAVE reports one Language missing or invalid finding.

Chrome's Elements panel also showed an html element with a theme attribute and no visible lang attribute in its opening tag. Set the delivered document's language to English, such as `lang="en"`, and verify it remains present after shinymanager changes the page following sign-in. Repeat both theme scans. A language parameter in an application URL does not establish the HTML document language.

### SHINY-A11Y-02 | Two empty labels remain in the authenticated DOM

1. Run WAVE after sign-in.
2. Expand Errors → Empty form label.
3. Both occurrences are marked as visually hidden by WAVE.

The supplied background mentioned hidden language pickers, but their exact source was not established in this run. Inspect each flagged label and its associated element before choosing a fix. Remove unused controls and their labels together, or give retained controls meaningful programmatic labels. Re-scan both the sign-in page and authenticated page after the change. Hidden status alone does not justify dismissing these findings.

### SHINY-A11Y-03 | Alerts need review

- **Three Select missing label alerts.** WAVE marks all three as visually hidden. Identify the native selects and their relationship to custom widgets. The visible Business control did expose the accessible name Business and was keyboard operable in this run.
- **One Orphaned form label alert.** WAVE places the alert beside Forecast length. Its radio group exposed `aria-labelledby="horizon-label"`, and the two radio options were named and keyboard operable. Review the HTML label/group semantics while preserving that working group name.
- **One Missing first level heading alert.** The page title is visible text, while the dashboard content headings are h2 elements. Give the dashboard a meaningful h1, ideally using its existing visible title and styling.

These are WAVE alerts requiring judgment. Their presence is recorded separately from the three errors.

## Evidence

WAVE screenshots are cropped to its results panel. Phone screenshots are cropped to the emulated page. The initial phone capture used 390 × 844. Later keyboard captures show 390 × 416 after the emulator height changed. The width remained 390px for those captures. JPG files keep the report small.

- [WAVE in dark mode](REV-shiny-wave-dark.jpg)
- [WAVE in light mode](REV-shiny-wave-light.jpg)
- [Light phone view](REV-shiny-phone-light.jpg)
- [Dark phone view](REV-shiny-phone-dark.jpg)
- [Forecast table with visible keyboard focus](REV-shiny-phone-table.jpg)
- [Phone filters reached by keyboard](REV-shiny-phone-filters.jpg)
- [Theme control with visible keyboard focus](REV-shiny-keyboard-theme.jpg)
- [Desktop disclosure focus](REV-shiny-keyboard-table.jpg)

## Limits

- No password or verification code was requested or entered. Sign-in success and a complete signed-out WAVE scan remain unverified in this pass. The three anticipated language-picker issues on the sign-in page were not independently confirmed.
- WAVE's zero contrast-error count covers the scanned rendered states. It does not establish complete WCAG conformance or cover every hover, chart graphic, tooltip, or dynamically changing state.
- Real VoiceOver speech, complete chart exploration with a screen reader, focus handling after server updates, and logout-menu accessibility were not tested.
- Phone checks were visual and keyboard samples in Chrome emulation. Full-page horizontal scroll measurements, other widths, physical devices, other browsers, zoom at 200%, and mobile WAVE scans were not completed.
- No statistical validation, prediction-quality review, load testing, session-security audit, or hosting/reconnection testing was performed.
- No application code, deployment settings, or environment files were edited. Forecast controls were restored to Corner coffee shop, 14 days, and one-offs on, with dark mode restored. Device emulation and DevTools were closed. The original authenticated dashboard tab was left open.
