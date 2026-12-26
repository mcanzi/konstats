test_that("tutorials() lists the sheets with their lecture and topic", {
  sheets <- tutorials()
  expect_s3_class(sheets, "tbl_df")
  expect_identical(tutorials("statistics")$number, 1:10)
  lecs <- lectures()
  guided <- vapply(konstats:::tutorial_files("statistics"), \(f) any(readLines(f, n = 10) == "guided: true"), logical(1))
  guided <- sheets$course == "statistics" & sheets$file %in% basename(names(guided)[guided])
  for (i in which(!guided)) {
    lec <- lecs[lecs$course == sheets$course[i] & lecs$number == sheets$number[i], ]
    expect_identical(sheets$topic[i], lec$topic, label = sheets$file[i])
  }
  expect_identical(sort(lecs$number[lecs$tutorial & lecs$course == "statistics"]), sort(tutorials("statistics")$number))
  expect_identical(lecs$number[lecs$tutorial & lecs$course == "advanced"], c(4L, 6L, 9L, 11L))
})

test_that("no Statistics sheet has a weekly assignment", {
  for (file in konstats:::tutorial_files("statistics")) {
    expect_false(any(grepl("assignment", readLines(file, warn = FALSE), ignore.case = TRUE)), label = basename(file))
  }
})

test_that("get_tutorial() copies a sheet and does not overwrite it", {
  dir <- withr::local_tempdir()
  path <- suppressMessages(get_tutorial(4, dir, open = FALSE))
  expect_true(file.exists(path))
  expect_identical(basename(path), "04_linear_models.qmd")
  writeLines("my answers", path)
  expect_error(get_tutorial(4, dir, open = FALSE), "already exists")
  expect_identical(readLines(path), "my answers")
  suppressMessages(get_tutorial(4, dir, overwrite = TRUE, open = FALSE))
  expect_false(identical(readLines(path), "my answers"))
})

test_that("every sheet is a Quarto document without solutions", {
  for (course in c("statistics", "advanced")) {
    expect_match(tutorials(course)$file, "[.]qmd$")
    for (file in konstats:::tutorial_files(course)) {
      lines <- readLines(file, warn = FALSE)
      header <- lines[seq_len(which(lines == "---")[2])]
      expect_true("format:" %in% header, label = basename(file))
      expect_false(any(grepl("^```\\{r.*=", lines)), label = basename(file))
      expect_false(any(grepl(":::.*solution", lines)), label = basename(file))
    }
  }
})

test_that("get_tutorial() copies the sheets of Advanced Statistics", {
  expect_identical(tutorials("advanced")$number, c(4L, 6L, 9L, 11L))
  path <- suppressMessages(get_tutorial(4, withr::local_tempdir(), course = "advanced", open = FALSE))
  expect_identical(basename(path), "04_gamm_practical.qmd")
})

test_that("get_tutorial() explains what is missing", {
  dir <- withr::local_tempdir()
  expect_error(get_tutorial(99, dir, open = FALSE), "no exercise sheet for tutorial 99")
  expect_error(get_tutorial(4, file.path(dir, "nope"), open = FALSE), "does not exist")
  expect_error(get_tutorial(c(2, 99, 98), dir, open = FALSE), "tutorials 99 and 98")
  expect_error(get_tutorial("4", dir, open = FALSE), "number of a tutorial")
  expect_error(get_tutorial(NA_real_, dir, open = FALSE), "number of a tutorial")
  expect_error(get_tutorial(numeric(), dir, open = FALSE), "number of a tutorial")
})

test_that("get_tutorial() copies several sheets or all of them, keeping answers", {
  dir <- withr::local_tempdir()
  paths <- suppressMessages(get_tutorial(c(2, 4, 4), dir, open = FALSE))
  expect_identical(basename(paths), c("02_data_wrangling.qmd", "04_linear_models.qmd"))
  writeLines("my answers", paths[2])
  messages <- capture_messages(paths <- get_tutorial("all", dir, open = FALSE))
  expect_match(messages, "Kept", all = FALSE)
  expect_setequal(basename(paths), tutorials("statistics")$file)
  expect_setequal(list.files(dir), tutorials("statistics")$file)
  expect_identical(readLines(file.path(dir, "04_linear_models.qmd")), "my answers")
  suppressMessages(get_tutorial("all", dir, overwrite = TRUE, open = FALSE))
  expect_false(identical(readLines(file.path(dir, "04_linear_models.qmd")), "my answers"))
})

test_that("get_tutorial() checks dir, overwrite and open", {
  dir <- withr::local_tempdir()
  expect_error(get_tutorial(4, c(dir, dir), open = FALSE), "one folder")
  expect_error(get_tutorial(4, NA, open = FALSE), "one folder")
  expect_error(get_tutorial(4, dir, overwrite = NA, open = FALSE), "overwrite")
  expect_error(get_tutorial(4, dir, open = NA), "open")
})

test_that("get_tutorial() copies into a folder with spaces in its name", {
  dir <- file.path(withr::local_tempdir(), "my course folder")
  dir.create(dir)
  path <- suppressMessages(get_tutorial(4, dir, open = FALSE))
  expect_true(file.exists(path))
})

test_that("get_tutorial() says when dir is a file", {
  dir <- withr::local_tempdir()
  file <- file.path(dir, "notes.txt")
  writeLines("x", file)
  expect_error(get_tutorial(4, file, open = FALSE), "is a file, not a folder")
})

test_that("get_tutorial() reports a cut-off copy and keeps the answers", {
  dir <- withr::local_tempdir()
  path <- suppressMessages(get_tutorial(4, dir, open = FALSE))
  writeLines("my answers", path)
  local_mocked_bindings(
    file.copy = \(from, to, ...) {
      writeBin(readBin(from, "raw", 100), to)
      TRUE
    },
    .package = "base"
  )
  expect_error(get_tutorial(2, dir, open = FALSE), "Could not write")
  expect_error(get_tutorial(4, dir, overwrite = TRUE, open = FALSE), "Could not write")
  expect_identical(readLines(path), "my answers")
  expect_identical(list.files(dir), "04_linear_models.qmd")
})

test_that("get_tutorial() stops when a sheet cannot be written", {
  dir <- withr::local_tempdir()
  dir.create(file.path(dir, "04_linear_models.qmd"))
  expect_error(suppressWarnings(get_tutorial(4, dir, overwrite = TRUE, open = FALSE)), "Could not write")
  expect_length(list.files(dir, recursive = TRUE), 0)
})

test_that("get_tutorial() makes a copy the student can write to", {
  library <- withr::local_tempdir()
  sheet <- file.path(library, "sheet.qmd")
  writeLines("text", sheet)
  Sys.chmod(sheet, "444")
  copy <- file.path(library, "copy.qmd")
  expect_true(copy_sheet(sheet, copy))
  expect_identical(unname(file.access(copy, 2)), 0L)
})

test_that("get_tutorial() opens one sheet when asked to", {
  dir <- withr::local_tempdir()
  opened <- NULL
  local_mocked_bindings(file.edit = \(...) opened <<- c(...), .package = "utils")
  path <- suppressMessages(get_tutorial(4, dir, open = TRUE))
  expect_identical(opened, path)
  suppressMessages(get_tutorial(2:3, dir, open = TRUE))
  expect_identical(opened, path)
})
