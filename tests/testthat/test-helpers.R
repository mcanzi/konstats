td_forest <- function(td, ...) {
  ranger::ranger(deleted ~ following + age, data = td, num.trees = 50, seed = 1, ...)
}

four_speakers <- function() {
  data.frame(speaker = rep(paste0("s", 1:4), each = 5), y = factor(rep(c("a", "b"), each = 10)), x = 1:20)
}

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
  withr::local_seed(1)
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
  rf <- td_forest(td, probability = TRUE)
  pd <- partial_dependence(rf, td, "following", levels(td$following), class = "deleted")
  expect_identical(nrow(pd), nlevels(td$following))
  expect_true(all(pd$prediction >= 0 & pd$prediction <= 1))
  expect_error(partial_dependence(rf, td, "age", 30), "class")
  rf_class <- td_forest(td)
  expect_error(partial_dependence(rf_class, td, "age", 30), "probability = TRUE")
})

test_that("cv_speakers() reproduces the cross-validation in the slides", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  accent <- simling::accent
  f <- l1 ~ vot + vowel_ratio + rate
  withr::local_seed(2)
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
  withr::local_seed(10)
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
  d <- four_speakers()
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

test_that("resid_acf() asks for a finite lag", {
  expect_error(resid_acf(1:6, rep(1:2, 3), max_lag = Inf), "`max_lag` must be a whole number")
})

test_that("resid_acf() is the correlation of all pairs in the groups", {
  withr::local_seed(3)
  res <- rnorm(60) + rep(c(0, 5, -5), each = 20)
  group <- rep(1:3, each = 20)
  now <- setdiff(seq_along(res), c(1, 21, 41))
  expect_equal(resid_acf(res, group, max_lag = 1)$acf[2], cor(res[now], res[now - 1]))
})

test_that("partial_dependence() takes `class` as a name only", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  td <- simling::td_deletion
  rf <- td_forest(td, probability = TRUE)
  expect_error(partial_dependence(rf, td, "age", 30, class = factor("deleted")), "Set `class` to one of")
  expect_error(partial_dependence(rf, td, "age", 30, class = c("deleted", "retained")), "Set `class` to one of")
})

test_that("partial_dependence() rejects `class` for a model without classes", {
  d <- data.frame(age = rep(c(20, 80), each = 10), kept = factor(rep(c("yes", "no", "no", "yes"), 5)))
  m <- glm(kept ~ age, data = d, family = binomial)
  expect_error(partial_dependence(m, d, "age", 20, class = "no", type = "response"), "`class` must be left out")
})

test_that("partial_dependence() handles matrices and rejects predictions that are not numbers", {
  d <- data.frame(x = 1:10, y = 2 * (1:10), z = 10:1)
  expect_equal(partial_dependence(lm(cbind(y) ~ x, data = d), d, "x", 3)$prediction, 6)
  expect_equal(partial_dependence(lm(cbind(y, z) ~ x, data = d), d, "x", 3, class = "z")$prediction, 8)
  m <- lm(y + z ~ x, data = d)
  expect_error(partial_dependence(m, d, "x", 3, se.fit = TRUE), "must give numbers")
})

test_that("cv_speakers() works after filtering out a group", {
  skip_if_not_installed("ranger")
  d <- data.frame(speaker = rep(paste0("s", 1:6), each = 5), y = factor(rep(c("a", "b", "c"), each = 10)), x = 1:30)
  cv <- cv_speakers(y ~ x, d[d$y != "a", ], k = 2, num_trees = 10)
  expect_identical(levels(cv$observed), c("b", "c"))
  expect_identical(nrow(cv), 20L)
})

test_that("cv_speakers() never predicts from the speakers", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  accent <- simling::accent[c("speaker", "l1", "vot", "rate")]
  cv <- cv_speakers(l1 ~ vot + rate, accent, num_trees = 20)
  expect_identical(cv_speakers(l1 ~ ., accent, num_trees = 20), cv)
  expect_identical(cv_speakers(l1 ~ . - speaker, accent, num_trees = 20), cv)
  expect_error(cv_speakers(l1 ~ vot + speaker, accent), "cannot be a predictor")
  names(accent)[1] <- "the speaker"
  expect_error(cv_speakers(l1 ~ vot + `the speaker`, accent, speaker = "the speaker"), "cannot be a predictor")
})

test_that("cv_speakers() gives the same result whatever the type and names of the columns", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  accent <- simling::accent
  cv <- cv_speakers(l1 ~ vot, accent, num_trees = 20)
  for (name in c("fold", "k", "i", "group")) {
    renamed <- accent
    names(renamed)[1] <- name
    expect_identical(cv_speakers(l1 ~ vot, renamed, speaker = name, num_trees = 20), cv, label = name)
  }
  expect_identical(cv_speakers(l1 ~ vot, dplyr::group_by(accent, speaker), num_trees = 20), cv)
  accent$l1 <- as.character(accent$l1)
  expect_identical(cv_speakers(l1 ~ vot, accent, num_trees = 20), cv)
  accent$l1 <- factor(accent$l1, ordered = TRUE)
  expect_identical(cv_speakers(l1 ~ vot, accent, num_trees = 20), cv)
})

test_that("cv_speakers() gives observed and predicted values on one scale", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  cv <- cv_speakers(log(rate) ~ vot, simling::accent, num_trees = 20)
  expect_setequal(cv$observed, log(simling::accent$rate))
  expect_equal(mean(cv$observed), mean(cv$predicted), tolerance = 0.05)
})

test_that("cv_speakers() spreads the speakers over the folds when the response varies within them", {
  skip_if_not_installed("ranger")
  d <- data.frame(speaker = rep(paste0("s", 1:7), each = 4), y = factor(rep(c("a", "b"), 14)), x = 1:28)
  cv <- cv_speakers(y ~ x, d, k = 3, num_trees = 10)
  held_out <- dplyr::distinct(cv, speaker, fold)
  expect_identical(nrow(held_out), 7L)
  expect_setequal(as.vector(table(held_out$fold)), c(2, 3))
})

test_that("cv_speakers() asks for a response, two speakers per group and complete columns", {
  skip_if_not_installed("ranger")
  d <- data.frame(speaker = rep(paste0("s", 1:3), each = 5), y = factor(rep(c("a", "a", "b"), each = 5)), x = 1:15)
  expect_error(cv_speakers(~ x, d, k = 2), "with a response")
  expect_error(cv_speakers(y ~ x, d, k = 2), "at least two speakers in every group")
  expect_error(cv_speakers(y ~ x, d[d$y == "a", ], k = 2), "only one group")
  d$x[2] <- NA
  expect_error(cv_speakers(y ~ ., d, k = 2), "missing values in x")
})

test_that("cv_speakers() leaves no random seed behind", {
  skip_if_not_installed("ranger")
  withr::local_preserve_seed()
  if (exists(".Random.seed", globalenv())) rm(".Random.seed", envir = globalenv())
  d <- four_speakers()
  cv_speakers(y ~ x, d, k = 2, num_trees = 10)
  expect_false(exists(".Random.seed", globalenv()))
})

test_that("cv_speakers() evaluates the response once, for all speakers", {
  skip_if_not_installed("ranger")
  skip_if_not_installed("simling")
  accent <- simling::accent
  accent$speed <- cut(accent$rate, 3)
  expect_identical(
    cv_speakers(cut(rate, 3) ~ vot, accent, num_trees = 20),
    cv_speakers(speed ~ vot, accent, num_trees = 20)
  )
  accent$z <- as.numeric(scale(accent$rate))
  expect_identical(cv_speakers(scale(rate) ~ vot, accent, num_trees = 20), cv_speakers(z ~ vot, accent, num_trees = 20))
  half <- \(x) x / 2
  accent$h <- accent$rate / 2
  expect_identical(cv_speakers(half(rate) ~ vot, accent, num_trees = 20), cv_speakers(h ~ vot, accent, num_trees = 20))
})

test_that("cv_speakers() ignores missing values in columns that the formula takes out", {
  skip_if_not_installed("ranger")
  d <- four_speakers()
  d$z <- NA
  expect_identical(cv_speakers(y ~ . - z, d, k = 2, num_trees = 5), cv_speakers(y ~ x, d, k = 2, num_trees = 5))
  expect_error(cv_speakers(y ~ ., d, k = 2, num_trees = 5), "missing values in `?z")
})

test_that("partial_dependence() keeps the order of ordered factors", {
  skip_if_not_installed("rpart")
  skip_if_not_installed("simling")
  td <- simling::td_deletion
  td$following <- factor(td$following, ordered = TRUE)
  model <- rpart::rpart(deleted ~ following + age, data = td)
  pd <- partial_dependence(model, td, "following", levels(td$following), class = "deleted")
  expect_identical(pd$value, levels(td$following))
})

test_that("partial_dependence() stops for values that a character column does not have", {
  d <- data.frame(y = c(1, 2, 3, 4), x = c("a", "a", "b", "b"))
  model <- stats::lm(y ~ x, data = d)
  expect_identical(partial_dependence(model, d, "x", "b")$prediction, 3.5)
  expect_error(partial_dependence(model, d, "x", "B"), "\"B\" is not")
})

test_that("partial_dependence() says when the classes of a model have no names", {
  skip_if_not_installed("ranger")
  d <- data.frame(y = rep(c(TRUE, FALSE), 10), x = 1:20)
  model <- ranger::ranger(y ~ x, data = d, probability = TRUE, num.trees = 5, seed = 1)
  expect_error(partial_dependence(model, d, "x", 1, class = "TRUE"), "names of the classes")
})
