PRO Global_malaria_risk_resample_precipitation_to_1d
  
  ; --- Configuration ---
  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/mosaic/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/mosaic/1d/'
  
  ; Output variable suffix (Updated to 'meanP' for Average)
  out_var_name = 'meanP'

  ; Create output directory if it doesn't exist
  if (file_test(outpath, /DIRECTORY) eq 0) then begin
    file_mkdir, outpath
    print, 'Created output directory: ', outpath
  endif

  ; --- Reference Grid (Target 1-degree Grid) ---
  maskFile = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/GIS/1deg_grid.tif'
  print, "Reading Mask: ", maskFile
  
  ; Read mask to get output dimensions and reference tags for writing
  M_mask = read_tiff(maskFile, GEOTIFF=ref)
  dims = size(M_mask, /dimensions)
  nCols_out = dims[0] ; Expected: 290
  nRows_out = dims[1] ; Expected: 110
  print, "Output Grid Dimensions: ", nCols_out, "x", nRows_out

  ; Define Target Grid Coordinates (Matching NDVI Script)
  Grid_UL_X = -119.0D
  Grid_UL_Y = 54.0D
  Grid_Res  = 1.0D

  ; --- Main Processing Loop ---
  for year = 2001, 2024 do begin
    for month = 1, 12 do begin

      strYear = string(year, format='(I4)')
      strMonth = string(month, format='(I2.2)')

      ; Construct Input Filename
      fname = 'Precip_V2_' + strYear + '_' + strMonth + '_Mosaic.tif'
      inFile = inpath + fname

      ; Check if Input Exists
      if (file_test(inFile)) then begin

        ; --- HPC LOCK CHECK ---
        lockFile = outpath + 'processing_' + strYear + '_' + strMonth + '.lock'
        if file_test(lockFile) then continue

        ; --- OPTIMIZATION: Check if outputs exist BEFORE reading input ---
        is_valid_tiff = query_tiff(inFile, tiff_info)
        should_skip_read = 0
        
        if is_valid_tiff then begin
            n_expected_days = tiff_info.channels
            if (n_expected_days eq 1) and (tiff_info.num_images gt 1) then n_expected_days = tiff_info.num_images
            
            missing_found = 0
            for dCheck = 1, n_expected_days do begin
                strDayCheck = string(dCheck, format='(i2.2)')
                outfileCheck = outpath + strYear + '_' + strMonth + '_' + strDayCheck + '_' + out_var_name + '_1deg.tif'
                if ~file_test(outfileCheck) then begin
                    missing_found = 1
                    break
                endif
            endfor

            if (missing_found EQ 0) then begin
                print, "All ", n_expected_days, " outputs exist for ", strYear, "-", strMonth, ". Skipping read."
                should_skip_read = 1
            endif
        endif
        
        if should_skip_read then continue
        ; ---------------------------------------------------------------

        ; --- CLAIM LOCK ---
        if file_test(lockFile) then continue
        openw, lun, lockFile, /GET_LUN
        printf, lun, "Processing started on " + systime()
        free_lun, lun
        ; ------------------

        print, 'Processing: ', fname
        
        ; Read the monthly stack AND GeoTIFF tags (in_tags)
        catch, error_status
        if error_status ne 0 then begin 
            print, "Error reading file: ", inFile
            if file_test(lockFile) then file_delete, lockFile
            catch, /CANCEL
            continue 
        endif

        ; Read data and capture input metadata tags
        indata_stack = read_tiff(inFile, GEOTIFF=in_tags)
        catch, /CANCEL

        ; --- PARSE INPUT GEOTIFF METADATA ---
        ; We extract the Top Left X/Y and Resolution directly from the file
        ; This fixes the misalignment caused by hardcoded pixel counting
        In_UL_X  = in_tags.ModelTiepointTag[3]
        In_UL_Y  = in_tags.ModelTiepointTag[4]
        In_Res_X = in_tags.ModelPixelScaleTag[0]
        In_Res_Y = -in_tags.ModelPixelScaleTag[1] ; Standard GeoTIFF Y-scale is positive, but Y decreases (negative delta)

        ; --- Determine Dimensions and Interleave ---
        dims_stack = size(indata_stack, /DIMENSIONS)
        n_dims = size(indata_stack, /N_DIMENSIONS)
        
        n_days = 0
        slice_mode = 0 ; 0 = [Col, Row, Band], 1 = [Band, Col, Row]

        if n_dims eq 3 then begin
            if (dims_stack[2] le 32) then begin
                n_days = dims_stack[2]
                in_w = dims_stack[0] ; Width
                in_h = dims_stack[1] ; Height
                slice_mode = 0
            endif else if (dims_stack[0] le 32) then begin
                n_days = dims_stack[0]
                in_w = dims_stack[1]
                in_h = dims_stack[2]
                slice_mode = 1
            endif
        endif else if n_dims eq 2 then begin
             n_days = 1
             in_w = dims_stack[0]
             in_h = dims_stack[1]
        endif

        if n_days eq 0 then begin
            print, "Error: Could not determine bands for ", fname
            if file_test(lockFile) then file_delete, lockFile
            continue
        endif

        ; --- Loop through each Band (Day) ---
        for d = 0, n_days - 1 do begin
          
          day = d + 1
          strDay = string(day, format='(i2.2)')
          
          outfile = outpath + strYear + '_' + strMonth + '_' + strDay + '_' + out_var_name + '_1deg.tif'

          if (file_test(outfile)) then begin
             continue
          endif

          ; Extract Daily Slice
          if n_dims eq 2 then begin
              indata = indata_stack
          endif else if slice_mode eq 0 then begin
              indata = indata_stack[*, *, d]
          endif else begin
              indata = reform(indata_stack[d, *, *])
          endelse

          ; Initialize Output Array - FLOAT to preserve precision
          outdata = fltarr(nCols_out, nRows_out)

          ; --- NEW RESAMPLING LOGIC (Coordinate Based) ---
          ; Loop Output Grid (Longitude/Columns)
          for i = 0, nCols_out - 1 do begin
            
            ; Calculate Longitude bounds for this 1-degree cell
            Cell_Left_Lon = Grid_UL_X + (double(i) * Grid_Res)
            Cell_Right_Lon = Cell_Left_Lon + Grid_Res

            ; Map to Input Pixel Coordinates
            Col_Start_Float = (Cell_Left_Lon - In_UL_X) / In_Res_X
            Col_End_Float   = (Cell_Right_Lon - In_UL_X) / In_Res_X

            Col_Start = floor(Col_Start_Float)
            Col_End   = floor(Col_End_Float) - 1

            ; Bounds Check (X)
            if (Col_End lt 0) or (Col_Start ge in_w) then continue
            Col_Start_Clamp = Col_Start > 0
            Col_End_Clamp   = Col_End < (in_w - 1)
            
            ; Verify valid range
            if (Col_Start_Clamp gt Col_End_Clamp) then continue

            ; Loop Output Grid (Latitude/Rows)
            for j = 0, nRows_out - 1 do begin
              
              ; Calculate Latitude bounds
              Cell_Top_Lat    = Grid_UL_Y - (double(j) * Grid_Res)
              Cell_Bottom_Lat = Cell_Top_Lat - Grid_Res

              ; Map to Input Pixel Coordinates
              Row_Start_Float = (Cell_Top_Lat - In_UL_Y) / In_Res_Y
              Row_End_Float   = (Cell_Bottom_Lat - In_UL_Y) / In_Res_Y

              Row_Start = floor(Row_Start_Float)
              Row_End   = floor(Row_End_Float) - 1

              ; Bounds Check (Y)
              if (Row_End lt 0) or (Row_Start ge in_h) then continue
              Row_Start_Clamp = Row_Start > 0
              Row_End_Clamp   = Row_End < (in_h - 1)
              
              if (Row_Start_Clamp gt Row_End_Clamp) then continue

              ; Extract Subset using calculated indices
              sub = indata[Col_Start_Clamp:Col_End_Clamp, Row_Start_Clamp:Row_End_Clamp]
              
              ; Process Data
              ; Exclude 0 and NaN values using finite()
              idx = where(finite(sub) and (sub NE 0), count)
              
              if count GT 0 then begin
                  sumA = total(sub[idx])
                  ; Calculate Mean (Average)
                  outdata[i, j] = sumA / float(count)
              endif else begin
                  outdata[i, j] = 0.0
              endelse

            endfor ; j
          endfor ; i
          ; ----------------------------------------------

          ; Save Daily Output as FLOAT
          write_tiff, outfile, outdata, GEOTIFF=ref, /FLOAT
          
        endfor ; day loop
        
        print, "Completed " + fname 
        indata_stack = 0 ; Free memory
        
        ; --- RELEASE LOCK ---
        if file_test(lockFile) then file_delete, lockFile

      endif else begin
         print, 'File not found: ', fname
      endelse

    endfor ; month
  endfor ; year

END