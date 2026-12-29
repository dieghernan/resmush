#' Check whether an internet connection is available
#'
#' Checks whether an internet connection is available.
#'
#' @returns A [logical][base::logical] value.
#'
#' @noRd
resmush_is_online <- function() {
  httr2::is_online()
}

#' Perform an HTTP request
#'
#' Writes the response body to disk when a destination path is supplied.
#'
#' @param req An HTTP [request][httr2::request].
#' @param path A destination path or `NULL` to keep the body in memory.
#'
#' @returns An HTTP [response][httr2::response].
#'
#' @noRd
resmush_req_perform <- function(req, path = NULL) {
  httr2::req_perform(req, path = path)
}

#' Parse a JSON response body
#'
#' Decodes the API response with [httr2::resp_body_json()].
#'
#' @param resp An HTTP [response][httr2::response].
#'
#' @returns The \R object decoded from the JSON body.
#'
#' @noRd
resmush_resp_body_json <- function(resp) {
  httr2::resp_body_json(resp)
}

#' Check for an HTTP error
#'
#' Checks the response status with [httr2::resp_is_error()].
#'
#' @inheritParams resmush_resp_body_json
#'
#' @returns A [logical][base::logical] value indicating an HTTP error.
#'
#' @noRd
resmush_resp_is_error <- function(resp) {
  httr2::resp_is_error(resp)
}

#' Extract the HTTP status code
#'
#' Reads the numeric status code from an HTTP response.
#'
#' @inheritParams resmush_resp_body_json
#'
#' @returns An [integer][base::integer] status code.
#'
#' @noRd
resmush_resp_status <- function(resp) {
  httr2::resp_status(resp)
}

#' Describe the HTTP status code
#'
#' Looks up the status description for an HTTP response.
#'
#' @inheritParams resmush_resp_body_json
#'
#' @returns A [character][base::character] string describing the status.
#'
#' @noRd
resmush_resp_status_desc <- function(resp) {
  httr2::resp_status_desc(resp)
}

#' Format a byte count using automatically selected units
#'
#' Converts the byte count to an integer and formats it as an `object_size`.
#'
#' @param x A file size in bytes.
#'
#' @returns A formatted [character][base::character] string.
#'
#' @noRd
make_pretty_size <- function(x) {
  x <- as.integer(x)
  classob <- object.size(x)
  class(x) <- class(classob)
  pretty_size <- format(x, units = "auto")
  pretty_size
}

#' Initialize a one-row result table
#'
#' Stores the source path or URL in `src_img` and sets all other fields to `NA`.
#'
#' @param src Input image path or URL.
#'
#' @returns A [data frame][base::data.frame] with one row.
#'
#' @noRd
new_resmush_result <- function(src) {
  data.frame(
    src_img = src,
    dest_img = NA,
    src_size = NA,
    dest_size = NA,
    compress_ratio = NA,
    notes = NA,
    src_bytes = NA,
    dest_bytes = NA
  )
}

#' Format status notes
#'
#' Trims whitespace and adds a period to each nonempty note that does not
#' end in a period, question mark or exclamation point.
#'
#' @param x A character vector of status notes.
#'
#' @returns A [character][base::character] vector of formatted notes.
#'
#' @noRd
format_resmush_note <- function(x) {
  x <- trimws(x)
  needs_period <- !is.na(x) & nzchar(x) & !grepl("[.!?]$", x)
  x[needs_period] <- paste0(x[needs_period], ".")
  x
}

#' Format an API error note
#'
#' Combines the error code with a standard message for known errors or a
#' generic message for other errors.
#'
#' @param error The API error code.
#' @param error_long The error description returned by the API.
#'
#' @returns A [character][base::character] string containing the error note.
#'
#' @noRd
format_api_note <- function(error, error_long) {
  error_long <- trimws(error_long)

  note <- if (
    isTRUE(grepl("Unauthorized extension", error_long, ignore.case = TRUE))
  ) {
    paste0(
      "The file extension is not supported. Allowed extensions are JPG, PNG, ",
      "GIF, BMP and TIFF"
    )
  } else if (
    isTRUE(grepl("Cannot copy from remote url", error_long, ignore.case = TRUE))
  ) {
    "The API could not retrieve the remote URL"
  } else if (
    isTRUE(grepl(
      "Uploaded file must be below 5MB",
      error_long,
      ignore.case = TRUE
    ))
  ) {
    "The uploaded file must be smaller than 5 MB"
  } else {
    "The API returned an error"
  }

  format_resmush_note(paste0(error, ": ", note))
}

#' Add size and compression metadata to a result table
#'
#' Adds formatted file sizes, file sizes in bytes, the compression ratio and a
#' success note.
#'
#' @param res Result table created by `new_resmush_result()`.
#' @param src_size,dest_size Source and destination sizes in bytes.
#'
#' @returns The updated result [data frame][base::data.frame].
#'
#' @noRd
add_size_summary <- function(res, src_size, dest_size) {
  res$src_bytes <- src_size
  res$src_size <- make_pretty_size(src_size)
  res$dest_bytes <- dest_size
  res$dest_size <- make_pretty_size(dest_size)

  reduction_ratio <- 1 - dest_size / src_size
  res$compress_ratio <- sprintf("%0.2f%%", reduction_ratio * 100)
  res$notes <- "OK"

  res
}

#' Process inputs with optional progress reporting
#'
#' Calls `worker` with each input's index and combines the non-`NULL` results.
#'
#' @param inputs A character vector of image paths or URLs.
#' @param worker A function that takes an index and returns a data frame or
#'   `NULL`.
#' @param progress Logical. Should a progress bar be displayed?
#' @param progress_label A label displayed after the progress counter.
#'
#' @returns A [data frame][base::data.frame] or [`NULL`][base::NULL] if every
#'   worker result is `NULL`.
#'
#' @noRd
resmush_map <- function(inputs, worker, progress, progress_label) {
  if (progress) {
    opts <- options()
    on.exit(options(
      cli.progress_bar_style = opts$cli.progress_bar_style,
      cli.progress_show_after = opts$cli.progress_show_after,
      cli.spinner = opts$cli.spinner
    ))

    options(
      cli.progress_bar_style = "fillsquares",
      cli.progress_show_after = 0,
      cli.spinner = "clock"
    )

    cli::cli_progress_bar(
      format = paste0(
        "{cli::pb_spin} reSmushing | {cli::pb_bar} ",
        "{cli::pb_percent} [{cli::pb_elapsed}] | ETA: {cli::pb_eta} ",
        "({cli::pb_current}/{cli::pb_total} ",
        progress_label,
        ")"
      ),
      total = length(inputs),
      clear = FALSE
    )
  }

  res_df <- NULL

  for (i in seq_along(inputs)) {
    if (progress) {
      cli::cli_progress_update()
    }

    df <- worker(i)

    if (is.null(df)) {
      next
    }

    if (is.null(res_df)) {
      res_df <- df
    } else {
      res_df <- rbind(res_df, df)
    }
  }

  res_df
}

#' Download an optimized file returned by the API
#'
#' Checks the remote file with a `HEAD` request before downloading it.
#'
#' @param url An optimized image URL returned by the API.
#' @param outfile A destination path.
#' @param src The original source used in error messages.
#' @param source_type Either `"file"` or `"url"`.
#'
#' @returns An HTTP [response][httr2::response] object or [`NULL`][base::NULL]
#'   if the remote file is unavailable.
#'
#' @noRd
download_optimized_file <- function(url, outfile, src, source_type) {
  dwn_opt <- httr2::request(url)
  dwn_opt <- httr2::req_headers(
    dwn_opt,
    referer = "https://dieghernan.github.io/resmush/"
  )

  req_head <- httr2::req_method(dwn_opt, "HEAD")
  req_head <- httr2::req_error(req_head, is_error = function(x) {
    FALSE
  })
  resp_head <- resmush_req_perform(req_head)

  if (resmush_resp_is_error(resp_head)) {
    err_code <- resmush_resp_status(resp_head) # nolint
    err <- resmush_resp_status_desc(resp_head) # nolint

    if (source_type == "file") {
      cli::cli_alert_danger(paste0(
        "Cannot download the optimized image for {.path {src}}. HTTP status: ",
        "{.val {err_code}} ({.emph {err}})."
      ))
    } else {
      cli::cli_alert_danger(paste0(
        "Cannot download the optimized image for {.url {src}}. HTTP status: ",
        "{.val {err_code}} ({.emph {err}})."
      ))
    }

    return(NULL)
  }

  resmush_req_perform(dwn_opt, path = outfile)
}

#' Add a suffix before a file extension
#'
#' Inserts a suffix between the file stem and extension.
#'
#' @param x A character vector.
#' @param suffix A suffix to add.
#' @param overwrite Logical. Should the input paths be returned unchanged?
#'
#' @returns A [character][base::character] vector of file paths.
#'
#' @noRd
add_suffix <- function(x, suffix = "_resmush", overwrite = FALSE) {
  # Return unchanged paths when overwriting or no suffix is requested.
  if (any(is.null(suffix), is.na(suffix), !nzchar(suffix), overwrite)) {
    return(x)
  }

  # Append the suffix before file extensions.
  base_file <- tools::file_path_sans_ext(x)
  ext_file <- tools::file_ext(x)

  newname <- paste0(base_file, suffix, ".", ext_file)
  newname
}

#' Look for an unused output path
#'
#' If `overwrite = FALSE` and the path exists, tries suffixes from `_01` to
#' `_200`. Returns the last candidate even if all 200 paths exist.
#'
#' @param x A file path.
#' @param overwrite Logical. Should an existing file be overwritten?
#'
#' @returns A [character][base::character] string containing a file path.
#'
#' @noRd
make_unique_paths <- function(x, overwrite) {
  if (overwrite) {
    return(x)
  }

  init_name <- x

  if (file.exists(init_name)) {
    for (i in seq_len(200)) {
      new_name <- add_suffix(init_name, sprintf("_%002d", i))

      if (!file.exists(new_name)) break
    }
  } else {
    new_name <- init_name
  }

  new_name
}
