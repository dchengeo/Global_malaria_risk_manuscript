pro Global_malaria_risk_analyze_sigmoid_distribution

inpath='D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\'
outpath=inpath
if file_test(outpath) eq 0 then file_mkdir, outpath

vars = ['NDVI_VEG', 'optPdays_annual',  'optT_annual']
n_var=n_elements(vars)

for i=0, n_var-1 do begin
    var=vars[i]
    
    infile=strcompress(inpath+var+'_1deg_trend_sigmoid_V3_gap_filled.tif', /remove_all)
    map=QUERY_TIFF(infile, GEOTIFF=map_info)

    indata=read_tiff(infile)
    data_mask = (indata GE 0) and (indata LE 1.0)
    mask75 = (indata GE 0.75) and (indata LE 1.0)
    mask25 = (indata GE 0) and (indata LE 0.25)
    masked_data = indata(where(indata GE 0))

    outfile75 = strcompress(outpath+var+'_annual_75_mask.tif', /remove_all)
    write_tiff, outfile75, mask75, /float, GEOTIFF=map_info
    
    outfile25 = strcompress(outpath+var+'_annual_25_mask.tif', /remove_all)
    write_tiff, outfile25, mask25, /float, GEOTIFF=map_info
  
    print, outfile25+' is done!'

    progress_bar, i, 0, n_var-1
endfor

end