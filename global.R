library(shiny)
library(bslib)
library(smer)
library(future)
library(promises)
library(DT)
library(ggplot2)
library(shinycssloaders)

options(shiny.maxRequestSize = 5000 * 1024^2)

plan(multisession)

# Helper function
stage_plink_data <- function(bed_path, bim_path, fam_path) {
  temp_dir <- file.path(tempdir(), paste0("gwas_", sample(1000:9999, 1)))
  dir.create(temp_dir, showWarnings = FALSE, recursive = TRUE)
  prefix <- file.path(temp_dir, "dataset")
  
  file.copy(bed_path, paste0(prefix, ".bed"), overwrite = TRUE)
  file.copy(bim_path, paste0(prefix, ".bim"), overwrite = TRUE)
  file.copy(fam_path, paste0(prefix, ".fam"), overwrite = TRUE)
  
  return(prefix)
}

generate_mock_smer_results <- function(n_snps = 1500) {
  # Evenly distribute variants across chromosomes 1 through 22
  chroms <- rep(1:22, length.out = n_snps)
  positions <- unlist(lapply(table(chroms), function(count) sort(sample(1:200000000, count))))
  
    p_vals <- runif(n_snps, 0, 1)
  
   peak_indices <- sample(1:n_snps, 6)
  p_vals[peak_indices] <- 10^(-runif(6, 6, 12)) 
  
  summary_df <- data.frame(
    SNP = paste0("rs", sample(100000:999999, n_snps, replace = FALSE)),
    chr = chroms,
    pos = positions,
    p_value = p_vals,
    stringsAsFactors = FALSE
  )
  
    list(
    summary = summary_df,
    h2 = 0.32,
    g2 = 0.18
  )
}