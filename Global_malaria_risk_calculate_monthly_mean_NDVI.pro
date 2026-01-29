pro Global_malaria_risk_calculate_monthly_mean_NDVI

  ; --- Configuration ---
  inpath  = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/NDVI/V2/1d/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/NDVI/V2/1d/monthly/'

  ; Create output directory if it doesn't exist
  if (file_test(outpath, /DIRECTORY) eq 0) then begin
    file_mkdir, outpath
    print, 'Created output directory: ', outpath
  endif

  ; Reference Grid (for dimensions and georeference)
  maskFile = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/GIS/1deg_grid.tif'
  M_mask = read_tiff(maskFile, GEOTIFF=ref)
  dims = size(M_mask, /dimensions)
  nX = dims[0] 
  nY = dims[1] 
  
  vars = ['VEG','NF','SG','Crop']
  
  for v = 0, n_elements(vars)-1 do begin
    
    var = vars[v]
  
    for year = 2001, 2024 do begin
      
      for month = 1, 12 do begin
        
        ; Initialize accumulators with dynamic dimensions
        tempdata = lonarr(nX, nY) ; Use long integer for accumulation to avoid overflow
        n = intarr(nX, nY)        ; Counter array (to handle missing pixels/days per pixel if needed)
        
        count_files = 0
        
        for day = 1, 31 do begin
          
          ; Construct filename matching the daily 1-degree output
          ; Format: YYYY_MM_DD_NDVI_VAR_1deg.tif
          fname = strcompress(string(year) + '_' + string(month, format='(i2.2)') + '_' + string(day, format='(i2.2)') + '_NDVI_' + var + '_1deg.tif', /remove_all)
          inFile = inpath + fname
          
          ; Check if file exists
          if (file_test(inFile)) then begin

            indata = read_tiff(inFile)
            
            ; Accumulate data
            ; Filter out 0 values (Invalid/No Data)
            ; Only pixels NOT equal to 0 contribute to the sum and count
            idx = where(indata NE 0, count_valid)
            
            if (count_valid gt 0) then begin
              tempdata[idx] = tempdata[idx] + indata[idx]
              n[idx] = n[idx] + 1
            endif

            count_files = count_files + 1
            
          endif ; inFile
          
        endfor ; day

        if (count_files gt 0) then begin
          print, 'Processing ', year, '-', month, ' (', var, ') - Found ', count_files, ' files'
          
          ; Calculate Average
          ; Avoid division by zero
          outdata = intarr(nX, nY)
          
          ; Only divide where we actually found valid data (n > 0)
          idx = where(n gt 0, count)
          if (count gt 0) then begin
             outdata[idx] = fix(float(tempdata[idx]) / float(n[idx]))
          endif
          
          ; Save Output
          ; Format: YYYY_MM_NDVI_VAR_1deg.tif
          outFile = strcompress(outpath + string(year) + '_' + string(month, format='(i2.2)') + '_NDVI_' + var + '_1deg.tif', /remove_all)
          write_tiff, outFile, outdata, GEOTIFF=ref, /SHORT, /SIGNED
        endif else begin
           print, 'No files found for ', year, '-', month, ' (', var, ')'
        endelse
  
      endfor; month
    endfor ;year
  endfor ; v

end