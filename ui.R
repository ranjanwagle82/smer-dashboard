ui <- page_navbar(
  title = "SMER Dashboard",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  
  sidebar = sidebar(
    title = "Analysis configuration",
    
    radioButtons("data_source", "Data source strategy:",
                 choices = c("Upload local files" = "upload", 
                             "Server/Cluster path" = "server",
                             "Simulate" = "simulate"),
                 selected = "simulate"), 
    
    conditionalPanel(
      condition = "input.data_source == 'upload'",
      fileInput("bed_file", "Upload .bed", accept = ".bed"),
      fileInput("bim_file", "Upload .bim", accept = ".bim"),
      fileInput("fam_file", "Upload .fam", accept = ".fam")
    ),
    
    conditionalPanel(
      condition = "input.data_source == 'server'",
      textInput("server_prefix", "PLINK dataset prefix path", 
                placeholder = "/home/user/data/gwas_cohort")
    ),
    
    conditionalPanel(
      condition = "input.data_source == 'simulate'",
      p(class = "text-muted small", "Generates random genome "),
      numericInput("sim_snps", "Variants to generate (SNPs)", value = 2000, min = 200, step = 200)
    ),
    
    hr(),
    h5("Phenotype & functional prior"),
    conditionalPanel(
      condition = "input.data_source != 'simulate'",
      fileInput("pheno_file", "Phenotype trait file", accept = c(".txt", ".csv")),
      fileInput("mask_file", "HDF5 mask file layout (.h5)", accept = c(".h5", ".hdf5"))
    ),
    conditionalPanel(
      condition = "input.data_source == 'simulate'",
      p(class = "text-muted small", "Phenotype auto-calculated")
    ),
    
    hr(),
    h5("Performance tuning"),
    numericInput("n_threads", "OpenMP parallel threads", value = 2, min = 1),
    numericInput("n_blocks", "Data blocks (memory management)", value = 100, min = 1),
    numericInput("chunk_size", "Chunk size (shared vectors)", value = 250, min = 10),
    numericInput("n_randvecs", "Stochastic trace vectors", value = 10, min = 5),
    
    br(),
    actionButton("run_smer", "Compute", class = "btn-success w-100")
  ),
  
  nav_panel("Data", 
    card(
      card_header("Epistasis asssociations"),
      withSpinner(DTOutput("results_table"))
    )
  ),
  nav_panel("Manhattan",
    card(
      card_header("Genome-wide interaction significance landscape"),
      withSpinner(plotOutput("manhattan_plot", height = "500px"))
    )
  ),
  nav_panel("Heritability",
    card(
      card_header("Variance component partitioning matrix"),
      withSpinner(plotOutput("heritability_plot", height = "400px"))
    )
  ),
  

  nav_spacer(), 
  
  nav_item(
    tags$span(
      "R Wagle", 
      style = "font-size: 1rem; font-weight: 600; color: #ffffff; opacity: 0.85; display: flex; align-items: center; height: 100%;"
    )
  )
)