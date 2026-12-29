
# Shinyapp-explorer

Interactive Shiny app for exploring gene- and sgRNA-level results from the GSE302623 in vivo CRISPR screen in mouse KPC tumors.

## Open the app

[Launch the deployed Shiny app](https://01a2c0c5-f2ee-0a9c-b8b0-a76cc68e3280.share.connect.posit.cloud).

## Run locally

1. Install R and the required packages:

   ```r
   install.packages(c("shiny", "ggplot2"))
2. To deploy run in R
rsconnect::deployApp("my app")
