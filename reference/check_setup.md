# Check that your computer is ready for a course

Checks that your version of R can run the code of the course (Statistics
needs R 4.2 or later) and that every package the course uses is
installed. It also checks that your version of simling has every data
set the slides of the course use. It installs nothing. Run it before the
first session, and again whenever course code fails on your computer.

## Usage

``` r
check_setup(course = "statistics")
```

## Arguments

- course:

  Which course: `"statistics"` or `"advanced"`.

## Value

A tibble with one row per package and the columns `package`, `installed`
(`TRUE` or `FALSE`) and `version`, invisibly. The function is called for
the report it prints.

## Examples

``` r
check_setup("statistics")
#> 
#> ── Setup for Statistics ──
#> 
#> ✔ R 4.6.2
#> ✔ All 10 packages are installed.
```
