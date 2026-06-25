server <- function(input, output, session) {
  
  smer_output <- reactiveVal(NULL)
  
  observeEvent(input$run_smer, {
    mode <- isolate(input$data_source)
    
    # 1. Handle File Validation Routing based on mode
    if (mode == "upload") {
      req(input$pheno_file, input$bed_file, input$bim_file, input$fam_file)
      plink_prefix <- stage_plink_data(input$bed_file$datapath, 
                                       input$bim_file$datapath, 
                                       input$fam_file$datapath)
      pheno_path <- input$pheno_file$datapath
    } else if (mode == "server") {
      req(input$pheno_file, input$server_prefix)
      plink_prefix <- input$server_prefix
      pheno_path <- input$pheno_file$datapath
    } else {
      # Simulation requires no external file variables
      plink_prefix <- NULL
      pheno_path <- NULL
    }
    
    # 2. Isolate parameter configurations cleanly away from reactive loops
    mask_path  <- if (!is.null(input$mask_file) && mode != "simulate") isolate(input$mask_file$datapath) else NULL
    threads    <- isolate(input$n_threads)
    blocks     <- isolate(input$n_blocks)
    c_size     <- isolate(input$chunk_size)
    r_vecs     <- isolate(input$n_randvecs)
    sim_snps   <- if (mode == "simulate") isolate(input$sim_snps) else 1000
    
    smer_output(NULL)
    
    # Determine the context message for the notification tray
    status_msg <- if(mode == "simulate") "Generating synthetic epistasis data matrix..." else "Executing Sparse Marginal Epistasis linear mixed modeling..."
    progress_id <- showNotification(status_msg, duration = NULL, type = "message")
    
    # 3. Non-blocking asynchronous calculation block
    future({
      # Source the global file explicitly inside the worker thread scope
      source("global.R", local = TRUE)
      
      if (mode == "simulate") {
        # Artificially delay execution slightly so you can observe the spinner and loader UI 
        Sys.sleep(2.0) 
        return(generate_mock_smer_results(n_snps = sim_snps))
      } else {
        library(smer)
        return(smer::sme(
          plink_file   = plink_prefix,
          pheno_file   = pheno_path,
          mask_file    = mask_path,
          chunk_size   = c_size,
          n_randvecs   = r_vecs,
          n_blocks     = blocks,
          n_threads    = threads,
          log_level    = "WARNING"
        ))
      }
    }) %...>% 
      smer_output() %...>% 
      {
        removeNotification(progress_id)
        showNotification("Analysis finalized successfully!", type = "default")
      } %...!% 
      (function(err) {
        removeNotification(progress_id)
        showNotification(paste("Task Runtime Failure:", err$message), type = "error")
      })
  })
  
  output$results_table <- renderDT({
    req(smer_output())
    datatable(smer_output()$summary, options = list(pageLength = 15, scrollX = TRUE))
  })
  
  output$manhattan_plot <- renderPlot({
    req(smer_output())
    plot_df <- smer_output()$summary
    
    if (!"chr" %in% colnames(plot_df) & "CHR" %in% colnames(plot_df)) plot_df$chr <- plot_df$CHR
    if (!"pos" %in% colnames(plot_df) & "BP" %in% colnames(plot_df))  plot_df$pos <- plot_df$BP
    if (!"p_value" %in% colnames(plot_df) & "P_VALUE" %in% colnames(plot_df)) plot_df$p_value <- plot_df$P_VALUE
    
    req(plot_df$p_value, plot_df$chr, plot_df$pos)
    plot_df$log_p <- -log10(plot_df$p_value)
    
    chr_levels <- sort(unique(plot_df$chr))
    if(all(chr_levels %in% 1:22)) {
      chr_levels <- as.character(sort(as.numeric(chr_levels)))
    }
    plot_df$chr <- factor(plot_df$chr, levels = chr_levels)
    
    ggplot(plot_df, aes(x = pos, y = log_p, color = chr)) +
      geom_point(alpha = 0.6, size = 1.2) +
      facet_wrap(~chr, scales = "free_x", nrow = 1) +
      scale_color_manual(values = rep(c("#1a365d", "#e53e3e"), length(chr_levels))) +
      theme_minimal() +
      labs(x = "Physical Base Position Coordinate", y = "-log10(P-value)") +
      theme(
        legend.position = "none", 
        strip.background = element_blank(),
        axis.text.x = element_blank(),
        panel.spacing = unit(0.2, "lines")
      )
  })
  
  output$heritability_plot <- renderPlot({
    req(smer_output())
    res <- smer_output()
    
    h2_val <- if(!is.null(res$h2)) res$h2 else 0.0
    g2_val <- if(!is.null(res$g2)) res$g2 else 0.0
    err_val <- max(0, 1 - (h2_val + g2_val))
    
    variance_components <- data.frame(
      Component = c("Additive (GRM)", "Epistasis (GxG)", "Residual Error"),
      Variance_Explained = c(h2_val, g2_val, err_val)
    )
    
    ggplot(variance_components, aes(x = Component, y = Variance_Explained, fill = Component)) +
      geom_bar(stat = "identity", width = 0.4, color = "#ffffff", size = 1) +
      scale_fill_manual(values = c("#2b6cb0", "#805ad5", "#718096")) +
      theme_minimal() +
      labs(x = "Model Variance Segment", y = "Proportion of Variance Explained (PVE)") +
      ylim(0, 1) +
      theme(legend.position = "none", panel.grid.minor = element_blank())
  })
}