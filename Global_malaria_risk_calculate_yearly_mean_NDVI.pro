pro Global_malaria_risk_calculate_yearly_mean_NDVI

  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/NDVI/V2/1d/monthly/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/NDVI/V2/1d/monthly/yearly/'

  ; Check and create output directory
  if (file_test(outpath, /DIRECTORY) eq 0) then begin
    file_mkdir, outpath
    print, 'Created output directory: ', outpath
  endif

  maskFile = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/GIS/1deg_grid.tif'
  M_mask = read_tiff(maskFile, GEOTIFF=ref)
  dims = size(M_mask, /dimensions)
  nX = dims[0]
  nY = dims[1]

  vars = ['VEG','NF','SG','Crop']

  for v = 0, n_elements(vars)-1 do begin

    var = vars[v]

    for year = 2001, 2024 do begin

       outdata = intarr(nX, nY)
       tempdata = lonarr(nX, nY) ; Long integer accumulator
       valid_months = intarr(nX, nY) ; Counter for valid months

      for month = 1, 12 do begin

          inFile = file_search(strcompress(inpath+string(year)+'_'+string(month, format='(i2.2)')+'_NDVI_'+var+'_1deg.tif', /remove_all))

          if inFile NE '' then begin

            indata = read_tiff(inFile)
            
            ; Find pixels where data is NOT 0 (Valid)
            idx = where(indata NE 0, count)
            
            if (count GT 0) then begin
               ; Accumulate only valid pixels
               tempdata[idx] = tempdata[idx] + long(indata[idx])
               ; Increment counter for these pixels
               valid_months[idx] = valid_months[idx] + 1
            endif

          endif ; inFile

      endfor; month
      
      ; Calculate Mean
      ; Only perform division where we have at least 1 valid month
      idx = where(valid_months GT 0, count)
      
      if (count GT 0) then begin
         outdata[idx] = fix(float(tempdata[idx]) / float(valid_months[idx]))
      endif
      
      outFile = strcompress(outpath+string(year)+'_NDVI_'+var+'_1deg.tif', /remove_all)
      write_tiff, outFile, outdata, GEOTIFF=ref, /SHORT, /SIGNED
      
    endfor ;year
  endfor ; v

end