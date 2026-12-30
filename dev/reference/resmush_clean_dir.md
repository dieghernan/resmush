# Remove output files from directories

**Use with caution.** This function removes files whose names match
`suffix` followed by a period anywhere in the name, even if
[resmush](https://CRAN.R-project.org/package=resmush) did not create
them. For example, the default pattern matches both
`example_resmush.png` and `notes_resmush.txt.bak`.

## Usage

``` r
resmush_clean_dir(dir, suffix = "_resmush", recursive = FALSE)
```

## Arguments

- dir:

  A character vector of directory paths. See the `path` argument of
  [`base::list.files()`](https://rdrr.io/r/base/list.files.html).

- suffix:

  A character string containing the suffix pattern used to identify
  files. The value is interpreted as a regular expression. The default
  is `"_resmush"`, which is also used by
  [`resmush_file()`](https://dieghernan.github.io/resmush/dev/reference/resmush_file.md).

- recursive:

  Logical. Should the file search recurse into directories?

## Value

An invisibly returned [`NULL`](https://rdrr.io/r/base/NULL.html).
Messages list the files selected for removal.

## See also

[`resmush_file()`](https://dieghernan.github.io/resmush/dev/reference/resmush_file.md)
and
[`resmush_dir()`](https://dieghernan.github.io/resmush/dev/reference/resmush_dir.md)
create the suffixed output files that this function removes.

## Examples

``` r
# \donttest{
# Create a temporary file with a suffix to remove.
png_file <- system.file("extimg/example.png", package = "resmush")
suffix <- "_would_be_removed"
tmp_png <- file.path(
  tempdir(),
  paste0("example", suffix, ".png")
)

file.exists(tmp_png)
#> [1] FALSE
file.copy(png_file, tmp_png, overwrite = TRUE)
#> [1] TRUE

file.exists(tmp_png)
#> [1] TRUE

# Run with the default suffix. This should not remove the file.
resmush_clean_dir(tempdir())
#> ℹ No files with suffix "_resmush" were found in /tmp/Rtmp68NWWI.

file.exists(tmp_png)
#> [1] TRUE

# Use the matching suffix to remove the file.
resmush_clean_dir(tempdir(), suffix = suffix)
#> ℹ Removing 1 file:
#> → /tmp/Rtmp68NWWI/example_would_be_removed.png

file.exists(tmp_png)
#> [1] FALSE
# }
```
