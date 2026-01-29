pro Global_malaria_risk_calculate_yearly_T_range

  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/rangeT/monthly/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/rangeT/monthly/yearly/'

  ; Ensure output directory exists
  if ~file_test(outpath, /DIRECTORY) then file_mkdir, outpath

  ; Use a 2001 file as reference for dimensions and GeoTags
  maskFile = inpath + '2001_01_optTdays.tif'
  
  ; Fallback if exact file doesn't exist, search for any tif
  if ~file_test(maskFile) then begin
      files = file_search(inpath + '*.tif', count=cnt)
      if cnt gt 0 then maskFile = files[0]
  endif

  print, "Reading Reference: ", maskFile
  M_mask = read_tiff(maskFile, GEOTIFF=ref)
  dims = size(M_mask, /DIMENSIONS)
  nx = dims[0]
  ny = dims[1]
  
  print, "Grid Dimensions: ", nx, " x ", ny
  M_mask = 0 ; Free memory

  for year = 2001, 2024 do begin
    
    strYear = string(year, format='(I4)')
    outfile = outpath + strYear + '_optTdays.tif'

    ; Check if output exists
    if file_test(outfile) then begin
        print, "Output exists, skipping: ", outfile
        continue
    endif
    
    print, "Processing", year
    outdata = intarr(nx, ny)
    
    for month = 1, 12 do begin
        
        strMonth = string(month, format='(I2.2)')
        
        ; Construct filename directly for speed, verify with file_test
        fname = strYear + '_' + strMonth + '_optTdays.tif'
        inFile = inpath + fname

        if file_test(inFile) then begin
          indata = read_tiff(inFile)
          outdata = outdata + FIX(indata)
          indata = 0 ; Free memory
        endif else begin
          print, "Warning: Missing input file ", fname
        endelse

    endfor ;month
    
    ; Save Annual Total
    write_tiff, outfile, outdata, GEOTIFF=ref, /SHORT, COMPRESSION=1

  endfor ;year

end