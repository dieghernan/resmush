#' Optimize online image files
#'
#' @description
#' Optimize and download one or more online image files with the
#' [reSmush.it API](https://resmush.it/api/). The API is free for personal use
#' and accepts files smaller than 5 MB.
#'
#' @details
#' If `overwrite = FALSE` and an output path already exists, the function
#' tries suffixes from `_01` through `_200` before the file extension. If
#' all 200 paths exist, it reuses the `_200` path and may overwrite that file.
#'
#' @param url A character vector of URLs pointing to hosted image files. The API
#'   can optimize PNG, JPEG, GIF, BMP and TIFF files.
#' @param outfile A character vector of paths where optimized files are stored.
#'   By default, files are created in [base::tempdir()] with the same
#'   [base::basename()] as each file in `url`. `outfile` must have the same
#'   length as `url`.
#' @param overwrite Logical. Should existing files in `outfile` be overwritten?
#'   If `FALSE`, the function tries a numeric suffix such as `example_01.png`.
#'   See Details for the limit.
#' @inheritParams resmush_file
#'
#' @inherit resmush_file return
#'
#' @seealso The [reSmush.it API documentation](https://resmush.it/api/)
#'   describes the external service.
#'
#' @family optimize
#' @encoding UTF-8
#' @export
#'
#' @examplesIf httr2::is_online()
#'
#' \donttest{
#' # Define the base URL.
#' base_url <- "https://raw.githubusercontent.com/dieghernan/resmush/main/inst/"
#'
#' png_url <- paste0(base_url, "/extimg/example.png")
#' resmush_url(png_url)
#'
#' # Optimize multiple URLs.
#' jpg_url <- paste0(base_url, "/extimg/example.jpg")
#'
#' summary <- resmush_url(c(png_url, jpg_url))
#'
#' # Inspect the returned optimization summary.
#' summary
#'
#' # Display the PNG output.
#' if (require("png", quietly = TRUE)) {
#'   my_png <- png::readPNG(summary$dest_img[1])
#'   grid::grid.raster(my_png)
#' }
#'
#' # Adjust the JPEG quality level.
#' resmush_url(jpg_url)
#' resmush_url(jpg_url, qlty = 10)
#' }
resmush_url <- function(
  url,
  outfile = file.path(tempdir(), basename(url)),
  overwrite = FALSE,
  progress = TRUE,
  report = TRUE,
  qlty = 92,
  exif_preserve = FALSE
) {
  # Ensure `url` and `outfile` have matching lengths.
  l1 <- length(url)
  l2 <- length(outfile)

  if (l1 != l2) {
    cli::cli_abort(paste0(
      "{.arg url} and {.arg outfile} must have the same length. ",
      "They have lengths {.val {l1}} and {.val {l2}}, respectively."
    ))
  }

  res_df <- resmush_map(
    inputs = url,
    progress = progress,
    progress_label = "URL{?s}",
    worker = function(i) {
      resmush_url_single(
        url = url[i],
        outfile = outfile[i],
        overwrite = overwrite,
        qlty = qlty,
        exif_preserve = exif_preserve
      )
    }
  )

  # Display the optional optimization report.
  if (report) {
    show_report(res_df = res_df, summary_type = "url")
  }

  invisible(res_df)
}

#' Optimize one online image
#'
#' Creates the output directory if needed and downloads the optimized image.
#'
#' @param url An image URL.
#' @param outfile A destination path.
#' @inheritParams resmush_url
#'
#' @returns A one-row [data frame][base::data.frame] returned invisibly, or
#'   [`NULL`][base::NULL] if the preliminary download check fails.
#'
#' @noRd
resmush_url_single <- function(
  url,
  outfile = file.path(tempdir(), basename(url)),
  overwrite = FALSE,
  qlty = 92,
  exif_preserve = FALSE
) {
  # Avoid overwriting existing output paths unless requested.
  outfile <- make_unique_paths(outfile, overwrite)

  # Create the output directory if it does not exist.
  the_dir <- dirname(outfile)
  if (!dir.exists(the_dir)) {
    dir.create(the_dir, recursive = TRUE)
  }

  res <- new_resmush_result(url)

  if (isFALSE(resmush_is_online())) {
    res$notes <- format_resmush_note("Offline")
    return(invisible(res))
  }

  res_get <- smush_from_url(url, qlty, exif_preserve, n_rep = 3)

  if ("error" %in% names(res_get)) {
    res$notes <- format_api_note(res_get$error, res_get$error_long)
    return(invisible(res))
  }

  if (!"dest" %in% names(res_get)) {
    res$notes <- format_resmush_note(
      "The API is not responding. Check https://resmush.it/status"
    )
    return(invisible(res))
  }

  dwn_opt <- download_optimized_file(
    url = res_get$dest,
    outfile = outfile,
    src = url,
    source_type = "url"
  )
  if (is.null(dwn_opt)) {
    return(NULL)
  }

  if (resmush_resp_status(dwn_opt) != 200) {
    res$notes <- format_resmush_note(
      "The API is not responding. Check https://resmush.it/status"
    )
    return(invisible(res))
  }

  res$dest_img <- outfile

  res <- add_size_summary(
    res,
    src_size = res_get$src_size,
    dest_size = file.size(outfile)
  )

  invisible(res)
}

#' Submit an image URL to the reSmush.it API
#'
#' Retries the request when the parsed response contains an `error` field.
#'
#' @param url An image URL.
#' @param qlty The JPEG quality level.
#' @param exif_preserve Logical. Should the API preserve EXIF metadata?
#' @param n_rep The maximum number of attempts, including the first request.
#'
#' @returns A [list][base::list] containing the last parsed API response.
#'
#' @noRd
smush_from_url <- function(url, qlty, exif_preserve = TRUE, n_rep = 3) {
  # Normalize `exif_preserve` to a scalar logical.
  exif_preserve <- isTRUE(exif_preserve)

  api_url <- httr2::url_parse("http://api.resmush.it/ws.php")
  api_url$query <- list(qlty = qlty, exif = exif_preserve, img = url)
  api_url <- httr2::url_build(api_url)
  the_req <- httr2::request(api_url)
  the_req <- httr2::req_headers(
    the_req,
    referer = "https://dieghernan.github.io/resmush/"
  )

  for (i in seq_len(n_rep)) {
    api_get <- resmush_req_perform(the_req)
    res_get <- resmush_resp_body_json(api_get)
    if (!"error" %in% names(res_get)) {
      break
    }
    Sys.sleep(0.5)
  }
  res_get
}
