#' Autocorrelation of residuals within groups
#'
#' Computes the autocorrelation of model residuals within each trajectory,
#' time series or other group, for lags from 0 to `max_lag`. At lag 1 it is
#' the correlation between each residual and the residual one measurement
#' earlier in the same group; lag 2 skips one measurement, and so on.
#' Residuals are never paired across groups. Used in Advanced Statistics to
#' check GAMMs for autocorrelated residuals.
#'
#' All pairs of residuals go into one correlation, so differences between the
#' groups that the model has missed raise the autocorrelation.
#' `itsadug::acf_resid()` with `split_pred` computes the autocorrelation in
#' each group, around the mean of the group, and averages it, which gives
#' lower values, above all for short groups and groups that differ.
#'
#' The residuals must be in the order of the data, sorted by time within
#' each group, and `res` and `group` must have the same length: if the model
#' dropped rows with missing values, drop them from `group` too.
#'
#' @param res Residuals of a model, such as `residuals(m)`.
#' @param group The trajectory or series each residual belongs to, such as
#'   `data$traj`.
#' @param max_lag The largest lag, in measurements.
#'
#' @return A tibble with one row per lag and the columns `lag` and `acf`.
#'   The autocorrelation at lag 0 is 1. It is `NA` at lags where fewer than
#'   three pairs of residuals are left, such as lags as long as the groups,
#'   and where the residuals do not vary.
#' @export
#' @examples
#' res <- c(1, 2, 3, 4, 1, 2, 3, 4)
#' resid_acf(res, rep(c("a", "b"), each = 4), max_lag = 2)
#'
#' @examplesIf rlang::is_installed("simling")
#' m <- lm(f2 ~ time, data = simling::price_f2)
#' resid_acf(residuals(m), simling::price_f2$traj)
resid_acf <- function(res, group, max_lag = 8) {
  if (!is.numeric(res) || length(res) == 0) {
    cli::cli_abort("{.arg res} must be a numeric vector of residuals, not {.obj_type_friendly {res}}.")
  }
  if (length(res) != length(group)) {
    cli::cli_abort(c(
      "{.arg res} and {.arg group} must have the same length, not {length(res)} and {length(group)}.",
      i = "If the model dropped rows with missing values, drop them from {.arg group} too."
    ))
  }
  if (anyNA(group)) {
    cli::cli_abort("{.arg group} has missing values: every residual needs a group.")
  }
  check_whole(max_lag, min = 0)
  d <- tibble::tibble(res = res, group = group)
  map_plain(0:max_lag, \(l) {
    d |>
      dplyr::mutate(res_lag = dplyr::lag(.data$res, l), .by = "group") |>
      dplyr::summarise(acf = lag_cor(.data$res, .data$res_lag)) |>
      dplyr::mutate(lag = l)
  }) |>
    purrr::list_rbind() |>
    dplyr::relocate("lag")
}

#' Partial dependence of a model on one predictor
#'
#' Sets one predictor to the same value in every row of the data, predicts,
#' averages the predictions, and repeats for each value (Friedman, 2001).
#' Plotted against the values, the result shows how the predictions change
#' with the predictor, averaged over the other predictors. Used in Advanced
#' Statistics for random forests from ranger, but it works with any model
#' that has a `predict()` method.
#'
#' @param model A fitted model. For a classification forest from ranger,
#'   fit it with `probability = TRUE`.
#' @param data The data to predict for, usually the data the model was
#'   fitted to.
#' @param var Name of the predictor, as a string.
#' @param values Values of the predictor to set, such as
#'   `seq(18, 80, by = 2)`. For a factor, levels of the factor; for a
#'   character column, values that it has in `data`.
#' @param class For models that predict a probability for each class: the
#'   class whose probability to average, such as `"deleted"`. Leave it out for
#'   models that predict one number per row, such as `glm()`.
#' @param ... Passed on to `predict()`. For a logistic regression from
#'   `glm()`, use `type = "response"` to average probabilities instead of
#'   log-odds.
#'
#' @return A tibble with one row per value and the columns `value` and
#'   `prediction`, the mean prediction (or probability of `class`). It is
#'   `NA` if the model has no prediction for some row of `data`, such as a row
#'   with a missing value in another predictor.
#' @references Friedman, J. H. (2001). Greedy function approximation: A
#'   gradient boosting machine. *Annals of Statistics, 29*(5), 1189-1232.
#'   \doi{10.1214/aos/1013203451}
#' @export
#' @examples
#' m <- lm(mpg ~ wt + hp, data = mtcars)
#' partial_dependence(m, mtcars, "wt", c(2, 3, 4))
#'
#' @examplesIf rlang::is_installed("simling")
#' td <- simling::td_deletion
#' m <- glm(deleted ~ age + rate, data = td, family = binomial)
#' partial_dependence(m, td, "age", c(20, 50, 80), type = "response")
#'
#' @examplesIf rlang::is_installed(c("simling", "ranger"))
#' rf <- ranger::ranger(deleted ~ following + morph + rate + age, data = td,
#'   num.trees = 200, probability = TRUE, seed = 1)
#' partial_dependence(rf, td, "age", seq(20, 80, by = 10), class = "deleted")
partial_dependence <- function(model, data, var, values, class = NULL, ...) {
  if (!is.data.frame(data) || nrow(data) == 0) {
    cli::cli_abort("{.arg data} must be a data frame with at least one row.")
  }
  if (!is.character(var) || length(var) != 1) {
    cli::cli_abort("{.arg var} must be the name of one column, such as {.val age}.")
  }
  if (!var %in% names(data)) {
    cli::cli_abort("{.arg data} has no column {.val {var}}.")
  }
  if (length(values) == 0 || anyNA(values)) {
    cli::cli_abort("{.arg values} must have at least one value and no missing values.")
  }
  if (is.numeric(data[[var]]) && !is.numeric(values)) {
    cli::cli_abort("{.field {var}} is numeric, so {.arg values} must be numbers, not {.obj_type_friendly {values}}.")
  }
  known <- if (is.factor(data[[var]])) levels(data[[var]]) else if (is.character(data[[var]])) unique(data[[var]])
  if (!is.null(known) && !all(values %in% known)) {
    bad <- setdiff(as.character(values), known)
    cli::cli_abort("{.val {bad}} {?is/are} not {?a level/levels} of {.field {var}}, which has {.val {known}}.")
  }
  call <- rlang::current_env()
  map_plain(values, \(v) {
    column <- rep(v, nrow(data))
    if (is.factor(data[[var]])) {
      column <- factor(column, levels = known, ordered = is.ordered(data[[var]]))
    }
    data[[var]] <- column
    pred <- stats::predict(model, data, ...)
    if (is.list(pred) && !is.null(pred$predictions)) {
      pred <- pred$predictions
    }
    if (is.factor(pred) || is.character(pred)) {
      cli::cli_abort(c(
        "The model predicts classes, not probabilities.",
        i = "For a forest from ranger, fit it with {.code probability = TRUE}."
      ), call = call)
    }
    if (is.matrix(pred) && (ncol(pred) > 1 || !is.null(class))) {
      if (is.null(colnames(pred))) {
        cli::cli_abort("The predictions lack the names of the classes. Fit the model with a factor as the response.", call = call)
      }
      if (!rlang::is_string(class) || !class %in% colnames(pred)) {
        cli::cli_abort("Set {.arg class} to one of {.val {colnames(pred)}}.", call = call)
      }
      pred <- pred[, class]
    } else if (!is.null(class)) {
      cli::cli_abort("The model predicts one number per row and no classes, so {.arg class} must be left out.", call = call)
    }
    if (!is.numeric(pred)) {
      cli::cli_abort("{.fn predict} must give numbers for this model, not {.obj_type_friendly {pred}}.", call = call)
    }
    tibble::tibble(value = v, prediction = mean(pred))
  }) |>
    purrr::list_rbind()
}

#' Cross-validate a random forest by speaker
#'
#' Splits the speakers into `k` folds, fits a random forest from ranger on
#' all folds but one, and predicts the tokens of the speakers left out, so
#' that every token is predicted by a forest that never saw its speaker.
#' This estimates the accuracy for new speakers, which the out-of-bag
#' accuracy overestimates when tokens of the same speaker are alike.
#'
#' When the response is a categorical variable with one value per speaker, such
#' as the L1, the speakers of each group are spread as evenly as possible over
#' the folds. With the default seed, the folds and forests are the ones in the
#' slides of Advanced Statistics, session 6.
#'
#' @param formula Formula of the forest, such as `l1 ~ vot + vowel_ratio + rate`.
#'   In `l1 ~ .`, the dot stands for every other column but the speakers.
#' @param data A data frame with one row per token.
#' @param speaker Name of the column with the speakers, as a string. It cannot
#'   be a predictor, because the forest has not seen the speakers it predicts.
#' @param k Number of folds.
#' @param seed Seed for assigning speakers to folds and for breaking ties
#'   between the votes of the trees. The forest of fold `i` uses seed `i`.
#'   Your own random seed is left as it was.
#' @param num_trees Number of trees in each forest.
#'
#' @return A tibble with one row per token and the columns `speaker`,
#'   `fold`, `observed` and `predicted`. For a categorical response, the
#'   accuracy for new speakers is `mean(cv$predicted == cv$observed)`.
#' @export
#' @examplesIf rlang::is_installed(c("simling", "ranger"))
#' cv <- cv_speakers(l1 ~ vot + vowel_ratio + rate, simling::accent, num_trees = 100)
#' mean(cv$predicted == cv$observed)
cv_speakers <- function(formula, data, speaker = "speaker", k = 5, seed = 2, num_trees = 500) {
  rlang::check_installed("ranger", "to fit random forests with `cv_speakers()`.")
  if (!rlang::is_formula(formula, lhs = TRUE)) {
    cli::cli_abort("{.arg formula} must be a formula with a response, such as {.code l1 ~ vot + rate}.")
  }
  if (!is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame, not {.obj_type_friendly {data}}.")
  }
  if (!rlang::is_string(speaker)) {
    cli::cli_abort("{.arg speaker} must be the name of one column, such as {.val speaker}.")
  }
  check_whole(seed)
  check_whole(num_trees, min = 1)
  tokens <- tibble::as_tibble(data)
  if (!speaker %in% all.vars(formula)) {
    tokens <- tokens[setdiff(names(tokens), speaker)]
  }
  design <- stats::terms(formula, data = tokens)
  predictors <- unlist(lapply(attr(design, "term.labels"), \(term) all.vars(str2lang(term))))
  if (speaker %in% predictors) {
    cli::cli_abort("{.field {speaker}} cannot be a predictor: the forest has not seen the speakers it predicts.")
  }
  columns <- unique(c(speaker, all.vars(rlang::f_lhs(formula)), predictors))
  missing <- setdiff(columns, names(data))
  if (length(missing) > 0) {
    cli::cli_abort("{.arg data} has no column{?s} {.val {missing}}.")
  }
  gaps <- purrr::keep(columns, \(col) anyNA(data[[col]]))
  if (length(gaps) > 0) {
    cli::cli_abort("{.arg data} has missing values in {.field {gaps}}. Remove those rows first.")
  }
  observed <- c(rlang::eval_tidy(rlang::f_lhs(formula), tokens, rlang::f_env(formula)))
  if (is.character(observed) || is.factor(observed)) {
    observed <- factor(observed, ordered = FALSE)
  }
  tokens$.observed <- observed
  forest <- stats::reformulate(attr(design, "term.labels"), response = ".observed")
  talkers <- data[[speaker]]
  speakers <- dplyr::distinct(tibble::tibble(speaker = talkers, group = observed))
  stratify <- nrow(speakers) > 0 && is.factor(observed) && !anyDuplicated(speakers$speaker)
  if (!stratify) {
    speakers <- dplyr::distinct(speakers["speaker"])
  }
  smallest <- if (stratify) min(table(speakers$group)) else nrow(speakers)
  if (smallest < 2) {
    cli::cli_abort("{.arg data} must have at least two speakers{if (stratify) ' in every group' else ''}.")
  }
  if (is.factor(observed) && nlevels(observed) < 2) {
    cli::cli_abort("{.code {rlang::as_label(rlang::f_lhs(formula))}} has only one group, {.val {levels(observed)}}, so there is nothing to predict.")
  }
  if (!rlang::is_scalar_integerish(k, finite = TRUE) || k < 2 || k > smallest) {
    cli::cli_abort("{.arg k} must be between 2 and {smallest}, the number of speakers{if (stratify) ' in the smallest group' else ''}.")
  }
  with_seed(seed, {
    folds <- dplyr::mutate(
      speakers,
      fold = sample(rep(seq_len(k), length.out = dplyr::n())),
      .by = dplyr::any_of("group")
    )
    map_plain(seq_len(k), \(i) {
      held_out <- talkers %in% folds$speaker[folds$fold == i]
      m <- ranger::ranger(forest, data = tokens[!held_out, ], num.trees = num_trees, seed = i)
      tibble::tibble(
        speaker = talkers[held_out],
        fold = i,
        observed = observed[held_out],
        predicted = stats::predict(m, tokens[held_out, ])$predictions
      )
    }) |>
      purrr::list_rbind()
  })
}

#' A ggplot2 theme for papers
#'
#' A plain theme for figures in papers and theses: white background, light
#' grid without minor lines, bold left-aligned facet labels, a title that
#' starts at the left edge of the figure and the legend at the bottom.
#' Built in Advanced Statistics, session 12.
#' `ggplot2::theme_set(theme_paper())` makes it the default.
#'
#' @param base_size Base font size, in points.
#' @param base_family Base font family.
#'
#' @return A ggplot2 theme.
#' @export
#' @examples
#' library(ggplot2)
#' ggplot(mtcars, aes(x = factor(cyl), y = mpg)) +
#'   geom_boxplot() +
#'   labs(x = "Cylinders", y = "Miles per gallon") +
#'   theme_paper()
#'
#' @examplesIf rlang::is_installed("simling")
#' ggplot(simling::vowel_duration, aes(x = voicing, y = duration)) +
#'   geom_boxplot() +
#'   labs(x = "Following consonant", y = "Vowel duration (ms)") +
#'   theme_paper()
theme_paper <- function(base_size = 11, base_family = "") {
  if (!is.numeric(base_size) || length(base_size) != 1 || is.na(base_size) || base_size <= 0) {
    cli::cli_abort("{.arg base_size} must be a positive number of points.")
  }
  if (!rlang::is_string(base_family)) {
    cli::cli_abort("{.arg base_family} must be the name of one font family, such as {.val sans}.")
  }
  ggplot2::theme_minimal(base_size = base_size, base_family = base_family) +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major = ggplot2::element_line(colour = "grey90"),
      axis.title = ggplot2::element_text(colour = "grey30"),
      strip.text = ggplot2::element_text(face = "bold", hjust = 0),
      plot.title.position = "plot",
      legend.position = "bottom"
    )
}

lag_cor <- function(x, y) {
  ok <- !is.na(x) & !is.na(y)
  if (sum(ok) < 3 || !isTRUE(stats::sd(x[ok]) > 0) || !isTRUE(stats::sd(y[ok]) > 0)) {
    return(NA_real_)
  }
  stats::cor(x[ok], y[ok])
}

with_seed <- function(seed, code) {
  env <- globalenv()
  old <- if (exists(".Random.seed", envir = env, inherits = FALSE)) get(".Random.seed", envir = env) else NULL
  set.seed(seed)
  on.exit(if (is.null(old)) rm(".Random.seed", envir = env) else assign(".Random.seed", old, envir = env))
  code
}
