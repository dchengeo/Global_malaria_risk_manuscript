pro Global_malaria_risk_calculate_moisture_suitability

  ; --- Configuration ---
  ; Output Directory
  outpath = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\suitability\'

  ; Input Files (Two Inputs Only: Precip + Veg)
  pfile = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\optPdays_annual_1deg_trend_sigmoid_V3_gap_filled.tif'
  gfile = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\NDVI_VEG_1deg_trend_sigmoid_V3_gap_filled.tif'

  ; Create output directory if it doesn't exist
  if (file_test(outpath, /DIRECTORY) eq 0) then begin
    file_mkdir, outpath
    print, 'Created output directory: ', outpath
  endif

  print, "Reading inputs..."
  
  ; --- Read Inputs ---
  ; Read Precipitation (and get GeoTIFF tags)
  if ~file_test(pfile) then begin
    print, "Error: File not found: ", pfile
    return
  endif
  pdata = read_tiff(pfile, GEOTIFF=ref)
  
  ; Determine dimensions dynamically (Handles updated input sizes)
  dims = size(pdata, /DIMENSIONS)
  nx = dims[0]
  ny = dims[1]
  print, "Detected Dimensions: ", nx, " x ", ny

  ; Read Vegetation
  if ~file_test(gfile) then begin
    print, "Error: File not found: ", gfile
    return
  endif
  gdata = read_tiff(gfile)

  ; Check dimension match
  dimsG = size(gdata, /DIMENSIONS)
  if (dimsG[0] ne nx) or (dimsG[1] ne ny) then begin
      print, "Error: Dimension mismatch between Precip and Veg inputs."
      return
  endif

  ; --- Initialize Combo Array ---
  ; Create array with dynamic dimensions (nx, ny, 2 layers)
  combo = fltarr(nx, ny, 2)

  combo[*,*,0] = pdata
  combo[*,*,1] = gdata

  print, "Calculating suitability scenarios..."

  ; --- Calculations ---
  ; Best Case (Minimum of the 2 factors)
  bestcase = min(combo, dimension = 3)

  ; Worst Case (Maximum of the 2 factors)
  worstcase = max(combo, dimension = 3)

  ; OWA Case (Mean/Average of the 2 factors)
  ; Since we only have P and G (Moisture components), equal weighting is standard.
  owacase = mean(combo, dimension = 3)

  ; --- Write Outputs ---
  print, "Saving outputs to ", outpath

  bestfile = outpath + 'moistureSuit_min.tif'
  write_tiff, bestfile, bestcase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", bestfile

  worstfile = outpath + 'moistureSuit_max.tif'
  write_tiff, worstfile, worstcase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", worstfile

  owafile = outpath + 'moistureSuit_owa.tif'
  write_tiff, owafile, owacase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", owafile

  print, "Processing Complete."

END