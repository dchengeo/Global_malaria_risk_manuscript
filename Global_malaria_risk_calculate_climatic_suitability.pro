pro Global_malaria_risk_calculate_climatic_suitability

  ; --- Configuration ---
  ; Output Directory
  outpath = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\suitability\'

  ; Input Files (Explicit Full Paths)
  pfile = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\optPdays_annual_1deg_trend_sigmoid_V3_gap_filled.tif'
  gfile = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\NDVI_VEG_1deg_trend_sigmoid_V3_gap_filled.tif'
  tfile = 'D:\lobodagp\dchen\Tony\Global_malaria_risk\trend\sigmoid\gapfilled\optT_annual_1deg_trend_sigmoid_V3_gap_filled.tif'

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
  
  ; Determine dimensions dynamically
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

  ; Read Temperature
  if ~file_test(tfile) then begin
    print, "Error: File not found: ", tfile
    return
  endif
  tdata = read_tiff(tfile)

  ; --- Initialize Combo Array ---
  ; Create array with dynamic dimensions (nx, ny, 3 layers)
  combo = fltarr(nx, ny, 3)

  combo[*,*,0] = pdata
  combo[*,*,1] = gdata
  combo[*,*,2] = tdata

  print, "Calculating suitability scenarios..."

  ; --- Calculations ---
  ; Best Case (Minimum of the 3 factors)
  bestcase = min(combo, dimension = 3)

  ; Worst Case (Maximum of the 3 factors)
  worstcase = max(combo, dimension = 3)

  ; WLC Case (Weighted Average: 25% Precip, 25% Veg, 50% Temp)
  wlccase = (pdata * 0.25) + (gdata * 0.25) + (tdata * 0.5)

  ; --- Write Outputs ---
  print, "Saving outputs to ", outpath

  bestfile = outpath + 'climSuit_min.tif'
  write_tiff, bestfile, bestcase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", bestfile

  worstfile = outpath + 'climSuit_max.tif'
  write_tiff, worstfile, worstcase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", worstfile

  wlcfile = outpath + 'climSuit_wlc.tif'
  write_tiff, wlcfile, wlccase, GEOTIFF=ref, /FLOAT
  print, "Saved: ", wlcfile

  print, "Processing Complete."

END