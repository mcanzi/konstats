# Changelog

## konstats 0.3.1

- First release on CRAN.
- Statistics has twelve lectures and ten exercise sheets. Lecture 10 and
  tutorial 10 combine the two parts on linear mixed models. Lecture 11
  includes the logistic regression exercises.
- Function names in the headings of the exercise sheets are readable
  when a sheet is rendered. They used to be white on white.
- [`cv_speakers()`](https://mcanzi.de/konstats/reference/cv_speakers.md)
  no longer uses the speakers as a predictor when the formula is
  `l1 ~ .`, which gave an accuracy of 1 for
  [`simling::accent`](https://rdrr.io/pkg/simling/man/accent.html), and
  stops when the formula names them. It computes the response once, for
  all speakers, so `observed` and `predicted` are on the same scale for
  responses such as `log(rate)` and `cut(rate, 3)`. It stops for a
  formula without a response, and ignores missing values in columns that
  the formula leaves out.
- [`cv_speakers()`](https://mcanzi.de/konstats/reference/cv_speakers.md)
  works with responses that are character vectors, ordered factors or
  factors with unused levels, with grouped data frames, and with any
  name for the column of speakers. A column called `k` used to give
  wrong folds.
- [`partial_dependence()`](https://mcanzi.de/konstats/reference/partial_dependence.md)
  takes `class` only as a string: a factor used to select the wrong
  class. It stops when `class` is set for a model without classes, where
  it was ignored, when the predictions are not numbers, and for values
  that a character column does not have. Ordered factors stay ordered,
  so models from rpart and randomForest can use them.
- [`?resid_acf`](https://mcanzi.de/konstats/reference/resid_acf.md) says
  how the function differs from
  [`itsadug::acf_resid()`](https://rdrr.io/pkg/itsadug/man/acf_resid.html).
- [`get_tutorial()`](https://mcanzi.de/konstats/reference/get_tutorial.md)
  reports a copy that was cut off, such as on a full disk, and then
  leaves a sheet with answers as it was. The copies can be edited when
  the installed sheets are read-only.
- [`install_course()`](https://mcanzi.de/konstats/reference/install_course.md)
  names the packages that could not be installed and leaves them out of
  its result. It uses CRAN too if it is not among the repositories set
  in `getOption("repos")`.
- [`check_setup()`](https://mcanzi.de/konstats/reference/check_setup.md)
  says when R is older than 4.2, which the code in the slides of
  Statistics needs.

## konstats 0.3.0

- konstats needs simling 0.2.0 or later, which is on CRAN, so
  [`install_course()`](https://mcanzi.de/konstats/reference/install_course.md)
  installs every package of a course from the repositories set in
  `getOption("repos")`, or from CRAN if none is set.
- New hex logo: a photo of a gable covered in red autumn leaves, with a
  rooster weathervane.
- The Statistics exercise sheets are Quarto documents (`.qmd`), like
  those of Advanced Statistics.
- The Statistics exercise sheets no longer have weekly assignments, and
  the R Markdown template for them is removed.
- Each Statistics exercise sheet names the chapters of Winter (2019) it
  goes with and ends with the full reference. The README and the package
  help say that the examples and data sets of the course are new and
  that the course is not endorsed by Winter or Routledge.
- Statistics tutorial 12 cites Lisker and Abramson (1970) and Abramson
  and Lisker (1973) for the boundaries between categories.
- Statistics tutorial 6 uses `speech_to_song`: two tests of musical
  aptitude that correlate and go with different parts of the
  speech-to-song illusion. Tutorial 9 asks which conclusions need a
  control group.
- [`partial_dependence()`](https://mcanzi.de/konstats/reference/partial_dependence.md)
  and
  [`cv_speakers()`](https://mcanzi.de/konstats/reference/cv_speakers.md)
  stop with a plain error when a prediction or a forest fails, without
  the purrr context around it.
  [`partial_dependence()`](https://mcanzi.de/konstats/reference/partial_dependence.md)
  checks that `values` has no missing values and that a numeric
  predictor gets numbers.
  [`cv_speakers()`](https://mcanzi.de/konstats/reference/cv_speakers.md)
  checks `speaker`, `seed` and `num_trees`, and stops when the columns
  of the formula have missing values.
- [`resid_acf()`](https://mcanzi.de/konstats/reference/resid_acf.md)
  gives `NA` without a warning at lags where the residuals do not vary.
- [`slides()`](https://mcanzi.de/konstats/reference/slides.md) checks
  `open`,
  [`theme_paper()`](https://mcanzi.de/konstats/reference/theme_paper.md)
  checks `base_family`, and
  [`get_tutorial()`](https://mcanzi.de/konstats/reference/get_tutorial.md)
  says when `dir` is a file instead of a folder.
- The pkgdown site takes its theme from the stylesheet of mcanzi.de,
  `https://mcanzi.de/css/pkgdown.css`, instead of keeping its own.

## konstats 0.2.0

- konstats is an open course in statistics for linguists, which is also
  taught at the University of Konstanz.
- The packages of both courses are in Suggests, so installing konstats
  no longer installs them.
  [`install_course()`](https://mcanzi.de/konstats/reference/install_course.md)
  installs the packages of a course and now defaults to `"statistics"`;
  `install.packages("konstats", dependencies = TRUE)` installs the
  packages of both courses.
- [`check_setup()`](https://mcanzi.de/konstats/reference/check_setup.md)
  suggests `install.packages("simling")` when simling is too old for a
  course.
- [`cv_speakers()`](https://mcanzi.de/konstats/reference/cv_speakers.md)
  uses
  [`rlang::check_installed()`](https://rlang.r-lib.org/reference/is_installed.html),
  which offers to install ranger when it is missing.
- Examples and tests run without the suggested packages.
- [`partial_dependence()`](https://mcanzi.de/konstats/reference/partial_dependence.md)
  stops with an error for values that are not levels of a factor, for
  data without rows and for empty `values`. It used to return wrong or
  `NaN` predictions.
- [`resid_acf()`](https://mcanzi.de/konstats/reference/resid_acf.md)
  stops with an error for residuals that are not numeric and for groups
  with missing values.
- [`cv_speakers()`](https://mcanzi.de/konstats/reference/cv_speakers.md),
  [`theme_paper()`](https://mcanzi.de/konstats/reference/theme_paper.md),
  [`get_tutorial()`](https://mcanzi.de/konstats/reference/get_tutorial.md)
  and
  [`install_course()`](https://mcanzi.de/konstats/reference/install_course.md)
  check their arguments and say plainly what is wrong.
- [`check_setup()`](https://mcanzi.de/konstats/reference/check_setup.md)
  returns a tibble without names on its columns.
- The exercise sheets are licensed under CC BY 4.0, as stated in
  `inst/COPYRIGHTS`.
- The help pages cite Winter (2019) and Friedman (2001) with their DOIs.
- The Advanced Statistics exercise sheets are Quarto documents (`.qmd`),
  like the slides of the course.
  [`tutorials()`](https://mcanzi.de/konstats/reference/tutorials.md) and
  [`get_tutorial()`](https://mcanzi.de/konstats/reference/get_tutorial.md)
  handle both `.qmd` and `.Rmd` sheets; the Statistics sheets are still
  R Markdown.

## konstats 0.1.0

- konstats can be installed from R-universe
  (<https://mcanzi.r-universe.dev>).
- First version.
- Installing konstats installs the packages of the Statistics course;
  `install_course("advanced")` installs the extra packages of Advanced
  Statistics, and
  [`course_packages()`](https://mcanzi.de/konstats/reference/course_packages.md)
  lists them all.
- [`check_setup()`](https://mcanzi.de/konstats/reference/check_setup.md)
  checks the version of R, the packages of a course and that simling has
  the data sets its slides use.
- [`lectures()`](https://mcanzi.de/konstats/reference/lectures.md) lists
  the lectures of both courses with the chapters of Winter
  2019. they follow, the data sets they use and their slides;
        [`slides()`](https://mcanzi.de/konstats/reference/slides.md)
        opens the slides of a lecture.
- [`tutorials()`](https://mcanzi.de/konstats/reference/tutorials.md)
  lists the exercise sheets and
  [`get_tutorial()`](https://mcanzi.de/konstats/reference/get_tutorial.md)
  copies them into a project folder, one at a time or all at once with
  `get_tutorial("all", dir)`. Sheets for Statistics tutorials 1 to 12
  (tutorial 1 is guided, with all the code), and for the tutorials of
  the practical lectures of Advanced Statistics (4, 6, 9 and 11).
- An R Markdown template for the weekly assignments.
- The helpers of the Advanced Statistics slides:
  [`resid_acf()`](https://mcanzi.de/konstats/reference/resid_acf.md)
  (residual autocorrelation within trajectories),
  [`partial_dependence()`](https://mcanzi.de/konstats/reference/partial_dependence.md)
  (called `partial()` in the slides),
  [`cv_speakers()`](https://mcanzi.de/konstats/reference/cv_speakers.md)
  (cross-validation of a random forest by speaker, with the folds of the
  slides) and
  [`theme_paper()`](https://mcanzi.de/konstats/reference/theme_paper.md).
- Hex logo: a Bodensee forget-me-not, in the blue of the University of
  Konstanz and the forest colours of mcanzi.de.
