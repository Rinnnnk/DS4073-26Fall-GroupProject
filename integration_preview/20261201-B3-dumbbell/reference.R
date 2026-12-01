suppressPackageStartupMessages({library(data.table); library(sf)})
sf_proj_search_paths(Sys.getenv('NYC_PROJ_DIR'))
# Independently reconstruct the two months from individual raw requests.
raw <- rbindlist(lapply(8:9, function(m) {
  x <- fread(sprintf('raw-events/noise-2024-%02d.csv',m),colClasses=c(unique_key='character',created_date='character'))
  x[,month:=m]; x
}))
stopifnot(!anyDuplicated(raw$unique_key))
tracts <- fread('data/tracts.csv',colClasses=c(GEOID='character'))
shapes <- st_make_valid(st_transform(st_read('source/tracts.geojson',quiet=TRUE),2263))
xy <- unique(raw[is.finite(longitude)&is.finite(latitude)&longitude>=-74.35&longitude<=-73.65&latitude>=40.47&latitude<=40.97,.(longitude,latitude)])
hit <- st_within(st_transform(st_as_sf(xy,coords=c('longitude','latitude'),crs=4326),2263),shapes)
xy[,GEOID:=vapply(hit,function(ids)if(length(ids)==1L)as.character(shapes$geoid[ids]) else NA_character_,character(1))]
raw[xy,GEOID:=i.GEOID,on=.(longitude,latitude)]
raw[tracts,mapped_borough:=i.borough,on='GEOID']
raw[,borough:=fcoalesce(mapped_borough,fcase(borough=='BRONX','Bronx',borough=='BROOKLYN','Brooklyn',borough=='MANHATTAN','Manhattan',borough=='QUEENS','Queens',borough=='STATEN ISLAND','Staten Island',default=NA_character_))]
raw[,late:=as.integer(substr(created_date,12,13)) %in% c(0:5,22:23)]
borough_order_ref <- c('Bronx','Brooklyn','Manhattan','Queens','Staten Island')
reference <- lapply(c(full=FALSE,excluded=TRUE),function(exclude){
 x<-raw[borough %in% borough_order_ref & (!exclude | is.na(GEOID) | GEOID!='36005042000'),.(calls=.N,night=sum(late)),by=.(borough,month)]
 x[,`:=`(days=ifelse(month==8,31,30),share=night/calls)]
 x[,daily:=night/days]
 x[order(match(borough,borough_order_ref),month)]
})
jsonlite::write_json(reference,'integration_preview/20261201-B3-dumbbell/reference.json',auto_unbox=TRUE,pretty=TRUE,digits=15)
print(reference)
