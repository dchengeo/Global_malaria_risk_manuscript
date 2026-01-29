pro Global_malaria_risk_calculate_T_ranges
  ; Define Input and Output Paths
  ; Note: Added 'mosaic/' to the path based on the example filename provided
  inpath_max = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/max/mosaic/'
  inpath_min = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/min/mosaic/'
  outpath    = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/rangeT/'

  ; Ensure output directory exists (Optional, but good practice)
  ; file_mkdir, outpath ; Uncomment if needed and permissions allow

  for year = 2001, 2024 do begin
    
    for month = 1, 12 do begin

      ; Construct the Monthly filenames
      ; Example: MaxTemp_1km_2001_01_Mosaic.tif
      strYear = string(year, format='(I4)')
      strMonth = string(month, format='(I2.2)')
      
      fname_max = 'MaxTemp_1km_' + strYear + '_' + strMonth + '_Mosaic.tif'
      fname_min = 'MinTemp_1km_' + strYear + '_' + strMonth + '_Mosaic.tif'

      maxFile = inpath_max + fname_max
      minFile = inpath_min + fname_min

      ; 1. Check if Input files exist
      if (file_test(maxFile) eq 1) and (file_test(minFile) eq 1) then begin
        
        print, "Found inputs for: ", year, "-", month

        ; --- Optimization: Check if all outputs for this month already exist ---
        ; (Skipped pre-check optimization to ensure dimensions are verified correctly first)
        
        print, "Reading Data..."
        catch, error_status
        if error_status ne 0 then begin
           print, "Error reading TIFFs for ", strYear, "_", strMonth, " skipping..."
           continue
        endif
        
        Tmax_stack = read_tiff(maxFile, GEOTIFF=geoRef)
        Tmin_stack = read_tiff(minFile)

        ; Get dimensions: 
        ; Standard Interleave: [Cols, Rows, Bands]
        ; Planar Interleave:   [Bands, Cols, Rows]
        dims = size(Tmax_stack, /DIMENSIONS)
        n_dims = size(Tmax_stack, /N_DIMENSIONS)
        
        ; Safety check: Ensure dimensions match between max and min
        dimsMin = size(Tmin_stack, /DIMENSIONS)
        if (dims[0] ne dimsMin[0]) or (dims[1] ne dimsMin[1]) then begin
            print, "Error: Dimensions of Max and Min files do not match for ", strYear, "_", strMonth
            continue
        endif

        ; --- Dynamic Dimension Detection ---
        n_days = 0
        slice_mode = 0 ; 0 = [Col, Row, Band], 1 = [Band, Col, Row]

        if n_dims eq 3 then begin
            ; Check if the 3rd dimension is the day count (Standard)
            if (dims[2] le 31) then begin
                n_days = dims[2]
                slice_mode = 0
            ; Check if the 1st dimension is the day count (Planar)
            endif else if (dims[0] le 31) then begin
                n_days = dims[0]
                slice_mode = 1
            endif else begin
                print, "Error: Could not identify 'Day' dimension (expecting <= 31). Dims: ", dims
                continue
            endelse
        endif else begin
            print, "Error: Unexpected number of dimensions (not 3D): ", n_dims
            continue
        endelse

        print, "Detected ", n_days, " days. Dimensions: ", dims

        ; Loop through each band (day)
        for d = 0, n_days - 1 do begin
          
          current_day = d + 1
          strDay = string(current_day, format='(I2.2)')
          
          outfile = outpath + strYear + '_' + strMonth + '_' + strDay + '_malariaT.tif'

          ; 2. Check if output already exists
          if (file_test(outfile) eq 1) then begin
             print, "Output exists, skipping day: ", strDay
             continue
          endif

          print, "Processing Day: ", strDay
          
          ; Extract the 2D array for the specific day based on detected mode
          if (slice_mode eq 0) then begin
             ; Standard: [Col, Row, Band]
             Tmax = Tmax_stack[*, *, d]
             Tmin = Tmin_stack[*, *, d]
          endif else begin
             ; Planar: [Band, Col, Row] - Use reform to ensure 2D output
             Tmax = reform(Tmax_stack[d, *, *])
             Tmin = reform(Tmin_stack[d, *, *])
          endelse

          ; Logic Calculation
          ; Create byte array of same x,y size
          ; Note: IDL logic operations on arrays return byte arrays (0 or 1)
          
          marginal = (Tmin LT 1700) OR (Tmax GT 4200)
          subopt   = ((Tmin GE 1700) AND (Tmin LT 2000)) OR ((Tmax LE 4200) AND (Tmax GT 3600))
          optimal  = (Tmin GE 2000) AND (Tmax LE 3600)
          
          ; Calculate result (using byte multiplication to save memory/casting)
          outdata = (marginal * 1b) + (subopt * 2b) + (optimal * 3b)
          
          ; Write output
          ; COMPRESSION=1 is LZW, which is lossless and standard
          write_tiff, outfile, outdata, GEOTIFF=geoRef, COMPRESSION=1
          
        endfor ; End Day Loop

        ; clean up memory
        Tmax_stack = 0
        Tmin_stack = 0

      endif else begin
        print, "Missing Input Files for: ", year, "-", month
      endelse

    endfor ; End Month Loop

  endfor ; End Year Loop

  print, "Processing Complete."

end