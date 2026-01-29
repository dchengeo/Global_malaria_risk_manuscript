pro Global_malaria_risk_identify_significant_slope

inpath='D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\'

infile_ref='D:\lobodagp\dchen\Tony\Global_malaria_risk\GIS\Affected_countries_V3_1d.tif'
ref=read_tiff(infile_ref)
map=QUERY_TIFF(infile_ref, GEOTIFF=map_info)

vars = ['lc1',  'lc2',  'lc3',  'lc4',  'lc5',  'lc6',  'lc7',  'lc8',  'lc9',  'NDVI_Crop',  'NDVI_NF',  'NDVI_SG',  'NDVI_VEG', 'optPdays_annual',  'optT_annual',  'precip_cum_annual']
n_var=n_elements(vars)

for i=0, n_var-1 do begin
    var=vars[i]
    
    infile=strcompress(inpath+'Trend_Sen_Slope_2001-2024_'+var+'_1deg.tif', /remove_all)
    slope=read_tiff(infile)
    
    infile_sig=strcompress(inpath+'Trend_Sen_Significance_2001-2024_'+var+'_1deg.tif', /remove_all)
    sig=read_tiff(infile_sig)
    
    outdata=slope*(sig lt 0.05 and ref ne 0)+(sig ge 0.05 or ref eq 0)*(-999)
    
    outfile=strcompress(inpath+'Trend_Sen_Slope_2001-2024_'+var+'_1deg_significant_only.tif', /remove_all)
    write_tiff, outfile, outdata, /float, GEOTIFF=map_info
    print, outfile+' is done!'

    progress_bar, i, 0, n_var-1
endfor

end