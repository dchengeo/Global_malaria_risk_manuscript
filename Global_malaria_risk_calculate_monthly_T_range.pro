pro Global_malaria_risk_calculate_monthly_T_range

  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/rangeT/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/rangeT/monthly/'

  ; Create output directory if it does not exist
  if ~file_test(outpath, /DIRECTORY) then file_mkdir, outpath

  ; Use the first file of the series as the mask/reference for Dimensions and GeoTags
  maskFile = inpath + '2001_01_01_malariaT.tif'
  
  print, "Reading Reference: ", maskFile
  ; Read to get georeference and dimensions dynamically
  dummy = read_tiff(maskFile, GEOTIFF=ref)
  dims = size(dummy, /DIMENSIONS)
  nx = dims[0] ; Should be 32135
  ny = dims[1] ; Should be 12093
  dummy = 0 ; clear memory
  
  print, "Grid Dimensions detected: ", nx, " x ", ny

  for year = 2001, 2024 do begin
    for month = 1, 12 do begin
      
      ; Define output filename
      outfile = outpath + strcompress(string(year)+'_'+string(month, format='(i2.2)')+'_optTdays.tif', /remove_all)
      
      ; Check if output exists to avoid re-processing
      if file_test(outfile) then begin
        print, "Output exists, skipping: ", outfile
        continue
      endif

      print, "Processing", year, '  ' ,month    
      
      ; Initialize monthly accumulator (Byte array is sufficient for max 31 days)
      outdata = bytarr(nx, ny)
      
      for day = 1, 31 do begin
        
        fname = strcompress(string(year)+'_'+string(month, format='(i2.2)')+'_'+string(day, format='(i2.2)')+'_malariaT.tif', /remove_all)
        inFile = inpath + fname

        if file_test(inFile) then begin
          indata = read_tiff(inFile)
          
          ; Accumulate optimal days:
          ; (indata EQ 3) returns 1 where True, 0 where False.
          outdata = outdata + (indata EQ 3)
        endif 
        
      endfor ;day
      
      ; Write output with LZW Compression (COMPRESSION=1)
      write_tiff, outfile, outdata, GEOTIFF=ref, COMPRESSION=1
      print, outfile+' is done!'
    endfor ;month
  endfor ;year

end