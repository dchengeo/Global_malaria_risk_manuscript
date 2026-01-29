PRO Global_malaria_risk_resample_LC_to_1d

  ; --- Configuration ---
  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/LC/V2/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/LC/V2/1d/'

  ; The 1-degree grid file (Template)
  maskFile = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/GIS/1deg_grid.tif'

  ; Read the mask to get target dimensions and spatial reference (GeoTIFF tags)
  M_mask = read_tiff(maskFile, GEOTIFF=ref)
  dims = size(M_mask, /dimensions)
  nX = dims[0] ; Expected: 290
  nY = dims[1] ; Expected: 110

  ; --- Metadata Definitions ---
  ; Input Metadata (High Resolution Data) - From gdalinfo
  In_UL_X = -118.451853364000115D
  In_UL_Y = 53.566540392047067D
  In_Res_X = 0.008983152841195D
  In_Res_Y = -0.008983152841195D ; Negative because Y decreases

  ; Output Grid Definition (1-Degree Grid) - Aligned to Integer Degrees
  Grid_UL_X = -119.0D
  Grid_UL_Y = 54.0D
  Grid_Res = 1.0D

  ; --- Main Processing Loop ---
  for year = 2001, 2024 do begin

    lcFile = inpath + 'Merged_LC_' + strcompress(string(year), /remove_all) + '.tif'

    ; Check if file exists
    if (file_test(lcFile) eq 0) then begin
      print, 'File not found, skipping: ', lcFile
      continue
    endif

    print, 'Processing Year: ', year
    lcdata = read_tiff(lcFile)

    ; Get input image dimensions
    in_dims = size(lcdata, /dimensions)
    in_w = in_dims[0]
    in_h = in_dims[1]

    ; Loop through Land Cover Classes (1-9)
    for lc = 1, 9 do begin

      outdata = intarr(nX, nY)

      ; Loop Output Columns (Longitude)
      for i = 0, nX-1 do begin

        ; Calculate Longitude bounds for this 1-degree cell
        Cell_Left_Lon = Grid_UL_X + (double(i) * Grid_Res)
        Cell_Right_Lon = Cell_Left_Lon + Grid_Res

        ; Map to Input Pixel Coordinates
        ; Formula: col = (Lon - Origin) / PixelSize
        Col_Start_Float = (Cell_Left_Lon - In_UL_X) / In_Res_X
        Col_End_Float = (Cell_Right_Lon - In_UL_X) / In_Res_X

        ; Convert to Integer Indices
        Col_Start = floor(Col_Start_Float)
        Col_End = floor(Col_End_Float) - 1

        ; Bounds Check: Is this column range completely outside the input image?
        if (Col_End lt 0) or (Col_Start ge in_w) then continue

        ; Clamp to image limits for extraction
        Col_Start_Clamp = Col_Start > 0
        Col_End_Clamp = Col_End < (in_w - 1)
        if (Col_Start_Clamp gt Col_End_Clamp) then continue

        ; Loop Output Rows (Latitude)
        for j = 0, nY-1 do begin

          ; Calculate Latitude bounds (Grid Y=0 is Top Latitude)
          Cell_Top_Lat = Grid_UL_Y - (double(j) * Grid_Res)
          Cell_Bottom_Lat = Cell_Top_Lat - Grid_Res

          ; Map to Input Pixel Coordinates
          ; Note: In_Res_Y is negative, so math handles the inversion
          Row_Start_Float = (Cell_Top_Lat - In_UL_Y) / In_Res_Y
          Row_End_Float = (Cell_Bottom_Lat - In_UL_Y) / In_Res_Y

          ; Convert to Integer Indices
          Row_Start = floor(Row_Start_Float)
          Row_End = floor(Row_End_Float) - 1

          ; Bounds Check: Is this row range completely outside?
          if (Row_End lt 0) or (Row_Start ge in_h) then continue

          ; Clamp to image limits
          Row_Start_Clamp = Row_Start > 0
          Row_End_Clamp = Row_End < (in_h - 1)
          if (Row_Start_Clamp gt Row_End_Clamp) then continue

          ; --- Extraction and Calculation ---

          ; Extract the subset of pixels that exists inside the image
          sub = lcdata[Col_Start_Clamp:Col_End_Clamp, Row_Start_Clamp:Row_End_Clamp]

          ; Count matching pixels
          a = where(sub EQ lc, count)

          ; Calculate the theoretical area of the 1-degree cell (in pixels)
          ; We use the full (unclamped) dimensions for the denominator to ensure
          ; the percentage represents the fraction of the *full 1-degree cell*.
          denom = float(Col_End - Col_Start + 1) * float(Row_End - Row_Start + 1)

          if (denom gt 0) then begin
            outfrac = fix((float(count) / denom) * 100.0)
            outdata[i, j] = outfrac
          endif

        endfor ; j
      endfor ; i

      ; Save Output
      outfile = outpath + strcompress(string(year), /remove_all) + '_lc' + strcompress(string(lc), /remove_all) + '_1deg.tif'
      write_tiff, outfile, outdata, GEOTIFF=ref, /SHORT

    endfor ; lc
  endfor ; year

END