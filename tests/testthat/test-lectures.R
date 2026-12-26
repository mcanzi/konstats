test_that("lectures() lists 12 lectures per course, numbered from 1", {
  lecs <- lectures()
  expect_s3_class(lecs, "tbl_df")
  for (course in c("statistics", "advanced")) {
    expect_identical(lectures(course)$number, 1:12)
  }
})

test_that("every data set listed is in simling or is penguins", {
  skip_if_not_installed("simling")
  sets <- unlist(strsplit(lectures()$datasets, ", "))
  simling_sets <- utils::data(package = "simling")$results[, "Item"]
  expect_true(all(sets %in% c(simling_sets, "penguins")), label = paste(setdiff(sets, c(simling_sets, "penguins")), collapse = ", "))
})

test_that("slide addresses point to the course folders", {
  expect_match(lectures()$slides, "^https://mcanzi[.]de/(statistics|advanced_statistics)/[0-9]{2}_[a-z0-9_]+[.]html$")
  expect_identical(slides("linear mixed models", open = FALSE), "https://mcanzi.de/statistics/10_mixed_models.html")
  expect_error(slides(13, open = FALSE), "no lecture 13")
  expect_identical(slides(4, open = FALSE), "https://mcanzi.de/statistics/04_linear_models.html")
})

test_that("slides() finds a lecture by its topic", {
  expect_identical(slides("Random forests", course = "advanced", open = FALSE), "https://mcanzi.de/advanced_statistics/05_random_forests.html")
  expect_error(slides("in practice", course = "advanced", open = FALSE), "matches 4 lectures")
  expect_error(slides("bayes", open = FALSE), "No lecture")
  expect_error(slides(20, open = FALSE), "no lecture 20")
  expect_error(slides(c(1, 2), open = FALSE), "one lecture")
  expect_error(slides(" ", open = FALSE), "one lecture")
  expect_error(slides("models (", open = FALSE), "No lecture")
})

test_that("slides() checks `open`", {
  expect_error(slides(4, open = NA), "`open` must be `TRUE` or `FALSE`")
  expect_error(slides(4, open = "no"), "`open` must be `TRUE` or `FALSE`")
})

test_that("slides() opens the address it returns", {
  opened <- NULL
  local_mocked_bindings(browseURL = \(url) opened <<- url, .package = "utils")
  expect_identical(slides("wrangling", open = TRUE), opened)
  expect_match(opened, "02_data_wrangling")
})
