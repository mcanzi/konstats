# konstats

konstats has the materials of two open courses in statistics for
linguists, Statistics and Advanced Statistics, which I also teach at the
Department of Linguistics, University of Konstanz. Statistics follows
Winter (2019), *Statistics for Linguists: An Introduction Using R*, from
data wrangling to mixed models. Its examples and data sets are new, and
the course is not endorsed by Winter or Routledge. Advanced Statistics
covers generalised additive mixed models, random forests, power
analysis, factor analysis and cluster analysis. The slides are online,
the exercise sheets are in the package, and the data sets are in
[simling](https://mcanzi.de/simling/).

## Installation

Install konstats from CRAN:

``` r

install.packages("konstats")
```

Then install the packages of the course you take, once:

``` r

konstats::install_course("statistics")
konstats::install_course("advanced")
```

To install konstats and the packages of both courses at once, add
`dependencies = TRUE` to
[`install.packages()`](https://rdrr.io/r/utils/install.packages.html).

Before the first session, check that your computer is ready:

``` r

library(konstats)
check_setup("statistics")
check_setup("advanced")
```

## Usage

### Lectures and slides

[`lectures()`](https://mcanzi.de/konstats/reference/lectures.md) lists
the lectures of both courses, with their textbook chapters and data
sets. [`slides()`](https://mcanzi.de/konstats/reference/slides.md) opens
the slides of one, by number or by part of its topic:

``` r

lectures("statistics")
slides(4)
slides("random forests", course = "advanced")
```

### Exercise sheets

Statistics has twelve lectures. The first ten each have an exercise
sheet. The first sheet gives the code for every step. The others leave
an empty code chunk for each answer. In Advanced Statistics, the
practical lectures 4, 6, 9 and 11 have a sheet each. The sheets are
Quarto documents (`.qmd`), which RStudio opens and renders.
[`get_tutorial()`](https://mcanzi.de/konstats/reference/get_tutorial.md)
copies a sheet into your project folder, or all of them at once:

``` r

tutorials()
get_tutorial(4, ".")
get_tutorial("all", ".")
get_tutorial(4, ".", course = "advanced")
```

You write your answers in the copy, and a sheet that is already in the
folder is never overwritten unless you ask.

### Helpers from the slides

The functions written in the Advanced Statistics slides are in the
package too:

| Function | What it does | Session |
|----|----|----|
| [`resid_acf()`](https://mcanzi.de/konstats/reference/resid_acf.md) | Autocorrelation of model residuals within trajectories | 3, 4 |
| [`partial_dependence()`](https://mcanzi.de/konstats/reference/partial_dependence.md) | Mean prediction of a model as one predictor changes (`partial()` in the slides) | 5, 6 |
| [`cv_speakers()`](https://mcanzi.de/konstats/reference/cv_speakers.md) | Accuracy of a random forest on speakers it has not seen | 6 |
| [`theme_paper()`](https://mcanzi.de/konstats/reference/theme_paper.md) | A plain ggplot2 theme for papers and theses | 12 |

``` r

library(simling)
m <- lm(f2 ~ time, data = price_f2)
resid_acf(residuals(m), price_f2$traj)
```

## Course packages

[`course_packages()`](https://mcanzi.de/konstats/reference/course_packages.md)
lists the packages of a course, with what each is used for:

``` r

course_packages("advanced")
```

## Licence

Code: MIT © Massimiliano Canzi. The exercise sheets in `inst/sheets` are
course materials, © Massimiliano Canzi, licensed under [CC BY
4.0](https://creativecommons.org/licenses/by/4.0/).

## AI usage disclosure

Generative AI was used in the development of this repository.

### Model and tool

Claude Opus 5.5 (Anthropic), in Claude Code 2.1

### Scope

The model was used to write tests and to draft and edit the
documentation. Some of this work was carried out in agentic mode: the
model edited files and ran code under the author’s direction.

### Human oversight

The author made all primary architectural and design decisions, reviewed
and validated all AI-generated content before including it, and modified
it where necessary. The author takes full responsibility for the
accuracy, licensing and compliance of all content in this repository.
