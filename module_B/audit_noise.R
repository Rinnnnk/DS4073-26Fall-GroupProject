# From repository root: Rscript module_B/audit_noise.R
# Reassign unique event coordinates using the original, unsimplified tract boundaries.
suppressPackageStartupMessages({library(data.table); library(sf)})
projection_data <- Sys.getenv('NYC_PROJ_DIR')
if (nzchar(projection_data)) sf_proj_search_paths(projection_data)
tracts <- fread('data/tracts.csv', colClasses=c(GEOID='character'))
shapes <- st_make_valid(st_transform(st_read('source/tracts.geojson',quiet=TRUE),2263))
noise <- rbindlist(lapply(1:12,function(month) {
  t <- fread(sprintf('raw-events/noise-2024-%02d.csv',month),colClasses=c(unique_key='character',created_date='character'))
  t[,month:=month]
}))
stopifnot(nrow(noise)==753278L,!anyDuplicated(noise$unique_key))
xy <- unique(noise[is.finite(longitude)&is.finite(latitude)&longitude>=-74.35&longitude<=-73.65&latitude>=40.47&latitude<=40.97,.(longitude,latitude)])
hit <- st_within(st_transform(st_as_sf(xy,coords=c('longitude','latitude'),crs=4326),2263),shapes)
xy[,GEOID:=vapply(hit,function(i)if(length(i)==1L)as.character(shapes$geoid[i]) else NA_character_,character(1))]
noise[xy,GEOID:=i.GEOID,on=.(longitude,latitude)]
noise[,hour:=as.integer(substr(created_date,12,13))]
noise[,late:=hour>=22L|hour<6L]
noise[,type:=fcase(complaint_type=='Noise - Residential','Residential',complaint_type=='Noise - Street/Sidewalk','Street/sidewalk',complaint_type=='Noise - Commercial','Commercial',complaint_type=='Noise - Vehicle','Vehicle',default='Other noise')]
noise[tracts,mapped_borough:=i.borough,on='GEOID']
noise[,time_borough:=fcoalesce(mapped_borough, fcase(borough=='BRONX','Bronx',borough=='BROOKLYN','Brooklyn',borough=='MANHATTAN','Manhattan',borough=='QUEENS','Queens',borough=='STATEN ISLAND','Staten Island',default=NA_character_))]
counts <- noise[!is.na(GEOID),.(noise_count=.N,night_count=sum(late)),by=GEOID]
check <- merge(counts,tracts[,.(GEOID,noise_count,night_count)],by='GEOID')
stopifnot(sum(counts$noise_count)==749472L,all(check$noise_count.x==check$noise_count.y),all(check$night_count.x==check$night_count.y))
monthly <- noise[,.(calls=.N,night=sum(late)),by=.(GEOID,borough=time_borough,month,type)]
fwrite(monthly,'data/noise-tract-month-type.csv')
hotspot <- noise[GEOID=='36005042000']
coordinate_counts <- hotspot[, .N,by=.(longitude,latitude)][order(-N)]
daily_counts <- hotspot[, .N,by=.(date=substr(created_date,1,10))][order(-N)]
audit <- data.table(metric=c('all_reports','late_night_reports','unique_ids','distinct_coordinates','distinct_dates','largest_coordinate_count','largest_day_count'),
 value=c(nrow(hotspot),sum(hotspot$late),uniqueN(hotspot$unique_key),nrow(coordinate_counts),nrow(daily_counts),coordinate_counts$N[1],daily_counts$N[1]))
fwrite(audit,'data/noise-hotspot-record-audit.csv')
print(audit)
print(hotspot[,.(calls=.N,night=sum(late)),by=month][order(month)])
print(hotspot[,.(calls=.N,night=sum(late)),by=type])
print(coordinate_counts[1:5]); print(daily_counts[1:5])
for(exclude in c(FALSE,TRUE)) {
 x<-monthly[!exclude | is.na(GEOID) | GEOID!='36005042000']
 m<-x[,.(calls=sum(calls),night=sum(night)),by=month]
 days<-as.integer(diff(seq(as.Date('2024-01-01'),as.Date('2025-01-01'),by='month')))
 m[,`:=`(daily=calls/days[month],night_daily=night/days[month],share=night/calls)]
 print(list(exclude_hotspot=exclude,peak=m[which.max(daily),month],comparison=m[month%in%8:9][order(month)]))
}
