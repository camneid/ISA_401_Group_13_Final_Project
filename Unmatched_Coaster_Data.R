# Unmatched coasters at parks covered by Queue Times

unmatched_with_park_data <- unmatched |>
  filter(
    park_key %in% wait_times$park_key
  ) |>
  arrange(world_rank)

View(unmatched_with_park_data)

cat(
  "Unmatched coasters at covered parks:",
  nrow(unmatched_with_park_data),
  "\n"
)