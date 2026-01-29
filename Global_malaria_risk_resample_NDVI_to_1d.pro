PRO Global_malaria_risk_resample_NDVI_to_1d

  ; --- Configuration ---
  ; Paths based on your requirements
  ndvi_path = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/NDVI/V2/'
  lc_path   = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/LC/V2/'
  out_path  = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/NDVI/V2/1d/'
  
  ; Create output directory if it doesn't exist
  if (file_test(out_path, /DIRECTORY) eq 0) then begin
    file_mkdir, out_path
    print, 'Created output directory: ', out_path
  endif

  ; Reference Grid
  maskFile = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/GIS/1deg_grid.tif'

  ; Read the mask to get target dimensions and spatial reference (GeoTIFF tags)
  M_mask = read_tiff(maskFile, GEOTIFF=ref)
  dims = size(M_mask, /dimensions)
  nX = dims[0] ; Expected: 290
  nY = dims[1] ; Expected: 110

  ; --- Metadata Definitions ---
  ; Input Metadata (High Resolution Data - Same for LC and NDVI)
  In_UL_X = -118.451853364000115D
  In_UL_Y = 53.566540392047067D
  In_Res_X = 0.008983152841195D
  In_Res_Y = -0.008983152841195D 

  ; Output Grid Definition (1-Degree Grid)
  Grid_UL_X = -119.0D
  Grid_UL_Y = 54.0D
  Grid_Res = 1.0D

  ; --- Main Loop ---
  for year = 2001, 2024 do begin

    ; 1. Load Land Cover Mask for this year
    lcFile = lc_path + 'Merged_LC_' + strcompress(string(year), /remove_all) + '.tif'
    
    if (file_test(lcFile) eq 0) then begin
      print, 'LC File not found, skipping year: ', lcFile
      continue
    endif
    
    print, 'Loading Land Cover for year: ', year
    lcmask = read_tiff(lcFile)
    
    ; Get dimensions to ensure bounds checking works for both arrays
    in_dims = size(lcmask, /dimensions)
    in_w = in_dims[0]
    in_h = in_dims[1]

    ; 2. Iterate through days
    for month = 1, 12 do begin
      for day = 1, 31 do begin
      
        ; Construct filename: NDVI_global_2001_01_01.tif
        currentFileStr = 'NDVI_global_' + $
                         strcompress(string(year), /remove_all) + '_' + $
                         string(month, format='(i2.2)') + '_' + $
                         string(day, format='(i2.2)') + '.tif'
                         
        inFile = ndvi_path + currentFileStr

        ; Check if file exists
        if (file_test(inFile)) then begin
          
          print, 'Processing: ', currentFileStr
          indata = read_tiff(inFile)
          
          ; Initialize Output Arrays
          outdataVeg = intarr(nX, nY)
          outdataF   = intarr(nX, nY)
          outdataSG  = intarr(nX, nY)
          outdataC   = intarr(nX, nY)

          ; Loop Output Grid (Longitude/Columns)
          for i = 0, nX-1 do begin
            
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
            if (Col_Start_Clamp gt Col_End_Clamp) then continue

            ; Loop Output Grid (Latitude/Rows)
            for j = 0, nY-1 do begin
            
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

              ; --- Extract Subsets ---
              sub   = indata[Col_Start_Clamp:Col_End_Clamp, Row_Start_Clamp:Row_End_Clamp]
              lcsub = lcmask[Col_Start_Clamp:Col_End_Clamp, Row_Start_Clamp:Row_End_Clamp]

              ; --- 1. All Vegetated Surfaces (LC 1-6) ---
              ; Logic: NDVI != -30000 AND (LC > 0 AND LC < 7)
              idxVeg = where((sub NE -30000) and ((lcsub LT 7) and (lcsub GT 0)), countVeg)
              if (countVeg gt 0) then begin
                sumAVeg = total(sub[idxVeg])
                outdataVeg[i,j] = fix((double(sumAVeg)) / float(countVeg))
              endif

              ; --- 2. Natural Forests Only (LC = 1) ---
              idxF = where((sub NE -30000) and (lcsub EQ 1), countF)
              if (countF gt 0) then begin
                sumAF = total(sub[idxF])
                outdataF[i,j] = fix((double(sumAF)) / float(countF))
              endif

              ; --- 3. Shrub and Grass Only (LC = 3) ---
              idxSG = where((sub NE -30000) and (lcsub EQ 3), countSG)
              if (countSG gt 0) then begin
                sumASG = total(sub[idxSG])
                outdataSG[i,j] = fix((double(sumASG)) / float(countSG))
              endif

              ; --- 4. Croplands Only (LC = 5) ---
              idxC = where((sub NE -30000) and (lcsub EQ 5), countC)
              if (countC gt 0) then begin
                sumAC = total(sub[idxC])
                outdataC[i,j] = fix((double(sumAC)) / float(countC))
              endif

            endfor ; j
          endfor ; i

          ; --- Write Outputs ---
          baseName = strcompress(string(year) + '_' + string(month, format='(i2.2)') + '_' + string(day, format='(i2.2)'), /remove_all)
          
          outfileVeg = out_path + baseName + '_NDVI_VEG_1deg.tif'
          write_tiff, outfileVeg, outdataVeg, GEOTIFF=ref, /SHORT, /SIGNED
          
          outfileF = out_path + baseName + '_NDVI_NF_1deg.tif'
          write_tiff, outfileF, outdataF, GEOTIFF=ref,  /SHORT, /SIGNED
          
          outfileSG = out_path + baseName + '_NDVI_SG_1deg.tif'
          write_tiff, outfileSG, outdataSG, GEOTIFF=ref,  /SHORT, /SIGNED
          
          outfileC = out_path + baseName + '_NDVI_Crop_1deg.tif'
          write_tiff, outfileC, outdataC, GEOTIFF=ref,  /SHORT, /SIGNED
          
        endif ; File Exists
        
      endfor ; day
    endfor ; month
  endfor ; year

END