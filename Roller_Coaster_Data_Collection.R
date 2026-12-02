
# ==========================================
# ISA 401 - ROLLER COASTER DATA COLLECTION
# ==========================================

library(tidyverse)
library(rvest)
library(jsonlite)

# ==========================================
# STEP 1: CHOOSE WHAT TO UPDATE
# ==========================================

# FALSE = use existing saved data
# TRUE = collect new data from the website

update_wait_times <- FALSE
update_coaster_rankings <- FALSE

# Only enable automated collection if
# permitted by the respective websites.


# ==========================================
# STEP 2: QUEUE TIMES DATA
# ==========================================

wait_file <- "all_park_wait_times.csv"

if (update_wait_times) {
  
  park_groups <- fromJSON(
    "https://queue-times.com/parks.json",
    simplifyVector = FALSE
  )
  
  parks <- map_dfr(park_groups, function(group) {
    map_dfr(group$parks, function(park) {
      tibble(
        park_id = as.integer(park$id),
        park_name = park$name,
        country = park$country
      )
    })
  })
  
  # Save to a NEW file until validated
  wait_results <- list()
  failed_parks <- list()
  
  for (i in seq_len(nrow(parks))) {
    
    park_id <- parks$park_id[i]
    
    url <- paste0(
      "https://queue-times.com/parks/",
      park_id, "/stats"
    )
    
    cat("Park", i, "of", nrow(parks), "\n")
    
    result <- tryCatch({
      
      tables <- read_html(url) |>
        html_elements("table") |>
        html_table()
      
      matching <- keep(tables, ~ any(
        str_detect(
          names(.x),
          regex("overall average", ignore_case = TRUE)
        )
      ))
      
      if (length(matching) == 0) {
        stop("Average wait table not found")
      }
      
      matching[[1]] |>
        select(1:2) |>
        set_names("ride", "avg_wait_mins") |>
        mutate(
          ride = str_squish(as.character(ride)),
          avg_wait_mins = parse_number(
            as.character(avg_wait_mins)
          ),
          park_id = park_id,
          park_name = parks$park_name[i],
          country = parks$country[i]
        ) |>
        relocate(park_id, park_name, country)
      
    }, error = function(e) {
      
      failed_parks[[length(failed_parks) + 1]] <<-
        tibble(
          park_id = park_id,
          reason = conditionMessage(e)
        )
      
      NULL
    })
    
    if (!is.null(result)) {
      wait_results[[length(wait_results) + 1]] <- result
    }
    
    if (i %% 10 == 0) {
      write_csv(
        bind_rows(wait_results),
        "wait_times_refresh_progress.csv"
      )
    }
    
    Sys.sleep(2)
  }
  
  write_csv(
    bind_rows(wait_results),
    "all_park_wait_times_new.csv"
  )
  
  write_csv(
    bind_rows(failed_parks),
    "failed_parks_new.csv"
  )
  
  cat("Wait-time refresh saved for review.\n")
}

# Load ORIGINAL saved data
if (!file.exists(wait_file)) {
  stop("Missing all_park_wait_times.csv")
}

wait_times <- read_csv(
  wait_file,
  show_col_types = FALSE
)


# ==========================================
# STEP 3: CAPTAIN COASTER DATA
# ==========================================

coaster_file <- "captain_coaster_progress.csv"

if (!file.exists(coaster_file)) {
  stop("Missing captain_coaster_progress.csv")
}

captain_rankings <- read_csv(
  coaster_file,
  show_col_types = FALSE
)

if (update_coaster_rankings) {
  
  # Reuse saved links - no need to
  # revisit all 42 ranking pages
  links <- read_csv(
    "all_coaster_links.csv",
    show_col_types = FALSE
  )$coaster_url
  
  remaining <- setdiff(
    links,
    captain_rankings$coaster_url
  )
  
  scrape_coaster <- function(url) {
    
    page <- read_html(url)
    
    ride <- page |>
      html_element("h1") |>
      html_text2() |>
      str_squish()
    
    title_parts <- page |>
      html_element("title") |>
      html_text2() |>
      str_split("\\s*•\\s*") |>
      pluck(1)
    
    if (length(title_parts) < 3) {
      stop("Park name not found")
    }
    
    page_text <- page |>
      html_element("body") |>
      html_text2() |>
      str_squish()
    
    score <- str_match(
      page_text,
      regex(
        "SCORE\\s*([0-9]+(?:\\.[0-9]+)?)\\s*%",
        ignore_case = TRUE
      )
    )[, 2] |>
      as.numeric()
    
    rank <- str_match(
      page_text,
      regex(
        "RANK\\s*#\\s*([0-9]+)",
        ignore_case = TRUE
      )
    )[, 2] |>
      as.integer()
    
    if (is.na(score) || is.na(rank)) {
      stop("Score or ranking not found")
    }
    
    tibble(
      park_name = str_squish(
        title_parts[length(title_parts) - 1]
      ),
      ride = ride,
      coaster_score = score,
      world_rank = rank,
      coaster_url = url
    )
  }
  
  for (i in seq_along(remaining)) {
    
    cat("Remaining coaster",
        i, "of", length(remaining), "\n")
    
    result <- tryCatch(
      scrape_coaster(remaining[i]),
      error = function(e) {
        message(conditionMessage(e))
        NULL
      }
    )
    
    if (!is.null(result)) {
      captain_rankings <- bind_rows(
        captain_rankings, result
      )
    }
    
    if (i %% 25 == 0) {
      write_csv(
        captain_rankings,
        "captain_coaster_progress.csv"
      )
    }
    
    Sys.sleep(2)
  }
  
  captain_rankings <- captain_rankings |>
    distinct(coaster_url, .keep_all = TRUE)
  
  write_csv(captain_rankings, coaster_file)
}


# ==========================================
# STEP 4: VERIFY YOUR EXISTING DATA
# ==========================================

cat("\n========== DATA SUMMARY ==========\n")

cat("Queue Times rides:",
    nrow(wait_times), "\n")

cat("Queue Times parks:",
    n_distinct(wait_times$park_name), "\n")

cat("Captain Coaster rankings:",
    nrow(captain_rankings), "\n")

cat("Captain Coaster parks:",
    n_distinct(captain_rankings$park_name), "\n")

cat("\nWorking directory:\n")
print(getwd())

# ==========================================
# END
# ==========================================

library(tidyverse)

review_check <- read_csv(
  "coaster_matches_to_review.csv",
  show_col_types = FALSE
)

table(review_check$approved, useNA = "ifany")