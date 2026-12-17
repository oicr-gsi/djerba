#! /usr/bin/env Rscript

library(dplyr)
library(ggplot2)
library(optparse)
library(scales)


option_list = list(
  make_option(c("-w", "--work"), type="character", default=NULL, help="Input report directory path", metavar="character"),
  make_option(c("-d", "--data"), type="character", default=NULL, help="Data directory path", metavar="character"),
  make_option(c("-m", "--marker"), type="character", default=NULL, help="msi", metavar="character"),
  make_option(c("-c", "--code"), type="character", default=NULL, help="TCGA code", metavar="character"),
  make_option(c("-t", "--tmb"), type="numeric", default=NULL, help="TMB per Mb", metavar="numeric"),
  make_option(c("--threshold"), type="numeric", default=NULL, help="TMB-H threshold", metavar="numeric")
)

# get options
opt_parser <- OptionParser(option_list=option_list, add_help_option=FALSE)
opt <- parse_args(opt_parser)
biomarker <- opt$marker
sampleTMB <- opt$tmb
sample_tcga <- opt$code
work_dir <- opt$work
data_dir <- opt$data # only needed for TMB
tmb_threshold <- opt$threshold

if(biomarker=="tmb"){
  
  external_tmb_file <- paste(data_dir, 'tmbcomp-externaldata.txt', sep='/')
  external_tmb_data <- read.delim(external_tmb_file, header = TRUE, stringsAsFactors = F)
  tcga_tmb_file <- paste(data_dir, 'tmbcomp-tcga.txt', sep='/')
  tcga_tmb_data <- read.delim(tcga_tmb_file, header = TRUE, stringsAsFactors = F)
  
  # tcga_code may be several merged codes joined by '|'
  codes <- unlist(strsplit(sample_tcga, "\\|"))
  tcga_label <- paste(toupper(codes), collapse="/")
  #subset external data to cancer type
  external_tmb_data_type <- external_tmb_data %>% filter(CANCER.TYPE %in% codes)
  #subset tcga data to cancer type
  tcga_tmb_data_type <- tcga_tmb_data %>% filter(CANCER.TYPE %in% codes)
  
  
  # the external data covers one cancer type, so it does not apply to merged codes
  if (length(codes) == 1 && nrow(external_tmb_data_type) > 0){
    median_tmb <- median(external_tmb_data_type$tmb)
    cohort_label <- paste(tcga_label ,"Cohort")
  }
  else if (all(codes %in% tcga_tmb_data$CANCER.TYPE)){
    median_tmb <- median(tcga_tmb_data_type$tmb)
    cohort_label <- paste("TCGA",tcga_label,"Cohort")
  }
  else{
    median_tmb <- median(tcga_tmb_data$tmb)
    cohort_label <- "All TCGA "
}
  
  tmb_path <- paste(work_dir, 'tmb.svg', sep='/')
  tmb_axis_max <- max(sampleTMB*1.15, tmb_threshold + 5) # some buffer around the rightmost value 

  svg(tmb_path, width = 8, height = 1.6, bg = "transparent")
  print(
  ggplot(tcga_tmb_data) + 
    {
      if (length(codes) == 1 && nrow(external_tmb_data_type) > 0)
        geom_boxplot(data = external_tmb_data_type, aes(x=0,y=tmb,color="Cohort"),width = 0.1, outlier.shape = NA) 
        
      else if (all(codes %in% tcga_tmb_data$CANCER.TYPE))
        geom_boxplot(data = tcga_tmb_data_type, aes(x=0,y=tmb,color="Cohort"), width = 0.1, outlier.shape = NA) 
      else
        geom_boxplot(aes(x=0,y=tmb,color="All TCGA"),width = 0.1, outlier.shape = NA) 
    } +

    annotate(geom="segment", x = -0.1, xend=0.1, y=tmb_threshold, yend=tmb_threshold, colour = "gray") +
    
    annotate(geom="text", y = tmb_threshold / 2, x=0, color="gray30", label="TMB-L", vjust=-4.5, size=4) +
    annotate(geom="text", y = (tmb_threshold + tmb_axis_max)/2, x=0, color="gray30", label="TMB-H", vjust=-4.5, size=4) +
    
    annotate(geom="text", y = median_tmb, x=0,color="black", label=cohort_label, vjust = -2,   hjust=0.25, size=4) +
    annotate(geom="text", y = sampleTMB, x=0,color="red", label="This Sample", vjust = 2.7, hjust=0.4,  size=4) +
   
    annotate(geom="point",y = sampleTMB, x=0,color="red",shape=1, size=8) +
    annotate(geom="point",y = sampleTMB, x=0,color="red",shape=20, size=3) +
    
    labs(x="",y="coding mutations per Mb",color="",title="",shape="",size="") +
    scale_color_manual( values= c( "gray30", "red") ) +
    scale_shape_manual(values=c(16,1)) +
    theme_classic() +
    guides(shape="none",size="none",color="none") + 
    
    scale_y_continuous(limits = c(0, tmb_axis_max),breaks = function(x) sort(unique(c(scales::breaks_pretty()(x), tmb_threshold)))) + # explicitly labels the x=13 threshold
    
    coord_flip(clip = "off") +
    theme(
      axis.line.y = element_blank(),
      panel.grid = element_blank(), 
      text = element_text(size = 16, family = "TT Arial"),
      legend.title=element_blank(),
      plot.margin = unit(c(t=0, r=6, b=0, l=-20), "points"),
      axis.title.y=element_blank(),
      axis.text.y=element_blank(),
      axis.ticks.y=element_blank(),
      line = element_blank(),
      panel.background = element_rect(fill = "transparent", colour = NA),
      plot.background = element_rect(fill="transparent",color=NA)
      
    )
  )
  dev.off()

}
