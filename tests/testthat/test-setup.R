test_that("course_packages() lists both courses, without duplicates", {
  packages <- course_packages()
  expect_s3_class(packages, "tbl_df")
  expect_setequal(unique(packages$course), c("statistics", "advanced"))
  expect_false(anyDuplicated(packages[c("course", "package")]) > 0)
  expect_identical(unique(course_packages("advanced")$course), "advanced")
})

test_that("the packages of both courses are in Suggests, not Imports", {
  desc <- read.dcf(system.file("DESCRIPTION", package = "konstats"), fields = c("Imports", "Suggests"))
  deps <- function(field) trimws(sub("\\(.*", "", strsplit(desc[, field], ",")[[1]]))
  course <- unique(course_packages()$package)
  expect_true(all(course %in% deps("Suggests")))
  expect_false(any(course %in% deps("Imports")))
})

test_that("check_setup() returns one row per package", {
  report <- suppressMessages(check_setup("statistics"))
  expect_s3_class(report, "tbl_df")
  expect_identical(report$package, course_packages("statistics")$package)
  expect_type(report$installed, "logical")
  expect_identical(report$installed, nzchar(vapply(report$package, \(p) system.file(package = p), character(1), USE.NAMES = FALSE)))
  expect_null(names(report$installed))
})

test_that("simling has every data set the slides use", {
  skip_if_not_installed("simling")
  for (course in c("statistics", "advanced")) {
    needed <- konstats:::course_datasets(course)
    expect_gt(length(needed), 0)
    expect_true(all(konstats:::has_dataset("simling", needed)), label = course)
  }
  expect_false("penguins" %in% konstats:::course_datasets("statistics"))
})

test_that("a course must be statistics or advanced", {
  expect_error(course_packages("maths"), "statistics")
  expect_error(check_setup(c("statistics", "advanced")), "statistics")
  expect_identical(nrow(course_packages("Advanced")), nrow(course_packages("advanced")))
})

test_that("install_course() installs nothing when every package is there", {
  local_mocked_bindings(is_installed = \(packages) rep(TRUE, length(packages)))
  expect_identical(suppressMessages(install_course("advanced")), character())
  expect_error(install_course("statistics", update = NA), "update")
})

test_that("install_course() installs from CRAN when no repository is set", {
  withr::local_options(repos = c(CRAN = "@CRAN@"))
  expect_identical(course_repos(), c(CRAN = "https://cloud.r-project.org"))
  withr::local_options(repos = c(CRAN = "https://cran.example.org", universe = "https://mcanzi.r-universe.dev"))
  expect_identical(
    course_repos(),
    c(CRAN = "https://cran.example.org", universe = "https://mcanzi.r-universe.dev")
  )
})

test_that("install_course() returns only the packages that are installed afterwards", {
  there <- setdiff(course_packages("statistics")$package, c("broom", "swirl"))
  local_mocked_bindings(is_installed = \(packages) packages %in% there)
  local_mocked_bindings(install.packages = \(pkgs, ...) there <<- c(there, "broom"), .package = "utils")
  messages <- capture_messages(installed <- install_course("statistics"))
  expect_identical(installed, "broom")
  expect_match(messages, "Not installed: swirl", all = FALSE)
})

test_that("install_course() asks for every package when updating", {
  asked <- NULL
  local_mocked_bindings(is_installed = \(packages) rep(TRUE, length(packages)))
  local_mocked_bindings(install.packages = \(pkgs, ...) asked <<- pkgs, .package = "utils")
  installed <- suppressMessages(install_course("statistics", update = TRUE))
  expect_identical(asked, course_packages("statistics")$package)
  expect_identical(installed, asked)
})

test_that("check_setup() names missing packages and an old simling", {
  local_mocked_bindings(is_installed = \(packages) packages == "simling", has_dataset = \(package, dataset) dataset != "accent")
  local_mocked_bindings(packageVersion = \(...) package_version("0.1.0"), .package = "utils")
  messages <- capture_messages(report <- check_setup("advanced"))
  expect_match(messages, "Missing: tidyverse", all = FALSE)
  expect_match(messages, "install_course", all = FALSE)
  expect_match(messages, "simling is too old for the course: it has no `accent`", all = FALSE)
  expect_identical(report$package[report$installed], "simling")
  expect_identical(report$version[!report$installed], rep(NA_character_, nrow(report) - 1))
})

test_that("check_setup() says when R is too old for the slides", {
  messages <- capture_messages(report_r(numeric_version("4.1.3"), "statistics"))
  expect_match(messages, "R 4.1.3 is too old", fixed = TRUE, all = FALSE)
  expect_no_match(capture_messages(report_r(numeric_version("4.10.0"), "statistics")), "too old")
  expect_no_match(capture_messages(report_r(numeric_version("4.1.3"), "advanced")), "too old")
  messages <- capture_messages(check_setup("statistics"))
  expect_match(messages, paste("R", getRversion()), fixed = TRUE, all = FALSE)
})
