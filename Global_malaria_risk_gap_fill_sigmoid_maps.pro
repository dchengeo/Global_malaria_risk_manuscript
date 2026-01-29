pro Global_malaria_risk_gap_fill_sigmoid_maps

inpath='D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\'
outpath='D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\'
if file_test(outpath) eq 0 then file_mkdir, outpath

infile_ref='D:\lobodagp\dchen\Tony\Global_malaria_risk\GIS\Affected_countries_V3_1d.tif'
ref=read_tiff(infile_ref)
map=QUERY_TIFF(infile_ref, GEOTIFF=map_info)

vars = ['lc1',  'lc2',  'lc3',  'lc4',  'lc5',  'lc6',  'lc7',  'lc8',  'lc9',  'NDVI_Crop',  'NDVI_NF',  'NDVI_SG',  'NDVI_VEG', 'optPdays_annual',  'optT_annual',  'precip_cum_annual']
n_var=n_elements(vars)

for i=0, n_var-1 do begin
    var=vars[i]
    
    infile=strcompress(inpath+var+'_1deg_trend_sigmoid_V3.tif', /remove_all)
    indata=read_tiff(infile)
    
    outdata = (indata GE 0) * indata + ((indata LT 0) and (ref ne 0)) * 0.5 + ((indata LT 0) and (ref EQ 0)) * (-999.0)
    
    outfile=strcompress(outpath+var+'_1deg_trend_sigmoid_V3_gap_filled.tif', /remove_all)
    write_tiff, outfile, outdata, /float, GEOTIFF=map_info
    print, outfile+' is done!'

    progress_bar, i, 0, n_var-1
endfor

end