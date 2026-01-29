pro Global_malaria_risk_calculate_sigmoid_V3

;the a values are from H:\Other computers\Dropbox\Tables\Global_malaria_risk\a_slope_v3.csv
inpath='D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\'
outpath='D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\'
if file_test(outpath) eq 0 then file_mkdir, outpath

infile_ref='D:\lobodagp\dchen\Tony\Global_malaria_risk\GIS\Affected_countries_V3_1d.tif'
ref=read_tiff(infile_ref)
map=QUERY_TIFF(infile_ref, GEOTIFF=map_info)

vars = ['lc1',  'lc2',  'lc3',  'lc4',  'lc5',  'lc6',  'lc7',  'lc8',  'lc9',  'NDVI_Crop',  'NDVI_NF',  'NDVI_SG',  'NDVI_VEG', 'optPdays_annual',  'optT_annual',  'precip_cum_annual']
alist=[1.531707,  1.531707, 1.531707, 4.59512,  2.29756,  4.59512,  4.59512,  1.14878,  4.59512,  0.012156, 0.013475, 0.013054, 0.014271, 0.765853, 0.417738, 0.059677]
n_var=n_elements(vars)

outdata=strarr(8, n_var)

for i=0, n_var-1 do begin
  var=vars[i]

  infile=strcompress(inpath+'Trend_Sen_Slope_2001-2024_'+var+'_1deg.tif', /remove_all)
  slope=read_tiff(infile)

  a=alist[i]
  sig=1/(1+exp((-a)*slope))
  sig[where(slope eq 0 or ref eq 0)]=-999
  
  outfile=strcompress(outpath+var+'_1deg_trend_sigmoid_V3.tif', /remove_all)
  write_tiff, outfile, sig, /float, GEOTIFF=map_info
  print, outfile+' is done!'
  
  progress_bar, i, 0, n_var-1
endfor


end