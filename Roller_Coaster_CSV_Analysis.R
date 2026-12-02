
# ==============================================
# ISA 401 - ROLLER COASTER PARK ANALYSIS
# COMPLETE CORRECTED SCRIPT
# ==============================================

library(tidyverse)
library(stringi)

# ==============================================
# STEP 1: IMPORT SAVED DATA
# ==============================================

wait_times <- read_csv(
  "all_park_wait_times.csv",
  show_col_types = FALSE
)

captain_rankings <- read_csv(
  "captain_coaster_progress.csv",
  show_col_types = FALSE
)

cat("Queue Times rides:", nrow(wait_times), "\n")
cat("Queue Times parks:",
    n_distinct(wait_times$park_name), "\n")

cat("Captain Coaster rankings:",
    nrow(captain_rankings), "\n")

cat("Captain Coaster parks:",
    n_distinct(captain_rankings$park_name), "\n")


# ==============================================
# STEP 2: STANDARDIZE NAMES
# ==============================================

clean_name <- function(x) {
  x |>
    str_to_lower() |>
    stri_trans_general("Latin-ASCII") |>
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


# ==============================================
# STEP 3: REMOVE DUPLICATE RECORDS
# ==============================================

# Remove duplicate Captain Coaster URLs
captain_rankings <- captain_rankings |>
  distinct(coaster_url, .keep_all = TRUE)

# Identify duplicate coaster names within parks
duplicates <- captain_rankings |>
  count(park_key, ride_key) |>
  filter(n > 1)

# Keep one ranking record per matching key
# Review duplicates before final publication
rankings_unique <- captain_rankings |>
  arrange(world_rank) |>
  distinct(
    park_key,
    ride_key,
    .keep_all = TRUE
  )

# Check duplicate Queue Times ride keys
wait_duplicates <- wait_times |>
  count(park_key, ride_key) |>
  filter(n > 1)

# Keep one record per park/ride
# Review duplicate wait records separately
wait_times_unique <- wait_times |>
  distinct(
    park_key,
    ride_key,
    .keep_all = TRUE
  )

cat("Duplicate Captain Coaster keys:",
    nrow(duplicates), "\n")

cat("Duplicate Queue Times keys:",
    nrow(wait_duplicates), "\n")


# ==============================================
# STEP 4: MATCH BOTH DATASETS
# ==============================================

combined <- wait_times_unique |>
  inner_join(
    rankings_unique |>
      select(
        park_key,
        ride_key,
        coaster_score,
        world_rank,
        coaster_url
      ),
    by = c("park_key", "ride_key"),
    relationship = "one-to-one"
  )

cat("Matched roller coasters:",
    nrow(combined), "\n")

cat("Matched amusement parks:",
    n_distinct(combined$park_key), "\n")

View(combined)

write_csv(
  combined,
  "combined_coaster_data.csv"
)


# ==============================================
# STEP 5: IDENTIFY UNMATCHED COASTERS
# ==============================================

unmatched <- rankings_unique |>
  anti_join(
    wait_times_unique,
    by = c("park_key", "ride_key")
  )

View(unmatched)

write_csv(
  unmatched,
  "unmatched_coasters_updated.csv"
)


# ==============================================
# STEP 6: CALCULATE INDIVIDUAL COASTER VALUE
# ==============================================

# 70% coaster quality
# 30% wait time
# 120-minute wait benchmark

coaster_analysis <- combined_updated |>
  filter(
    !is.na(coaster_score),
    !is.na(avg_wait_mins),
    avg_wait_mins >= 0
  ) |>
  mutate(
    wait_score = 100 * (
      1 - pmin(avg_wait_mins, 120) / 120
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
  "final_coaster_analysis.csv"
)


# ==============================================
# STEP 7: CALCULATE QUALITY FOR EACH PARK
# ==============================================

# Uses all ranked coasters, not just
# coasters matched with Queue Times

park_quality <- captain_rankings |>
  filter(
    !is.na(coaster_score),
    !is.na(park_key),
    !is.na(ride_key)
  ) |>
  group_by(park_key) |>
  summarise(
    park_name = first(park_name),
    
    total_ranked_coasters = n(),
    
    avg_quality = mean(coaster_score),
    
    median_quality = median(coaster_score),
    
    pct_elite = 100 * mean(
      coaster_score >= 90
    ),
    
    pct_poor = 100 * mean(
      coaster_score < 60
    ),
    
    best_world_rank = min(world_rank,
                          na.rm = TRUE),
    
    .groups = "drop"
  )


# ==============================================
# STEP 8: CALCULATE WAIT TIMES FOR EACH PARK
# ==============================================

park_waits <- coaster_analysis |>
  group_by(park_key) |>
  summarise(
    matched_coasters = n_distinct(ride_key),
    
    avg_wait = mean(avg_wait_mins),
    
    median_wait = median(avg_wait_mins),
    
    .groups = "drop"
  )


# ==============================================
# STEP 9: COMBINE PARK QUALITY AND WAITS
# ==============================================

park_rankings_base <- park_quality |>
  inner_join(
    park_waits,
    by = "park_key"
  ) |>
  mutate(
    coverage_pct = 100 *
      matched_coasters /
      total_ranked_coasters
  )

View(park_rankings_base)


# ==============================================
# STEP 10: CREATE FAIRER PARK RANKINGS
# ==============================================

# Bayesian adjustment:
# Pull small park collections toward
# the overall coaster quality average

global_quality <- mean(
  captain_rankings$coaster_score,
  na.rm = TRUE
)

# Equivalent to 3 average-rated coasters
prior_strength <- 3

park_rankings_fair <- park_rankings_base |>
  mutate(
    
    # Adjust quality for smaller parks
    adjusted_quality = (
      total_ranked_coasters * avg_quality +
        prior_strength * global_quality
    ) / (
      total_ranked_coasters + prior_strength
    ),
    
    # Reward additional coasters but
    # with diminishing returns
    quantity_score = 100 *
      log1p(
        pmin(total_ranked_coasters, 15)
      ) / log1p(15),
    
    # Lower waits receive higher scores
    wait_score = 100 * (
      1 - pmin(
        pmax(avg_wait, 0),
        120
      ) / 120
    ),
    
    # Original 70/30 scoring system
    original_score = (
      0.70 * avg_quality +
        0.30 * wait_score
    ),
    
    # New fair scoring system
    # 60% adjusted quality
    # 30% wait time
    # 10% collection size
    overall_score_fair = (
      0.60 * adjusted_quality +
        0.30 * wait_score +
        0.10 * quantity_score
    ),
    
    # Eligibility requirements
    eligible = (
      matched_coasters >= 3 &
        coverage_pct >= 50
    )
  )


# ==============================================
# STEP 11: RANK ELIGIBLE PARKS
# ==============================================

final_park_rankings <- park_rankings_fair |>
  filter(eligible) |>
  arrange(desc(overall_score_fair)) |>
  mutate(
    park_rank = row_number()
  ) |>
  relocate(park_rank)

View(final_park_rankings)


# ==============================================
# STEP 12: REVIEW EXCLUDED PARKS
# ==============================================

parks_needing_more_data <- park_rankings_fair |>
  filter(!eligible)

View(parks_needing_more_data)


# ==============================================
# STEP 13: COMPARE OLD AND NEW RANKINGS
# ==============================================

# Compare both scoring systems using
# the SAME set of eligible parks

ranking_comparison <- park_rankings_fair |>
  filter(eligible) |>
  mutate(
    original_rank = min_rank(
      desc(original_score)
    ),
    
    fair_rank = min_rank(
      desc(overall_score_fair)
    ),
    
    rank_change = original_rank - fair_rank
  ) |>
  select(
    park_name,
    total_ranked_coasters,
    matched_coasters,
    coverage_pct,
    avg_quality,
    adjusted_quality,
    avg_wait,
    original_score,
    original_rank,
    overall_score_fair,
    fair_rank,
    rank_change
  ) |>
  arrange(fair_rank)

View(ranking_comparison)


# ==============================================
# STEP 14: CHECK RANKING RESULTS
# ==============================================

cat("\n========== RESULTS ==========\n")

cat("Total matched coasters:",
    nrow(combined), "\n")

cat("Total parks with matched coasters:",
    nrow(park_rankings_fair), "\n")

cat("Eligible parks:",
    nrow(final_park_rankings), "\n")

cat("Parks needing more data:",
    nrow(parks_needing_more_data), "\n")

cat("\nTOP 20 AMUSEMENT PARKS:\n")

final_park_rankings |>
  select(
    park_rank,
    park_name,
    total_ranked_coasters,
    matched_coasters,
    avg_quality,
    avg_wait,
    overall_score_fair
  ) |>
  print(n = 20)


# ==============================================
# STEP 15: EXPORT ALL FINAL DATA
# ==============================================

write_csv(
  final_park_rankings,
  "final_fair_park_rankings.csv"
)

write_csv(
  park_rankings_fair,
  "all_parks_with_scores.csv"
)

write_csv(
  parks_needing_more_data,
  "parks_needing_more_data.csv"
)

write_csv(
  ranking_comparison,
  "ranking_comparison.csv"
)

cat("\nALL FILES SAVED SUCCESSFULLY!\n")

# Show where CSV files are saved
getwd()

# ==============================================
# END OF SCRIPT
# ==============================================


# ==========================================
# FIND POSSIBLE COASTER MATCHES
# ==========================================

library(tidyverse)
library(stringdist)

# Get unmatched coasters at covered parks
unmatched_with_park_data <- unmatched |>
  filter(park_key %in% wait_times$park_key)

# Compare coaster names within the same park
possible_matches <- unmatched_with_park_data |>
  select(
    park_name,
    park_key,
    captain_ride = ride,
    captain_ride_key = ride_key,
    coaster_url,
    world_rank
  ) |>
  inner_join(
    wait_times |>
      select(
        park_key,
        queue_ride = ride,
        queue_ride_key = ride_key,
        avg_wait_mins
      ),
    by = "park_key",
    relationship = "many-to-many"
  ) |>
  mutate(
    similarity = 1 - stringdist(
      captain_ride_key,
      queue_ride_key,
      method = "jw"
    )
  ) |>
  group_by(coaster_url) |>
  slice_max(
    similarity,
    n = 3,
    with_ties = FALSE
  ) |>
  ungroup() |>
  arrange(desc(similarity))

# View suggested matches
View(possible_matches)

# Save to CSV
write_csv(
  possible_matches,
  "possible_coaster_matches.csv"
)

possible_matches |>
  filter(similarity >= 0.90) |>
  View()

strong_matches <- possible_matches |>
  filter(similarity >= 0.90) |>
  select(
    park_name,
    captain_ride,
    queue_ride,
    similarity,
    avg_wait_mins,
    coaster_url
  ) |>
  arrange(desc(similarity))

View(strong_matches)

write_csv(
  strong_matches,
  "strong_coaster_matches.csv"
)

review_matches <- strong_matches |>
  mutate(approved = "")

write_csv(
  review_matches,
  "coaster_matches_to_review.csv"
)

approved_matches <- read_csv(
  "coaster_matches_to_review.csv",
  show_col_types = FALSE
) |>
  filter(str_to_lower(str_trim(approved)) == "yes")

duplicate_assignments <- approved_matches |>
  count(park_name, queue_ride) |>
  filter(n > 1)

View(duplicate_assignments)

cat("Approved matches:", nrow(approved_matches), "\n")


# ==========================================
# STEP 1: REMOVE DUPLICATE ASSIGNMENTS
# ==========================================

approved_unique <- approved_matches |>
  arrange(desc(similarity)) |>
  distinct(
    park_name,
    queue_ride,
    .keep_all = TRUE
  )

cat("Original approved pairs:",
    nrow(approved_matches), "\n")

cat("Unique approved pairs:",
    nrow(approved_unique), "\n")

View(approved_unique)

write_csv(
  approved_unique,
  "approved_unique_matches.csv"
)


# ==========================================
# STEP 2: ADD VERIFIED FUZZY MATCHES
# ==========================================

# Get Captain Coaster scores and ranks
new_matches <- approved_unique |>
  inner_join(
    captain_rankings |>
      select(
        coaster_url,
        coaster_score,
        world_rank
      ),
    by = "coaster_url",
    relationship = "many-to-one"
  ) |>
  mutate(
    park_id = NA_integer_,
    country = NA_character_,
    ride = captain_ride,
    park_key = clean_name(park_name),
    ride_key = clean_name(captain_ride)
  ) |>
  select(
    park_id,
    park_name,
    country,
    ride,
    avg_wait_mins,
    park_key,
    ride_key,
    coaster_score,
    world_rank,
    coaster_url
  )

# Append to your existing exact matches
combined_updated <- bind_rows(
  combined,
  new_matches
) |>
  distinct(coaster_url, .keep_all = TRUE)

cat("Previous matched rides:",
    nrow(combined), "\n")

cat("New matched rides:",
    nrow(combined_updated), "\n")

View(combined_updated)

write_csv(
  combined_updated,
  "combined_coaster_data_updated.csv"
)

approved_matches <- review_check |>
  mutate(
    approved = str_to_lower(
      str_trim(as.character(approved))
    )
  ) |>
  filter(approved == "yes")

approved_unique <- approved_matches |>
  arrange(desc(similarity)) |>
  distinct(
    park_name,
    queue_ride,
    .keep_all = TRUE
  )

cat("Approved pairs:", nrow(approved_matches), "\n")
cat("Unique approved pairs:", nrow(approved_unique), "\n")


# ==========================================
# ADD APPROVED COASTER MATCHES
# ==========================================

# Get coaster scores and worldwide rankings
new_matches <- approved_unique |>
  left_join(
    captain_rankings |>
      select(
        coaster_url,
        coaster_score,
        world_rank
      ) |>
      distinct(coaster_url, .keep_all = TRUE),
    by = "coaster_url"
  ) |>
  mutate(
    park_id = NA_integer_,
    country = NA_character_,
    ride = captain_ride,
    park_key = clean_name(park_name),
    ride_key = clean_name(captain_ride)
  ) |>
  select(
    park_id,
    park_name,
    country,
    ride,
    avg_wait_mins,
    park_key,
    ride_key,
    coaster_score,
    world_rank,
    coaster_url
  )

# Combine original and new matches
combined_updated <- bind_rows(
  combined,
  new_matches
) |>
  distinct(coaster_url, .keep_all = TRUE)

# Check results
cat("Original matches:", nrow(combined), "\n")
cat("New approved matches:", nrow(new_matches), "\n")
cat("Updated total:", nrow(combined_updated), "\n")

View(combined_updated)

# Save your updated dataset
write_csv(
  combined_updated,
  "combined_coaster_data_updated.csv"
)
