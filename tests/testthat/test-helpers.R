test_that("resid_acf() is 1 at lag 0 and never pairs residuals across groups", {
  res <- c(1, 2, 3, 4, 1, 2, 3, 4)
  group <- rep(c("a", "b"), each = 4)
  acf <- resid_acf(res, group, max_lag = 2)
  expect_s3_class(acf, "tbl_df")
  expect_named(acf, c("lag", "acf"))
  expect_identical(acf$lag, 0:2)
  expect_equal(acf$acf[1], 1)
  expect_equal(acf$acf, c(1, 1, 1))
})

test_that("resid_acf() recovers the autocorrelation of an AR(1) series", {
  set.seed(1)
  res <- unlist(lapply(1:200, \(i) as.numeric(stats::arima.sim(list(ar = 0.7), n = 30))))
  group <- rep(1:200, each = 30)
  acf <- resid_acf(res, group, max_lag = 3)
  expect_equal(acf$acf[2], 0.7, tolerance = 0.05)
  expect_equal(acf$acf[3], 0.49, tolerance = 0.05)
})

test_that("resid_acf() asks for residuals and groups of the same length", {
  expect_error(resid_acf(1:5, 1:4), "same length")
  expect_error(resid_acf(1:4, 1:4, max_lag = -1), "max_lag")
})

test_that("partial_dependence() averages predictions over the data", {
  d <- data.frame(x = 1:10, z = rep(c(0, 1), 5))
  d$y <- 2 * d$x + 5 * d$z
  m <- lm(y ~ x + z, data = d)
  pd <- partial_dependence(m, d, "x", c(0, 10))
  expect_named(pd, c("value", "prediction"))
  expect_equal(pd$prediction, c(2.5, 22.5))
  expect_error(partial_dependence(m, d, "w", 1), "no column")
})

test_that("partial_dependence() keeps factor levels and picks a class", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  td <- simling::td_deletion
  rf <- ranger::ranger(deleted ~ following + age, data = td, num.trees = 50, probability = TRUE, seed = 1)
  pd <- partial_dependence(rf, td, "following", levels(td$following), class = "deleted")
  expect_identical(nrow(pd), nlevels(td$following))
  expect_true(all(pd$prediction >= 0 & pd$prediction <= 1))
  expect_error(partial_dependence(rf, td, "age", 30), "class")
  rf_class <- ranger::ranger(deleted ~ following + age, data = td, num.trees = 50, seed = 1)
  expect_error(partial_dependence(rf_class, td, "age", 30), "probability = TRUE")
})

test_that("cv_speakers() reproduces the cross-validation in the slides", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  accent <- simling::accent
  f <- l1 ~ vot + vowel_ratio + rate
  set.seed(2)
  folds <- dplyr::distinct(accent, speaker, l1) |>
    dplyr::mutate(fold = sample(rep(1:5, length.out = dplyr::n())), .by = l1)
  slides <- purrr::map(1:5, \(k) {
    train <- dplyr::filter(accent, speaker %in% folds$speaker[folds$fold != k])
    test <- dplyr::filter(accent, speaker %in% folds$speaker[folds$fold == k])
    m <- ranger::ranger(f, data = train, num.trees = 100, seed = k)
    tibble::tibble(speaker = test$speaker, l1 = test$l1, pred = stats::predict(m, test)$predictions)
  }) |>
    purrr::list_rbind()

  cv <- cv_speakers(f, accent, num_trees = 100)
  expect_named(cv, c("speaker", "fold", "observed", "predicted"))
  expect_identical(cv$speaker, slides$speaker)
  expect_identical(cv$predicted, slides$pred)
})

test_that("cv_speakers() keeps every fold balanced and leaves the random seed alone", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  accent <- simling::accent
  set.seed(10)
  before <- .Random.seed
  cv <- cv_speakers(l1 ~ vot, accent, num_trees = 20)
  expect_identical(.Random.seed, before)
  held_out <- dplyr::distinct(cv, speaker, fold, observed)
  expect_true(all(table(held_out$fold, held_out$observed) == 3))
  expect_identical(nrow(cv), nrow(accent))
  expect_error(cv_speakers(l1 ~ vot, accent, speaker = "talker"), "talker")
  expect_error(cv_speakers(l1 ~ vot, accent, k = 16), "between 2 and 15")
})

test_that("theme_paper() is a complete ggplot2 theme", {
  th <- theme_paper(base_size = 14)
  expect_s3_class(th, "theme")
  expect_identical(th$legend.position, "bottom")
  expect_identical(th$text$size, 14)
})

test_that("resid_acf() is NA at lags as long as the groups", {
  acf <- resid_acf(c(1, 3, 2, 5, 4, 6), rep(1:2, each = 3), max_lag = 4)
  expect_identical(nrow(acf), 5L)
  expect_true(all(is.na(acf$acf[acf$lag >= 2])))
})

test_that("partial_dependence() passes arguments to predict()", {
  d <- data.frame(age = rep(c(20, 80), each = 10), deleted = rep(c(0, 1, 1, 0), 5))
  m <- glm(deleted ~ age, data = d, family = binomial)
  pd <- partial_dependence(m, d, "age", c(20, 80), type = "response")
  expect_true(all(pd$prediction > 0 & pd$prediction < 1))
  expect_error(partial_dependence(m, d, c("age", "rate"), 20), "one column")
})

test_that("cv_speakers() asks for a whole number of folds", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  expect_error(cv_speakers(l1 ~ vot, simling::accent, k = 2.5), "between 2")
  expect_error(cv_speakers(l1 ~ vot, simling::accent, k = 1), "between 2")
})

test_that("resid_acf() rejects input it cannot use", {
  expect_error(resid_acf(letters[1:6], rep(1:2, 3)), "numeric vector")
  expect_error(resid_acf(numeric(), character()), "numeric vector")
  expect_error(resid_acf(1:6, c(1, 1, NA, NA, 2, 2)), "missing values")
  expect_error(resid_acf(1:6, rep(1:2, 3), max_lag = "a"), "whole number")
})

test_that("partial_dependence() rejects empty data, empty values and unknown levels", {
  d <- data.frame(x = 1:10, f = factor(rep(c("a", "b"), 5)))
  d$y <- 2 * d$x + (d$f == "b")
  m <- lm(y ~ x + f, data = d)
  expect_error(partial_dependence(m, d[0, ], "x", 1:2), "at least one row")
  expect_error(partial_dependence(m, as.list(d), "x", 1), "data frame")
  expect_error(partial_dependence(m, d, "x", numeric()), "at least one value")
  expect_error(partial_dependence(m, d, "f", c("a", "c")), "not a level")
  expect_identical(nrow(partial_dependence(m, d, "f", c("a", "b"))), 2L)
})

test_that("cv_speakers() asks for a formula, a data frame and two speakers", {
  skip_if_not_installed("ranger")
  d <- data.frame(speaker = rep(c("s1", "s2"), each = 5), y = factor(rep(c("a", "b"), each = 5)), x = 1:10)
  expect_error(cv_speakers("y ~ x", d), "formula")
  expect_error(cv_speakers(y ~ x, as.list(d)), "data frame")
  expect_error(cv_speakers(y ~ x, d[0, ]), "two speakers")
})

test_that("theme_paper() asks for a positive base size", {
  expect_error(theme_paper("a"), "positive number")
  expect_error(theme_paper(-1), "positive number")
})

test_that("partial_dependence() checks values and shows prediction errors plainly", {
  d <- data.frame(y = c(1, 3, 2, 5, 4, 6), x = 1:6, f = factor(c("a", "b", "a", "b", "a", "b")))
  m <- lm(y ~ x + f, data = d)
  expect_error(partial_dependence(m, d, "x", NA), "no missing values")
  expect_error(partial_dependence(m, d, "x", "a"), "must be numbers")
  d$g <- as.character(d$f)
  m2 <- lm(y ~ g, data = d)
  err <- expect_error(partial_dependence(m2, d, "g", "z"))
  expect_no_match(conditionMessage(err), "In index")
})

test_that("cv_speakers() checks its arguments and missing values", {
  skip_if_not_installed("ranger")
  d <- data.frame(speaker = rep(paste0("s", 1:4), each = 5), y = factor(rep(c("a", "b"), each = 10)), x = 1:20)
  expect_error(cv_speakers(y ~ x, d, k = 2, speaker = c("speaker", "y")), "name of one column")
  expect_error(cv_speakers(y ~ x, d, k = 2, seed = "a"), "`seed` must be a whole number")
  expect_error(cv_speakers(y ~ x, d, k = 2, num_trees = 0), "`num_trees` must be")
  d$x[3] <- NA
  expect_error(cv_speakers(y ~ x, d, k = 2), "missing values in")
  d$x[3] <- 3
  expect_identical(nrow(cv_speakers(y ~ ., d[c("speaker", "y", "x")], k = 2, num_trees = 10)), 20L)
})

test_that("resid_acf() gives NA without a warning when residuals do not vary", {
  expect_no_warning(out <- resid_acf(rep(1, 6), rep("a", 6), max_lag = 1))
  expect_true(all(is.na(out$acf)))
})

test_that("theme_paper() checks the font family", {
  expect_error(theme_paper(11, 3), "font family")
  expect_error(theme_paper(11, NA), "font family")
})
