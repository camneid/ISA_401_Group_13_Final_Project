library(tidyverse)
library(stringi)

wait_times <- read_csv(
  "all_park_wait_times.csv",
  show_col_types = FALSE
)

captain_rankings <- read_csv(
  "captain_coaster_progress.csv",
  show_col_types = FALSE
)

cat("Queue Times rides:", nrow(wait_times), "\n")
cat("Queue Times parks:", n_distinct(wait_times$park_name), "\n")
cat("Captain Coaster rankings:", nrow(captain_rankings), "\n")
cat("Captain Coaster parks:", n_distinct(captain_rankings$park_name), "\n")

# Clean names for matching
clean_name <- function(x) {
  x |>
    str_to_lower() |>
    stringi::stri_trans_general("Latin-ASCII") |>
    str_replace_all("[^a-z0-9]", "")
}

wait_times <- wait_times |>
  mutate(
    park_key = clean_name(park_name),
    ride_key = clean_name(ride)
  )

captain_rankings <- captain_rankings |>
  mutate(
    park_key = clean_name(park_name),
    ride_key = clean_name(ride)
  )

# Check for duplicate ride names within parks
duplicates <- captain_rankings |>
  count(park_key, ride_key) |>
  filter(n > 1)

View(duplicates)

# Avoid accidental many-to-many matches
rankings_unique <- captain_rankings |>
  group_by(park_key, ride_key) |>
  arrange(world_rank, .by_group = TRUE) |>
  slice_head(n = 1) |>
  ungroup()

# Combine datasets
combined <- wait_times |>
  inner_join(
    rankings_unique |>
      select(
        park_key,
        ride_key,
        coaster_score,
        world_rank,
        coaster_url
      ),
    by = c("park_key", "ride_key")
  )

# Check results
cat("Matched rides:", nrow(combined), "\n")
cat("Matched parks:", n_distinct(combined$park_name), "\n")

View(combined)

unmatched <- captain_rankings |>
  anti_join(
    wait_times,
    by = c("park_key", "ride_key")
  )

View(unmatched)

write_csv(
  unmatched,
  "unmatched_coasters_updated.csv"
)

coaster_analysis <- combined |>
  filter(
    !is.na(coaster_score),
    !is.na(avg_wait_mins)
  ) |>
  mutate(
    wait_score = 100 * (
      1 - pmin(pmax(avg_wait_mins, 0), 120) / 120
    ),
    coaster_value = (
      0.70 * coaster_score +
        0.30 * wait_score
    )
  ) |>
  arrange(desc(coaster_value))

View(coaster_analysis)

write_csv(
  coaster_analysis,
  "final_coaster_analysis_updated.csv"
)

park_rankings <- coaster_analysis |>
  group_by(park_name) |>
  arrange(
    desc(coaster_score),
    .by_group = TRUE
  ) |>
  slice_head(n = 5) |>
  summarise(
    coasters_analyzed = n(),
    avg_quality = mean(coaster_score),
    avg_wait = mean(avg_wait_mins),
    avg_value = mean(coaster_value),
    .groups = "drop"
  ) |>
  filter(coasters_analyzed == 5) |>
  arrange(desc(avg_value)) |>
  mutate(
    park_rank = row_number()
  )

View(park_rankings)

write_csv(
  park_rankings,
  "park_rankings_updated.csv"
)

nrow(combined)
n_distinct(combined$park_name)