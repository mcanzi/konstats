# Copy exercise sheets into your project

Copies the exercise sheet of a tutorial into a folder, where you can
open it and write your answers in the empty chunks.

## Usage

``` r
get_tutorial(
  number,
  dir,
  course = "statistics",
  overwrite = FALSE,
  open = interactive()
)
```

## Arguments

- number:

  Number of the tutorial, the same as its lecture, such as `4`. Several
  numbers, such as `2:4`, or `"all"` copy several sheets at once. See
  [`tutorials()`](https://mcanzi.de/konstats/reference/tutorials.md) for
  the sheets available.

- dir:

  Folder to copy the sheets into, such as `"."` for the current folder
  of your R project.

- course:

  Which course: `"statistics"` or `"advanced"`.

- overwrite:

  If `TRUE`, replace sheets of the same name that are already in `dir`,
  answers and all. By default a sheet that is already there is kept:
  with one number the copy stops with an error, with several numbers or
  `"all"` that sheet is skipped and the others are copied.

- open:

  If `TRUE`, the default in an interactive session, open the sheet after
  copying it. Only used when you copy one sheet.

## Value

The paths of the sheets in `dir`, invisibly.

## Examples

``` r
dir <- tempfile()
dir.create(dir)
get_tutorial(4, dir, open = FALSE)
#> ✔ Copied tutorial 4 to /tmp/RtmpH2D5Gu/file1cc76deb3687/04_linear_models.qmd.
get_tutorial("all", dir)
#> ℹ Kept /tmp/RtmpH2D5Gu/file1cc76deb3687/04_linear_models.qmd, which is already there.
#> ✔ Copied tutorial 1 to /tmp/RtmpH2D5Gu/file1cc76deb3687/01_getting_started.qmd.
#> ✔ Copied tutorial 2 to /tmp/RtmpH2D5Gu/file1cc76deb3687/02_data_wrangling.qmd.
#> ✔ Copied tutorial 3 to /tmp/RtmpH2D5Gu/file1cc76deb3687/03_descriptive_statistics.qmd.
#> ✔ Copied tutorial 5 to /tmp/RtmpH2D5Gu/file1cc76deb3687/05_transformations.qmd.
#> ✔ Copied tutorial 6 to /tmp/RtmpH2D5Gu/file1cc76deb3687/06_multiple_regression.qmd.
#> ✔ Copied tutorial 7 to /tmp/RtmpH2D5Gu/file1cc76deb3687/07_categorical_predictors.qmd.
#> ✔ Copied tutorial 8 to /tmp/RtmpH2D5Gu/file1cc76deb3687/08_interactions.qmd.
#> ✔ Copied tutorial 9 to /tmp/RtmpH2D5Gu/file1cc76deb3687/09_significance_testing.qmd.
#> ✔ Copied tutorial 10 to /tmp/RtmpH2D5Gu/file1cc76deb3687/10_mixed_models.qmd.
list.files(dir)
#>  [1] "01_getting_started.qmd"        "02_data_wrangling.qmd"        
#>  [3] "03_descriptive_statistics.qmd" "04_linear_models.qmd"         
#>  [5] "05_transformations.qmd"        "06_multiple_regression.qmd"   
#>  [7] "07_categorical_predictors.qmd" "08_interactions.qmd"          
#>  [9] "09_significance_testing.qmd"   "10_mixed_models.qmd"          
unlink(dir, recursive = TRUE)
```
