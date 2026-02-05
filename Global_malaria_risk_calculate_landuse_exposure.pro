pro Global_malaria_risk_calculate_landuse_exposure

  ; --- Configuration ---
  ; Output Directory (Creating a specific folder for Land Use Exposure outputs)
  outpath = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\suitability\'

  ; Input Files
  cfile = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\lc5_1deg_trend_sigmoid_V3_gap_filled.tif'
  mffile = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\lc2_1deg_trend_sigmoid_V3_gap_filled.tif'

  ; Create output directory if it doesn't exist
  if (file_test(outpath, /DIRECTORY) eq 0) then begin
    file_mkdir, outpath
    print, 'Created output directory: ', outpath
  endif

  print, "Reading inputs..."

  ; --- Read Inputs ---
  ; Read Crop Data (cfile) and get GeoTIFF tags
  if ~file_test(cfile) then begin
    print, "Error: File not found: ", cfile
    return
  endif
  cdata = read_tiff(cfile, GEOTIFF=ref)

  ; Determine dimensions dynamically
  dims = size(cdata, /DIMENSIONS)
  nx = dims[0]
  ny = dims[1]
  print, "Detected Dimensions: ", nx, " x ", ny

  ; Read Managed Forest Data (mffile)
  if ~file_test(mffile) then begin
    print, "Error: File not found: ", mffile
    return
  endif
  mfdata = read_tiff(mffile)

  ; Check dimension match
  dimsMF = size(mfdata, /DIMENSIONS)
  if (dimsMF[0] ne nx) or (dimsMF[1] ne ny) then begin
      print, "Error: Dimension mismatch between Crop and ManForest inputs."
      return
  endif

  ; --- Initialize Combo Array ---
  ; Create array with dynamic dimensions (nx, ny, 2 layers)
  combo = fltarr(nx, ny, 2)

  combo[*,*,0] = cdata
  combo[*,*,1] = mfdata

  print, "Calculating land use exposure scenarios..."

  ; --- Calculations ---
  ; Best Case (Minimum of the 2 factors)
  bestcase = min(combo, dimension = 3)

  ; Worst Case (Maximum of the 2 factors)
  worstcase = max(combo, dimension = 3)

  ; WLC/Average Case (Mean of the 2 factors)
  avecase = mean(combo, dimension = 3)

  ; --- Write Outputs ---
  print, "Saving outputs to ", outpath

  bestfile = outpath + 'LUexp_min.tif'
  write_tiff, bestfile, bestcase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", bestfile

  worstfile = outpath + 'LUexp_max.tif'
  write_tiff, worstfile, worstcase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", worstfile

  avefile = outpath + 'LUexp_wlc.tif'
  write_tiff, avefile, avecase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", avefile

  print, "Processing Complete."

END