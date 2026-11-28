# Small fixes for things WAVE flagged in code we didn't write (Shiny and
# shinymanager). Each one keeps the page working the same for everyone.

# Shiny's radio buttons put their title in a <label> that points at a <div>,
# which WAVE calls an "orphaned label" (a label with no box to label). A
# <span> with the same id works better: the group still uses it as its name
# for screen readers, through aria-labelledby.
radio_group <- function(...) {
  htmltools::tagQuery(shiny::radioButtons(...))$
    find("label.control-label")$
    removeAttrs("for")$
    each(function(el, i) el$name <- "span")$
    allTags()
}

# Wraps the signed-in and sign-in pages before they're sent to the browser:
# - sets the page language to English, so screen readers pronounce it right;
# - makes the sign-in title an <h1>;
# - removes shinymanager's hidden, unused pickers (page and language). They
#   have empty labels, which WAVE counts as errors, and this app never uses
#   them (no admin page, English only).
accessible_page <- function(secured_ui) {
  function(request) {
    page <- htmltools::tagQuery(secured_ui(request))
    for (id in c("#shinymanager_where", "#shinymanager_language", "#auth-language")) {
      page$find(id)$parents(".shiny-input-container")$remove()
      page$resetSelected()
    }
    # The sign-in page also fills in a language picker after it loads.
    page$find("#auth-update_shinymanager_language")$remove()
    page$resetSelected()
    # The sign-in title is the page's main heading, so it should be an <h1>
    # (class "h3" keeps it the same size).
    page$find("#auth-shinymanager-auth-head")$
      each(function(el, i) el$name <- "h1")$
      addClass("h3")
    page$resetSelected()
    page <- page$allTags()
    attr(page, "lang") <- "en"
    page
  }
}
