match_course <- function(course) {
  if (!is.character(course) || length(course) != 1) {
    cli::cli_abort("{.arg course} must be {.val statistics} or {.val advanced}.")
  }
  course <- tolower(course)
  if (!course %in% c("statistics", "advanced")) {
    cli::cli_abort("{.arg course} must be {.val statistics} or {.val advanced}, not {.val {course}}.")
  }
  course
}

course_name <- function(course) {
  c(statistics = "Statistics", advanced = "Advanced Statistics")[course]
}

course_folder <- function(course) {
  c(statistics = "statistics", advanced = "advanced_statistics")[course]
}

check_flag <- function(x, arg = rlang::caller_arg(x), call = rlang::caller_env()) {
  if (!rlang::is_bool(x)) {
    cli::cli_abort("{.arg {arg}} must be {.code TRUE} or {.code FALSE}.", call = call)
  }
  invisible(x)
}

check_whole <- function(x, min = -Inf, arg = rlang::caller_arg(x), call = rlang::caller_env()) {
  if (!rlang::is_scalar_integerish(x, finite = TRUE) || x < min) {
    cli::cli_abort("{.arg {arg}} must be a whole number{if (min > -Inf) paste(' of', min, 'or more') else ''}.", call = call)
  }
  invisible(x)
}

map_plain <- function(.x, .f) {
  tryCatch(purrr::map(.x, .f), purrr_error_indexed = \(e) rlang::cnd_signal(e$parent))
}

course_repos <- function() {
  repos <- getOption("repos")
  repos <- repos[!is.na(repos) & repos != "@CRAN@"]
  if (!"CRAN" %in% names(repos)) {
    repos <- c(repos, CRAN = "https://cloud.r-project.org")
  }
  repos
}
