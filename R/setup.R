#' The packages each course uses
#'
#' Lists the packages used in the slides and tutorials of each course.
#' [install_course()] installs them and [check_setup()] tells you which are
#' missing.
#'
#' @param course Which course: `"statistics"` or `"advanced"`. `NULL`, the
#'   default, lists both.
#'
#' @return A tibble with one row per package and course, and the columns:
#' \describe{
#'   \item{course}{`"statistics"` or `"advanced"`.}
#'   \item{package}{Name of the package.}
#'   \item{use}{What the package is used for in the course.}
#' }
#' @export
#' @examples
#' course_packages()
#' course_packages("advanced")
course_packages <- function(course = NULL) {
  packages <- packages_meta()
  if (is.null(course)) {
    return(packages)
  }
  packages[packages$course == match_course(course), ]
}

#' Install the packages of a course
#'
#' Installs the packages a course uses that are not installed yet, with
#' [utils::install.packages()] from the repositories set in
#' `getOption("repos")`, and from CRAN if it is not among them. Run it once
#' before the first session of a course, and [check_setup()] afterwards.
#' Installing konstats with
#' `install.packages("konstats", dependencies = TRUE)` installs the packages
#' of both courses at once.
#'
#' @inheritParams check_setup
#' @param update If `TRUE`, also reinstall the packages that are already
#'   installed, to get their latest versions.
#'
#' @return The names of the packages it installed, invisibly. Packages that
#'   could not be installed are left out, and a message names them. With
#'   `update = TRUE`, a package that could not be updated keeps its old version
#'   and stays in the result; the warnings of `install.packages()` name it.
#' @export
#' @examplesIf interactive()
#' install_course("statistics")
#' install_course("advanced")
install_course <- function(course = "statistics", update = FALSE) {
  course <- match_course(course)
  check_flag(update)
  packages <- course_packages(course)$package
  todo <- if (update) packages else packages[!is_installed(packages)]
  if (length(todo) == 0) {
    cli::cli_alert_success("All packages of {course_name(course)} are installed.")
    return(invisible(character()))
  }
  cli::cli_alert_info("Installing {length(todo)} package{?s}: {.pkg {todo}}")
  utils::install.packages(todo, repos = course_repos())
  done <- is_installed(todo)
  if (!all(done)) {
    cli::cli_alert_danger("Not installed: {.pkg {todo[!done]}}. The warnings of {.fn install.packages} say why.")
  }
  invisible(todo[done])
}

#' Check that your computer is ready for a course
#'
#' Checks that your version of R can run the code of the course (Statistics
#' needs R 4.2 or later) and that every package the course uses is installed.
#' It also checks that your version of simling has every data set the slides of
#' the course use. It installs nothing. Run it before the first session, and
#' again whenever course code fails on your computer.
#'
#' @param course Which course: `"statistics"` or `"advanced"`.
#'
#' @return A tibble with one row per package and the columns `package`,
#'   `installed` (`TRUE` or `FALSE`) and `version`, invisibly. The function
#'   is called for the report it prints.
#' @export
#' @examples
#' check_setup("statistics")
check_setup <- function(course = "statistics") {
  course <- match_course(course)
  cli::cli_h2("Setup for {course_name(course)}")
  report_r(getRversion(), course)

  packages <- course_packages(course)$package
  installed <- is_installed(packages)
  version <- vapply(packages, package_version_or_na, character(1), USE.NAMES = FALSE)
  report <- tibble::tibble(package = packages, installed = installed, version = version)

  if (all(installed)) {
    cli::cli_alert_success("All {length(packages)} packages are installed.")
  } else {
    cli::cli_alert_danger("Missing: {.pkg {packages[!installed]}}")
    cli::cli_alert_info("Run {.run konstats::install_course(\"{course}\")} to install them.")
  }

  if (is_installed("simling")) {
    needed <- course_datasets(course)
    absent <- needed[!has_dataset("simling", needed)]
    if (length(absent) > 0) {
      cli::cli_alert_danger("simling is too old for the course: it has no {.code {absent}}.")
      cli::cli_alert_info("Run {.run utils::install.packages(\"simling\")} to update it.")
    }
  }

  invisible(report)
}

packages_meta <- function() {
  tibble::tribble(
    ~course, ~package, ~use,
    "statistics", "tidyverse", "Data wrangling and figures",
    "statistics", "simling", "Simulated linguistic data sets",
    "statistics", "palmerpenguins", "The penguins data of the first lectures",
    "statistics", "broom", "Model results as tibbles",
    "statistics", "janitor", "Cleaning column names",
    "statistics", "effsize", "Effect sizes",
    "statistics", "lme4", "Mixed models",
    "statistics", "lmerTest", "p-values for mixed models",
    "statistics", "simr", "Power analysis by simulation",
    "statistics", "swirl", "Interactive R lessons",
    "advanced", "simling", "Simulated linguistic data sets",
    "advanced", "tidyverse", "Data wrangling and figures",
    "advanced", "broom", "Model results as tibbles",
    "advanced", "lme4", "Mixed models",
    "advanced", "lmerTest", "p-values for mixed models",
    "advanced", "mgcv", "Generalised additive (mixed) models",
    "advanced", "tidygam", "Predictions from GAMs as tibbles",
    "advanced", "itsadug", "Plots and autocorrelation for GAMMs",
    "advanced", "rpart", "Classification and regression trees",
    "advanced", "ranger", "Random forests",
    "advanced", "simr", "Power analysis by simulation",
    "advanced", "psych", "Factor analysis",
    "advanced", "GPArotation", "Rotations for factor analysis",
    "advanced", "lavaan", "Confirmatory factor analysis",
    "advanced", "cluster", "Silhouettes and k-medoids for cluster analysis",
    "advanced", "mclust", "Gaussian mixtures and the adjusted Rand index",
    "advanced", "patchwork", "Combining figures",
    "advanced", "ggeffects", "Model predictions for figures",
    "advanced", "ggrepel", "Labels that do not overlap",
    "advanced", "ggridges", "Ridgeline plots"
  )
}

report_r <- function(version, course) {
  if (course == "advanced" || version >= "4.2.0") {
    cli::cli_alert_success("R {version}")
  } else {
    cli::cli_alert_danger("R {version} is too old: the slides of {course_name(course)} have code that needs R 4.2 or later.")
    cli::cli_alert_info("Install the current version from {.url https://cran.r-project.org}.")
  }
}

is_installed <- function(packages) {
  nzchar(vapply(packages, \(package) system.file(package = package), character(1), USE.NAMES = FALSE))
}

package_version_or_na <- function(package) {
  if (!is_installed(package)) {
    return(NA_character_)
  }
  as.character(utils::packageVersion(package))
}

course_datasets <- function(course) {
  datasets <- lectures(course)$datasets
  datasets <- trimws(unlist(strsplit(datasets[!is.na(datasets)], ",")))
  setdiff(unique(datasets), "penguins")
}

has_dataset <- function(package, dataset) {
  dataset %in% utils::data(package = package)$results[, "Item"]
}
