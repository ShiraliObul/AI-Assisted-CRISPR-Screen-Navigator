
library(shiny)
library(ggplot2)
library(httr2)

gene_long <- read.csv("data/gene_level_long.csv")
sgrna_long <- read.csv("data/sgrna_level_long.csv")

# Filter data
drop_nt = function(d) {
  d[!grepl("^NonTargetingControl", d$gene), , drop = FALSE]
}

keep_lfc = function(d) {
  d[!is.na(d$lfc), , drop = FALSE]
}

gene_long = keep_lfc(drop_nt(gene_long))
sgrna_long = keep_lfc(drop_nt(sgrna_long))

CONTRASTS = sort(unique(gene_long$contrast))
GENES = sort(unique(gene_long$gene))


# Gene-level bar plot
plot_genes_bars = function(d) {
  
  d$gene = factor(d$gene, levels = d$gene[order(d$lfc)])
  
  ggplot(d, aes(gene, lfc, fill = lfc > 0)) +
    geom_col(width = 0.75) +
    geom_hline(yintercept = 0, colour = "gray30") +
    scale_fill_manual(
      values = c("TRUE" = "red", "FALSE" = "black"),
      guide = "none"
    ) +
    coord_flip() +
    labs(
      x = NULL,
      y = "Log2 Fold Change",
      subtitle = "Red = enriched, black = depleted"
    ) +
    theme_bw(base_size = 12)
}


# sgRNA-level box plot
plot_sgrna_box = function(d, points = FALSE) {
  
  ord = tapply(d$lfc, d$gene, median, na.rm = TRUE)
  d$gene = factor(d$gene, levels = names(sort(ord)))
  
  p = ggplot(d, aes(gene, lfc)) +
    geom_hline(
      yintercept = 0,
      linetype = "dashed",
      colour = "grey40"
    ) +
    geom_boxplot(fill = "grey85", outlier.size = 0.6) +
    coord_flip() +
    labs(
      x = NULL,
      y = "Log2 Fold Change per guide",
      subtitle = "Spread shows whether guides agree"
    ) +
    theme_bw(base_size = 12)
  
  if (isTRUE(points)) {
    p = p + geom_jitter(height = 0.15, size = 0.7, alpha = 0.5)
  }
  
  p
}


# =========================
# USER INTERFACE
# =========================

ui = fluidPage(
  
  titlePanel("GSE302623: in vivo CRISPR screen in mouse KPC tumors"),
  
  sidebarLayout(
    
    sidebarPanel(
      width = 3,
      
      radioButtons(
        "level",
        "View",
        c(
          "Gene level (bar)" = "gene",
          "sgRNA level (box)" = "sgrna"
        ),
        selected = "gene"
      ),
      
      selectInput(
        "contrast",
        "Contrast",
        choices = CONTRASTS,
        selected = CONTRASTS[1]
      ),
      
      helpText(
        "The two contrasts are reciprocal comparisons of the same tumors, so signs mirror between them."
      ),
      
      hr(),
      
      selectizeInput(
        "genes",
        "Genes (optional)",
        choices = NULL,
        multiple = TRUE,
        options = list(
          placeholder = "Strongest genes",
          plugins = list("remove_button")
        )
      ),
      
      sliderInput(
        "topn",
        "How many genes when none selected",
        min = 5,
        max = 20,
        value = 15,
        step = 5
      ),
      
      conditionalPanel(
        "input.level == 'sgrna'",
        checkboxInput("points", "Overlay guide points", FALSE)
      ),
      
      downloadButton(
        "download",
        "Download shown rows (CSV)",
        class = "btn-sm"
      )
    ),
    
    mainPanel(
      width = 9,
      
      # Existing CRISPR analysis
      h3("CRISPR Screen Explorer"),
      
      plotOutput("plot", height = "520px"),
      
      tableOutput("table"),
      
      hr(),
      
      # NEW: AI Assistant
      h3("CRISPR AI Assistant"),
      
      p(
        "Ask questions about your CRISPR screening results."
      ),
      
      textAreaInput(
        "agent_question",
        "Ask the CRISPR AI Assistant",
        placeholder = "Which genes are the strongest candidates?",
        width = "100%",
        rows = 3
      ),
      
      actionButton(
        "ask_agent",
        "Ask AI Assistant",
        icon = icon("paper-plane"),
        class = "btn-primary"
      ),
      
      br(),
      br(),
      
      h4("AI Assistant Response"),
      
      verbatimTextOutput("agent_answer")
    )
  )
)


# =========================
# SERVER
# =========================

server = function(input, output, session) {
  
  updateSelectizeInput(
    session,
    "genes",
    choices = GENES,
    server = TRUE
  )
  
  
  # Select genes
  focus_genes = reactive({
    
    if (length(input$genes)) {
      return(input$genes)
    }
    
    d = gene_long[gene_long$contrast == input$contrast, ]
    
    strength = tapply(abs(d$lfc), d$gene, max, na.rm = TRUE)
    
    names(sort(strength, decreasing = TRUE))[
      seq_len(min(input$topn, length(strength)))
    ]
  })
  
  
  # Filter data
  shown_rows = reactive({
    
    d = if (identical(input$level, "sgrna")) {
      sgrna_long
    } else {
      gene_long
    }
    
    d = d[
      d$contrast == input$contrast &
        d$gene %in% focus_genes(),
      ,
      drop = FALSE
    ]
    
    validate(need(nrow(d) > 0, "No rows for this selection."))
    
    d
  })
  
  
  # Plot
  output$plot = renderPlot({
    
    d = shown_rows()
    
    if (identical(input$level, "gene")) {
      plot_genes_bars(d)
    } else {
      plot_sgrna_box(d, isTRUE(input$points))
    }
  })
  
  
  # Table
  output$table = renderTable({
    
    d = shown_rows()
    
    head(d[order(d$fdr, -abs(d$lfc)), ], 200)
    
  }, digits = 4, rownames = FALSE, striped = TRUE)
  
  
  # Download
  output$download = downloadHandler(
    
    filename = function() {
      paste0(
        "GSE302623_",
        input$level,
        "_",
        input$contrast,
        ".csv"
      )
    },
    
    content = function(file) {
      write.csv(shown_rows(), file, row.names = FALSE)
    }
  )
  
  
  # =========================
  # NEW: CONNECT TO AGNO AI
  # =========================
  
  AI_API_URL <- "https://crispr-screens-shinyapp-explorer-1.onrender.com"
  
  agent_response = eventReactive(input$ask_agent, {
    
    req(input$agent_question)
    
    tryCatch({
      
      response = httr2::request(
        paste0(AI_API_URL, "/ask")
      ) |>
        httr2::req_method("POST") |>
        httr2::req_body_json(
          list(question = input$agent_question)
        ) |>
        httr2::req_timeout(120) |>
        httr2::req_perform()
      
      result = httr2::resp_body_json(response)
      
      result$answer
      
    }, error = function(e) {
      
      paste(
        "Could not connect to the AI backend.",
        "Please check your deployed Python FastAPI server.",
        "Error:",
        conditionMessage(e)
      )
      
    })
    
  }, ignoreInit = TRUE)
  
  
  # Display AI response
  output$agent_answer = renderText({
    
    req(agent_response())
    
    agent_response()
    
  })
  
}



# Run application
shinyApp(ui, server)



