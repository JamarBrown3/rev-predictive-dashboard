# The sign-in. The username and the password's scrambled form (a "hash")
# come from environment variables, so neither is ever in the code or on
# GitHub. On your Mac they live in .Renviron (Git ignores it). Online they
# live in Connect Cloud's encrypted variables.
dashboard_credentials <- function() {
  user <- Sys.getenv("REV_DASHBOARD_USER")
  hash <- Sys.getenv("REV_DASHBOARD_PASSWORD_HASH")

  # Fail closed: if the login isn't set up, the app refuses to start instead
  # of opening to everyone.
  if (user == "" || hash == "") {
    stop("The login isn't set up. Add REV_DASHBOARD_USER and ",
         "REV_DASHBOARD_PASSWORD_HASH (see GUIDE.md).", call. = FALSE)
  }

  data.frame(
    user = user,
    password = hash,
    is_hashed_password = TRUE, # compare against the hash, never plain text
    stringsAsFactors = FALSE
  )
}
