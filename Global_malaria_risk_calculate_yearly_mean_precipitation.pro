pro Global_malaria_risk_calculate_yearly_mean_precipitation

  ; --- Configuration ---
  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/mosaic/1d/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/mosaic/1d/yearly/'

  ; Create output directory if it doesn't exist
  if ~file_test(outpath, /DIRECTORY) then file_mkdir, outpath

  ; --- Dimensions & Reference ---
  ; Read a sample file to establish grid dimensions and GeoTIFF tags
  sampleFile = inpath + '2001_01_01_meanP_1deg.tif'
  
  ; Fallback search if specific sample doesn't exist
  if ~file_test(sampleFile) then begin
    files = file_search(inpath + '*_meanP_1deg.tif', count=cnt)
    if cnt gt 0 then sampleFile = files[0] else begin
        message, "Error: No input files found in ", inpath
    endelse
  endif

  print, "Reading Reference info from: ", sampleFile
  dummy = read_tiff(sampleFile, GEOTIFF=ref)
  dims = size(dummy, /DIMENSIONS)
  nx = dims[0]
  ny = dims[1]
  print, "Grid Dimensions: ", nx, " x ", ny
  dummy = 0 ; free memory

  ; --- Main Processing Loop ---
  for year = 2001, 2024 do begin
    
    strYear = string(year, format='(I4)')
    outfile = outpath + strYear + '_precip_cum_1deg.tif'

    ; Check if Output Exists
    if file_test(outfile) then begin
      print, "Output exists, skipping: ", outfile
      continue
    endif

    print, "Processing Year: ", strYear
    
    ; Initialize Accumulator Array (Float to avoid overflow during summation)
    cum_precip = fltarr(nx, ny)
    
    ; Iterate through all possible days
    for month = 1, 12 do begin
      strMonth = string(month, format='(I2.2)')
      
      for day = 1, 31 do begin
        strDay = string(day, format='(I2.2)')
        
        ; Construct Daily Filename
        fname = strYear + '_' + strMonth + '_' + strDay + '_meanP_1deg.tif'
        inFile = inpath + fname

        if file_test(inFile) then begin
           ; Read daily data
           day_p = read_tiff(inFile)
           
           ; Accumulate
           cum_precip = cum_precip + day_p
        endif 
        ; Implicitly skips missing files (e.g., Feb 30th) without error

      endfor ; day
    endfor ; month

    ; Save Yearly Cumulative Output
    ; Using /FLOAT to preserve the summed values
    write_tiff, outfile, cum_precip, GEOTIFF=ref, /FLOAT, COMPRESSION=1
    print, "Saved: ", outfile

  endfor ; year

  print, "Processing Complete."

END