#' Display an optimization summary
#'
#' Reports size savings and failed optimizations in the console. Skips the
#' report when no results are available.
#'
#' @param res_df A result data frame or `NULL`.
#' @param summary_type Either `"file"` for local paths or `"url"` for URLs.
#'
#' @returns [`NULL`][base::NULL] invisibly.
#'
#' @noRd
show_report <- function(res_df, summary_type = "file") {
  if (is.null(res_df)) {
    return(invisible(NULL))
  }

  # Print the optimization report heading.
  name_cli <- switch(summary_type,
    "file" = "file{?s}",
    "url" = "URL{?s}"
  )

  # nolint start
  if (anyNA(res_df$src_bytes)) {
    total_size <- "total size unknown"
  } else {
    totinit <- sum(res_df$src_bytes)
    total_size <- paste(make_pretty_size(totinit), "total")
  }

  # nolint end

  heading <- cli::cli_div(theme = list(rule = list("line-type" = "double")))
  cli::cli_rule(left = "{.pkg resmush} summary")
  cli::cli_end(heading)
  cli::cli_alert_info(paste0(
    "Results: {.val {nrow(res_df)}} ",
    name_cli,
    ", {total_size}."
  ))

  nok <- res_df[res_df$notes != "OK", ]
  ok <- res_df[res_df$notes == "OK", ]

  # jarl-ignore-start unused_object: Used in cli messages
  nok_notes <- format_resmush_note(nok$notes) # nolint
  # jarl-ignore-end unused_object

  # Report successful optimizations.
  if (nrow(ok) > 0) {
    # nolint start
    okinit <- sum(ok$src_bytes, na.rm = TRUE)
    okend <- sum(ok$dest_bytes, na.rm = TRUE)
    okinit_pretty <- make_pretty_size(okinit)
    okend_pretty <- make_pretty_size(okend)
    okdif <- make_pretty_size(okinit - okend)
    okperc <- 1 - okend / okinit
    okperc_pretty <- sprintf("%0.2f%%", okperc * 100)
    okdirs <- unique(dirname(ok$dest_img))
    # nolint end

    cli::cli_alert_success(paste0(
      "Optimized {.val {nrow(ok)}} ",
      name_cli,
      ": size is now {okend_pretty} (was {okinit_pretty}). ",
      "Saved {okdif} ({okperc_pretty})."
    ))
    cli::cli_bullets(paste0(
      "Saved {cli::qty(nrow(ok))} result{?s} in ",
      "{cli::qty(okdirs)}director{?y/ies} ",
      "{.path {okdirs}}."
    ))
  }

  # Report failed optimizations.
  if (nrow(nok) > 0) {
    # nolint start
    nokdirs <- unique(dirname(nok$src_img))
    noks <- seq_len(nrow(nok))
    # nolint end

    if (summary_type == "file") {
      # Prepare failed-file bullets.
      size_cli <- ifelse(
        is.na(nok$src_size),
        "",
        sprintf(" ({.val {nok$src_size[%s]}})", noks)
      )
      makebull <- sprintf(
        "{.path {nok$src_img[%s]}}%s: {.emph {nok_notes[%s]}}",
        noks,
        size_cli,
        noks
      )

      names(makebull) <- rep("!", nrow(nok))
      makebull <- c(
        "i" = "File{cli::qty(nrow(nok))}{?s} not optimized:",
        makebull
      )

      cli::cli_alert_danger(paste0(
        "Failed to optimize {.val {nrow(nok)}} file{?s} in ",
        "{cli::qty(nokdirs)}director{?y/ies} {.path {nokdirs}}."
      ))
    } else {
      # Prepare failed-URL bullets.
      makebull <- sprintf(
        "{.url {nok$src_img[%s]}}: {.emph {nok_notes[%s]}}",
        noks,
        noks
      )

      names(makebull) <- rep("!", nrow(nok))
      cli::cli_alert_danger("Failed to optimize {.val {nrow(nok)}} URL{?s}:")
    }

    cli::cli_bullets(makebull)
  }

  invisible(NULL)
}
