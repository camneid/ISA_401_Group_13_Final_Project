# Ranking Amusement Park Rides

ISA 401 Final Project, Fall 2026, Team 13, Section A

<<<<<<< Updated upstream
<<<<<<< Updated upstream
=======

>>>>>>> Stashed changes
=======
>>>>>>> Stashed changes
## Submission

| Item | Link |
|---|---|
| Dashboard (Tableau Public or Power BI) | [link] |
| Recorded technical presentation (YouTube, unlisted) | [link] |
<<<<<<< Updated upstream
<<<<<<< Updated upstream
| This repository | https://github.com/camneid/ISA_401_Group_13_Final_Project |
=======
| This repository |  |
>>>>>>> Stashed changes
=======
| This repository | [https://github.com/camneid/ISA_401_Group_13_Final_Project] |
>>>>>>> Stashed changes

## Team

| Member | What I built | Portfolio project entry |
|---|---|---|
<<<<<<< Updated upstream
<<<<<<< Updated upstream
| Carson Porter |  Worked on the dataset captain coaster and was able to make the initial rankings list. Although we all worked on each RMD, I primarily focused on the Clean and Validation RMD. I also helped with the graphs, making of the storyboard and the ReadMe.md | https://cporter229.github.io/portfolio/ | 
| Cameron Neidrich |  I scraped the information for the Queuetimes source in 01_acquire.Rmd, I primarily focused on the 03_Merge.Rmd, making sure the final data set was ready for visualizations, and helped with the visualizations themselves.  | https://camneid.github.io/portfolio/  |
| Charlie Krzyminski | [ ] | [ ] |
=======
| Carson Porter | Worked on the dataset captain coaster and was able to make the initial rankings list. Although we all worked on each RMD, I primarily focused on the Clean and Validation RMD. I also helped with the graphs, making of the storyboard and the ReadMe.md | https://cporter229.github.io/portfolio/ |
| Cameron Neidrich |   |   |
| Charlie Krzyminski |   |   |
>>>>>>> Stashed changes
=======
| Carson Porter | [for example: the API pulls and the merge] | [https://USERNAME.github.io/portfolio/#...] |
<<<<<<< HEAD
| Cameron Neidrich | [ ] | [ ] |
| Charlie Krzyminski | [ ] | |
=======
| Cameron Neidrich | [ I scraped the information for the Queuetimes source in 01_acquire.Rmd, I primarily focused on the 03_Merge.Rmd, making sure the final data set was ready for visualizations, and helped with the visualizations themselves. ] | [https://camneid.github.io/portfolio/ ] |
| Charlie Krzyminski | [ ] | [ ] |
>>>>>>> 4a353a288781fc08e830ff9b016e12b9227a0e65
>>>>>>> Stashed changes

Each member adds this project to their own portfolio site, in their own words, with a link
back to this repository and the dashboard, and updates the Skills section of their portfolio
and of their `business_intelligence` README with skills they used in this project.

## The Question

Problem - As amusement parks become more expensive, what rides provide the best value and are the most worth visiting? Research Question - What amusement park rides provide the most value? (wait time, rankings, duration)

 This matters because we wanted to figure out the best rides not just based on popular rides, but also accounting for wait times and duration of the ride. This is interesting because most websites provide rankings of rides, but don't account for the value the rider gets based on how long they wait and how long the ride is.

## Data Sources

| Source | Link | Method | One row is  | Code |
|---|---|---|---|---|
| Queue Times | [Queue Times](https://queue-times.com/) | Web scraping | Each row is a singular ride in a park with its average wait time | [01_acquire.Rmd](markdowns/01_acquire.Rmd) |
| Captain Coaster | [Captain Coaster Rankings](https://captaincoaster.com/en/ranking/) | Web scraping | Each row is a singular ranked roller coaster in a park | [01_acquire.Rmd](markdowns/01_acquire.Rmd) |
| Coasterpedia | [Coasterpedia](https://coasterpedia.net/wiki/Coasters) | API | Each row is a singular coaster with technical information and operating status | [01_acquire.Rmd](markdowns/01_acquire.Rmd) |


## Pipeline

| Step | File | What it does |
|---|---|---|
| 1. Acquire | [markdowns/01_acquire.Rmd](markdowns/01_acquire.Rmd) | Collects raw roller coaster data from Queue Times and Captain Coaster through web scraping and from Coasterpedia through its API. Saves the raw datasets as CSV files. |
| 2. Clean and transform | [markdowns/02_clean.Rmd](markdowns/02_clean.Rmd) | Standardizes coaster and park names, converts variables to appropriate data types, identifies missing values, and removes duplicate records. |
| 3. Merge | [markdowns/03_merge.Rmd](markdowns/03_merge.Rmd) | Combines Queue Times and Captain Coaster using standardized identifiers, then incorporates Coasterpedia information using fuzzy matching and manually verified matches. |
| 4. Validate and summarize | [markdowns/04_validate.Rmd](markdowns/04_validate.Rmd) | Checks for duplicate records, invalid values, missing information, operating status, and matching coverage to evaluate the reliability of the final dataset. |

Raw files go in `data/raw/`; the cleaned and merged files go in `data/processed/`.

## How to Reproduce

1. R version: R 4.x.x or a compatible newer version. Packages used include `tidyverse`, `rvest`, `jsonlite`, `httr`, `stringi`, `stringdist`, `knitr`, and `rmarkdown`.

2. API keys: Create a `.Renviron` file in the project folder with the following environment variable (using your own API key):

   `COASTERPEDIA_API_KEY=YOUR_API_KEY_HERE`

   The API key is required to acquire information from Coasterpedia. Do not upload the `.Renviron` file or expose API credentials on GitHub.

3. Knit the four files in `markdowns/` in order, 01 to 04:

   - [01_acquire.Rmd](markdowns/01_acquire.Rmd)
   - [02_clean.Rmd](markdowns/02_clean.Rmd)
   - [03_merge.Rmd](markdowns/03_merge.Rmd)
      - Go into coasterpedia_matches_to_review.csv and enter the yes into the approved column
      - Save File
      - Re-knit 03_merge.Rmd
   - [04_validate.Rmd](markdowns/04_validate.Rmd)

   The Merge stage requires manual review of potential Coasterpedia fuzzy matches before the approved matches are incorporated into the final dataset.


## The Final Dataset

- File: [data/processed/combined_three_sources.csv](data/processed/combined_three_sources.csv) 
- One row is: [ One roller coaster matched between Queue Times and Captain Coaster, with available Coasterpedia information added through manually approved matches. ]
- Rows and columns: [ 453 rows and 14 columns. ]

| Column | Type | Description | Source |
|---|---|---|---|
| `park_id` | Numeric | Unique identifier for each amusement park | Queue Times |
| `park_name` | Character | Name of the amusement park | Queue Times |
| `country` | Character | Country where the amusement park is located | Queue Times |
| `ride` | Character | Name of the roller coaster or attraction | Queue Times |
| `avg_wait_mins` | Numeric | Historical average waiting time in minutes | Queue Times |
| `park_key` | Character | Standardized park name used for matching datasets | Cleaning |
| `ride_key` | Character | Standardized ride name used for matching datasets | Cleaning |
| `coaster_score` | Numeric | Coaster quality rating on a 0–100 scale | Captain Coaster |
| `world_rank` | Numeric | Worldwide ranking of the roller coaster | Captain Coaster |
| `coaster_url` | Character | URL of the coaster's Captain Coaster page | Captain Coaster |
| `coasterpedia_id` | Numeric | Unique identifier for the matched Coasterpedia record | Coasterpedia |
| `coasterpedia_status` | Character | Recorded operating status of the coaster | Coasterpedia |
| `coasterpedia_speed` | Numeric | Recorded speed of the coaster | Coasterpedia |
| `coasterpedia_duration` | Numeric | Recorded duration of the coaster | Coasterpedia |


## Data Issues and How We Handled Them

1. Inconsistent ride and park names

The three websites do not always use the same naming conventions. Some rides have different punctuation, capitalization, spacing, or accented characters.

We standardized names by converting them to lowercase and removing special characters, spaces, and accents. These standardized identifiers allowed us to match rides more consistently across datasets.

2. Duplicate records

Some records contained duplicate identifiers or repeated coaster information. If left unaddressed, these duplicates could result in individual roller coasters being counted multiple times.

We identified duplicate records during cleaning and checked for repeated coaster URLs and Coasterpedia IDs during validation.

3. Unmatched roller coasters

Not every roller coaster appeared in all three datasets. Different websites also sometimes use different names for the same attraction.

We initially matched Queue Times and Captain Coaster using standardized park and ride names. We then used Jaro-Winkler fuzzy matching to identify potential Coasterpedia matches within the same parks. Matches were manually reviewed before being included in the final dataset. 

Some of the top ranked rides did not match namewise between datasets so we had to manually match them within the CSV. 

4. Missing technical information

Some roller coasters did not contain complete speed, duration, or operating-status information.


## Validation Table

The observations that break an expected rule (impossible values, duplicates, invalid labels or
codes, failed joins). Produced in `markdowns/04_validate.Rmd`.

| Rule | Rows that break it | What we did |
| --- | --- | --- |
| Duplicate Captain Coaster URLs | 0 | Checked coaster identifiers to confirm that the final dataset did not contain duplicate coaster URLs. |
| Duplicate nonmissing Coasterpedia IDs | 0 | Verified that a Coasterpedia record was not assigned to multiple merged coasters. |
| Negative average wait times | 0 | Checked that average waiting times were nonnegative. |
| Coaster quality scores outside 0–100 | 0 | Confirmed that quality ratings were within the expected range. |
| Worldwide rankings below 1 | 0 | Confirmed that recorded rankings were positive. |
| Missing Coasterpedia matches | 34 | Retained the roller coasters while leaving unavailable Coasterpedia information missing. |
| Missing coaster speed | 63 | Preserved missing values and excluded them from analyses that require speed information. |
| Missing ride duration | 185 | Preserved missing values and excluded them from analyses that require ride duration. |
| Missing operating status | 34 | Classified unavailable status information as unknown rather than assuming the coaster was operating. |

## Limitations

1. Historical wait times

The average waiting times provided by Queue Times represent historical observations rather than real-time conditions. Actual wait times can vary depending on the day, season, weather, and number of visitors.

2. Incomplete roller coaster coverage

Not every roller coaster in the world appears in all three datasets. Because our final dataset requires successful matching between Queue Times and Captain Coaster, some attractions and amusement parks are excluded from our comparisons.

3. Subjective coaster rankings

Captain Coaster ratings represent evaluations of roller coaster quality, but different riders may have different preferences. Some visitors may value intensity and speed, while others may prioritize comfort, theme, or ride duration.

4. Missing technical characteristics

Not every Coasterpedia record includes complete technical information. Missing speed or duration values reduce the number of roller coasters available for certain comparisons.

5. Potential fuzzy matching errors

Although our group manually reviewed potential matches, similarly named attractions, renamed rides, or roller coasters with multiple tracks could result in occasional matching errors.

6. Changing operating conditions

Operating statuses can change over time due to temporary closing for maintenance, weather, or other reasons. We did not include this into the scope of our project.

7. Financial costs are not fully included

Although our project examines which rides provide the greatest experience relative to waiting time and ride duration, it does not account for admission prices, travel costs, hotels, or other expenses associated with visiting an amusement park.

Overall, these limitations should be considered when interpreting our findings. Our project helps identify potentially valuable roller coaster experiences, but it cannot guarantee the experience a visitor will have on a particular day.