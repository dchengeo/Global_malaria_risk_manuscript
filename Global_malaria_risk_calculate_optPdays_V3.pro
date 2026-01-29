pro Global_malaria_risk_calculate_optPdays_V3

  inpath='/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/mosaic/1d/'
  outpath='/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/optPdays/'
  if file_test(outpath) eq 0 then file_mkdir, outpath

  for year=2001, 2024 do begin
      for month=1, 12 do begin
          for day=1, 31 do begin
              
              ; Construct current day filename
              infile=strcompress(inpath+string(year)+'_'+string(month, format='(i02)')+'_'+string(day, format='(i02)')+'_meanP_1deg.tif', /remove_all)
              
              ; Check if current day exists
              if file_test(infile) eq 0 then continue
              
              indata=read_tiff(infile)
              ref=QUERY_TIFF(infile, GEOTIFF=map_info)
              ns=(size(indata))[1]
              nl=(size(indata))[2]
              
              jd=julday(month, day, year)
              
              ; --- REMOVED FILTER ---
              ; The line "if jd le 2452284 then continue" has been removed
              ; to allow processing of all dates from 2001 onwards.
              
              jd1=jd-9
              jd2=jd-1
              
              ; Initialize 10-day stack (0-8 are previous days, 9 is current)
              temp=ulonarr(ns, nl, 10)
              
              ; Loop through the previous 9 days
              for d=jd1, jd2 do begin
                  CALDAT, d, x, y, z
                  
                  infileSearch=strcompress(inpath+string(z)+'_'+string(x, format='(i02)')+'_'+string(y, format='(i02)')+'_meanP_1deg.tif', /remove_all)
                  
                  ; SAFETY CHECK: Check if the previous day's file exists
                  ; This prevents crashing at the start of 2001 when looking for Dec 2000 data
                  if file_test(infileSearch) then begin
                      indataSearch=read_tiff(infileSearch)
                      temp[*, *, d-jd1]=indataSearch
                  endif
                  ; If file doesn't exist, it remains 0 (from ulonarr initialization)
                  
              endfor
              
              ; Add current day to the stack
              temp[*, *, 9]=indata
              
              ; Calculate sum of the 10-day window
              t=total(temp, 3, /PRESERVE_TYPE)
              
              ; Logic: Total rain > 0 AND Current rain < 50
              outdata=t gt 0 and indata lt 50
              
              outfile=strcompress(outpath+string(year)+'_'+string(month, format='(i02)')+'_'+string(day, format='(i02)')+'_optP.tif', /remove_all)
              write_tiff, outfile, outdata, /short, GEOTIFF=map_info
              print, outfile+' is done!'
          endfor
      endfor
  endfor

end