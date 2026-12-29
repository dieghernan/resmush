# Optimize online image files

Optimize and download one or more online image files with the
[reSmush.it API](https://resmush.it/api/). The API is free for personal
use and accepts files smaller than 5 MB.

## Usage

``` r
resmush_url(
  url,
  outfile = file.path(tempdir(), basename(url)),
  overwrite = FALSE,
  progress = TRUE,
  report = TRUE,
  qlty = 92,
  exif_preserve = FALSE
)
```

## Arguments

- url:

  A character vector of URLs pointing to hosted image files. The API can
  optimize PNG, JPEG, GIF, BMP and TIFF files.

- outfile:

  A character vector of paths where optimized files are stored. By
  default, files are created in
  [`base::tempdir()`](https://rdrr.io/r/base/tempfile.html) with the
  same [`base::basename()`](https://rdrr.io/r/base/basename.html) as
  each file in `url`. `outfile` must have the same length as `url`.

- overwrite:

  Logical. Should existing files in `outfile` be overwritten? If
  `FALSE`, the function tries a numeric suffix such as `example_01.png`.
  See Details for the limit.

- progress:

  Logical. Should a progress bar be displayed?

- report:

  Logical. Should a summary report be displayed in the console?

- qlty:

  An integer between `0` and `100` indicating the JPEG quality level. To
  preserve image detail, use values above `90`. This argument only
  affects JPEG files.

- exif_preserve:

  Logical. Should [EXIF](https://en.wikipedia.org/wiki/Exif) metadata be
  preserved? The default is `FALSE`, which removes it.

## Value

An invisibly returned [data
frame](https://rdrr.io/r/base/data.frame.html) with one row per result
and columns containing source and destination paths, formatted file
sizes, file sizes in bytes, compression ratios and status notes. Returns
[`NULL`](https://rdrr.io/r/base/NULL.html) if no result is available.
Successful API calls also write the optimized files to disk. If the
preliminary `HEAD` request for an optimized file returns an HTTP error,
the function reports the failure and omits that input from the result.
If `report = TRUE`, the function displays a summary in the console.

## Details

If `overwrite = FALSE` and an output path already exists, the function
tries suffixes from `_01` through `_200` before the file extension. If
all 200 paths exist, it reuses the `_200` path and may overwrite that
file.

## See also

The [reSmush.it API documentation](https://resmush.it/api/) describes
the external service.

Other image optimization functions:
[`resmush_dir()`](https://dieghernan.github.io/resmush/dev/reference/resmush_dir.md),
[`resmush_file()`](https://dieghernan.github.io/resmush/dev/reference/resmush_file.md)

## Examples

``` r

# \donttest{
# Define the base URL.
base_url <- "https://raw.githubusercontent.com/dieghernan/resmush/main/inst/"

png_url <- paste0(base_url, "/extimg/example.png")
resmush_url(png_url)
#> ══ resmush summary ═════════════════════════════════════════════════════════════
#> ℹ Results: 1 URL, 239.9 Kb total.
#> ✔ Optimized 1 URL: size is now 76.1 Kb (was 239.9 Kb). Saved 163.8 Kb (68.29%).
#> Saved result in directory /tmp/Rtmp41gShX.

# Optimize multiple URLs.
jpg_url <- paste0(base_url, "/extimg/example.jpg")

summary <- resmush_url(c(png_url, jpg_url))
#> 🕐  reSmushing | ■■■■■■■■■■■■■■■■□□□□□□□□□□□□□□□   50% [1ms] | ETA:  0s (1/2 UR…
#> 🕐  reSmushing | ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  100% [930ms] | ETA:  0s (2/2 …
#> 
#> ══ resmush summary ═════════════════════════════════════════════════════════════
#> ℹ Results: 2 URLs, 340.2 Kb total.
#> ✔ Optimized 2 URLs: size is now 159.1 Kb (was 340.2 Kb). Saved 181.2 Kb (53.24%).
#> Saved results in directory /tmp/Rtmp41gShX.

# Inspect the returned optimization summary.
summary
#>                                                                              src_img
#> 1 https://raw.githubusercontent.com/dieghernan/resmush/main/inst//extimg/example.png
#> 2 https://raw.githubusercontent.com/dieghernan/resmush/main/inst//extimg/example.jpg
#>                         dest_img src_size dest_size compress_ratio notes
#> 1 /tmp/Rtmp41gShX/example_01.png 239.9 Kb   75.9 Kb         68.34%    OK
#> 2    /tmp/Rtmp41gShX/example.jpg 100.4 Kb   83.2 Kb         17.15%    OK
#>   src_bytes dest_bytes
#> 1    245618      77752
#> 2    102796      85164

# Display the PNG output.
if (require("png", quietly = TRUE)) {
  my_png <- png::readPNG(summary$dest_img[1])
  grid::grid.raster(my_png)
}


# Adjust the JPEG quality level.
resmush_url(jpg_url)
#> ══ resmush summary ═════════════════════════════════════════════════════════════
#> ℹ Results: 1 URL, 100.4 Kb total.
#> ✔ Optimized 1 URL: size is now 83.2 Kb (was 100.4 Kb). Saved 17.2 Kb (17.15%).
#> Saved result in directory /tmp/Rtmp41gShX.
resmush_url(jpg_url, qlty = 10)
#> ══ resmush summary ═════════════════════════════════════════════════════════════
#> ℹ Results: 1 URL, 100.4 Kb total.
#> ✔ Optimized 1 URL: size is now 6.4 Kb (was 100.4 Kb). Saved 94 Kb (93.61%).
#> Saved result in directory /tmp/Rtmp41gShX.
# }
```
