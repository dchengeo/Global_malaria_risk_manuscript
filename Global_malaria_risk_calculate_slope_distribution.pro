pro Global_malaria_risk_calculate_slope_distribution

inpath='D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\'

infile_ref='D:\lobodagp\dchen\Tony\Global_malaria_risk\GIS\Affected_countries_V3_1d.tif'
ref=read_tiff(infile_ref)

vars = ['lc1',  'lc2',  'lc3',  'lc4',  'lc5',  'lc6',  'lc7',  'lc8',  'lc9',  'NDVI_Crop',  'NDVI_NF',  'NDVI_SG',  'NDVI_VEG', 'optPdays_annual',  'optT_annual',  'precip_cum_annual']
n_var=n_elements(vars)

outdata=strarr(8, n_var)

for i=0, n_var-1 do begin
    var=vars[i]
    
    infile=strcompress(inpath+'Trend_Sen_Slope_2001-2024_'+var+'_1deg.tif', /remove_all)
    slope=read_tiff(infile)
    
    infile_sig=strcompress(inpath+'Trend_Sen_Significance_2001-2024_'+var+'_1deg.tif', /remove_all)
    sig=read_tiff(infile_sig)
    
    
    index=where(slope ne 0 and ref ne 0 and sig lt 0.05, c_valid)
    if c_valid eq 0 then continue
    
    data=slope[index]
    
    outdata[0, i]=var
    outdata[1, i]=min(data)
    outdata[2, i]=(percentiles(data, CONFLIMIT=0.9))[0]
    outdata[3, i]=(percentiles(data, CONFLIMIT=0.8))[0]
    outdata[4, i]=median(data)
    outdata[5, i]=(percentiles(data, CONFLIMIT=0.8))[1]
    outdata[6, i]=(percentiles(data, CONFLIMIT=0.9))[1]
    outdata[7, i]=max(data)    
        
    progress_bar, i, 0, n_var-1
endfor

outfile='H:\Other computers\Dropbox\Tables\Global_malaria_risk\slope_distribution_V3.csv'
write_csv, outfile, outdata, header=['Name',  'Min',  '0.05', '0.1',  'Median', '0.9',  '0.95', 'Max']
print, outfile+ ' is done!'
end