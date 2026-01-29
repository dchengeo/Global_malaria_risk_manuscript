pro Global_malaria_risk_calculate_malaria_econiche

  path = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\suitability\'
  
  lufile = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\suitability\LUexp_max.tif'
  ludata = read_tiff(lufile)
  
  data=fltarr(290, 110, 3)
  
  scenarios = ['min','max','owa']

  for s = 0, n_elements(scenarios)-1 do begin
    
    scene = scenarios[s]


    csfile = strcompress(path+'climSuit_'+scene+'.tif', /remove_all)
    csdata = read_tiff(csfile, GEOTIFF=ref)
  
  
    outdata = ((ludata GT 0.5)* ((csdata + ludata) - (csdata * ludata))) + ((ludata LE 0.5) * (csdata))
  
    data[*, *, s]=outdata
    outfile = strcompress(path+'malEconiche_'+scene+'.tif', /remove_all)
    write_tiff, outfile, outdata, GEOTIFF=ref, /FLOAT
  

  
  endfor ;s

sum=total(data, 3)
sum[where(ludata eq -999)]=-999
outfile = strcompress(path+'malEconiche_sum.tif', /remove_all)
write_tiff, outfile, sum, GEOTIFF=ref, /FLOAT
end