PRO Global_malaria_risk_calculate_cum_precipitation_trend

  ; --- Configuration ---
  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/mosaic/1d/yearly/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/mosaic/1d/yearly/trend/'
  maskFile = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/GIS/1deg_grid.tif'

  ; Create output directory if it doesn't exist
  if ~file_test(outpath, /DIRECTORY) then file_mkdir, outpath

  ; --- Setup Dimensions ---
  print, "Reading Mask: ", maskFile
  M_mask = read_tiff(maskFile, GEOTIFF=ref)
  dims = size(M_mask, /DIMENSIONS)
  nx = dims[0]
  ny = dims[1]
  print, "Grid Dimensions: ", nx, " x ", ny

  ; --- Time Configuration ---
  start_year = 2001
  end_year = 2024
  n_years = (end_year - start_year) + 1
  
  ; Create xVector (Years)
  xVector = dindgen(n_years) + start_year
  
  ; Calculate number of pairs for Sen's Slope: n * (n-1) / 2
  n_pairs = (n_years * (n_years - 1)) / 2
  print, "Processing ", n_years, " years. Sen's Slope pairs per pixel: ", n_pairs

  ; --- Load Data Stack ---
  print, "Loading Data Stack..."
  
  ; Initialize with NaN (Not a Number) to handle missing data robustly
  data_stack = make_array(nx, ny, n_years, /FLOAT, VALUE=!Values.F_NAN)

  for year = start_year, end_year do begin
    idx = year - start_year
    
    ; Construct filename: 2001_precip_cum_1deg.tif
    strYear = string(year, format='(I4)')
    fname = inpath + strYear + '_precip_cum_1deg.tif'
    
    if file_test(fname) then begin
      data_stack[*, *, idx] = read_tiff(fname)
    endif else begin
      print, "Warning: Missing file ", fname, " (Will be treated as NaN)"
    endelse
  endfor

  ; --- Initialize Outputs with Background Value -99 ---
  background_val = -99.0
  outSlope = make_array(nx, ny, /FLOAT, VALUE=background_val)
  outIntercept = make_array(nx, ny, /FLOAT, VALUE=background_val)
  outSig = make_array(nx, ny, /FLOAT, VALUE=background_val)

  ; --- Sen's Slope & Mann-Kendall Calculation ---
  print, "Calculating Sen's Slope and Significance (Strict Check + Tie Correction)..."

  for i = 0, nx - 1 do begin
    for j = 0, ny - 1 do begin
      
      ; Skip if mask is 0
      if (M_mask[i, j] eq 0) then continue
      
      ts = reform(data_stack[i, j, *])
      
      ; STRICT COMPLETENESS CHECK
      ; If we have fewer valid numbers than total years, skip this pixel.
      if total(finite(ts)) LT n_years then continue

      ; Safety check: if time series is perfectly flat (all values identical), skip
      if (max(ts) eq min(ts)) then begin
          outSlope[i, j] = 0.0
          outSig[i, j] = 1.0
          continue
      endif

      ; ----------------------------------------------------------------
      ; 1. Calculate Mann-Kendall S Statistic & Pair Slopes
      ; ----------------------------------------------------------------
      pair_slopes = fltarr(n_pairs)
      k = 0L
      S = 0.0 
      
      for t1 = 0, n_years - 2 do begin
        for t2 = t1 + 1, n_years - 1 do begin
          
          diff = ts[t2] - ts[t1]
          
          ; Mann-Kendall S contribution
          if (diff GT 0) then S = S + 1.0 $
          else if (diff LT 0) then S = S - 1.0
          
          ; Sen's Slope pair calculation
          dx = float(t2 - t1) 
          if dx ne 0 then begin
             pair_slopes[k] = diff / dx
          endif
          k++
          
        endfor
      endfor

      ; ----------------------------------------------------------------
      ; 2. Sen's Slope (Median of pair slopes)
      ; ----------------------------------------------------------------
      sen_slope = median(pair_slopes)
      outSlope[i, j] = sen_slope

      ; 3. Intercept (Median of y - slope*x)
      intercepts = ts - (sen_slope * xVector)
      outIntercept[i, j] = median(intercepts)

      ; ----------------------------------------------------------------
      ; 4. Variance of S (WITH ROBUST TIE CORRECTION)
      ; ----------------------------------------------------------------
      n = float(n_years)
      
      ; Standard Variance: Var(S) = [n(n-1)(2n+5)] / 18
      varS = (n * (n - 1.0) * (2.0 * n + 5.0)) / 18.0
      
      ; TIE CORRECTION
      ts_sorted = ts[sort(ts)]
      uniq_ind = uniq(ts_sorted)
      n_uniq = n_elements(uniq_ind)

      if (n_uniq LT n_years) then begin
         correction = 0.0
         prev_idx = -1
         
         for u = 0, n_uniq - 1 do begin
             curr_idx = uniq_ind[u]
             count = float(curr_idx - prev_idx)
             if (count GE 2.0) then begin
                 term = count * (count - 1.0) * (2.0 * count + 5.0)
                 correction = correction + term
             endif
             prev_idx = curr_idx
         endfor
         
         varS = varS - (correction / 18.0)
      endif

      ; ----------------------------------------------------------------
      ; 5. Mann-Kendall Significance (Z-score & p-value)
      ; ----------------------------------------------------------------
      if (S GT 0) then Z = (S - 1.0) / sqrt(varS) $
      else if (S LT 0) then Z = (S + 1.0) / sqrt(varS) $
      else Z = 0.0
      
      if (varS GT 0) then begin
        p_value = 1.0 - errorf(abs(Z) / sqrt(2.0))
        outSig[i, j] = p_value
      endif else begin
        outSig[i, j] = 1.0 ; No variance -> Not significant
      endelse

    endfor
    
    if (i mod 50 eq 0) then print, "  ... Row ", i, " complete"
  endfor

  ; --- Save Outputs ---
  print, "Saving Outputs..."

  slopeFile = outpath + 'Trend_Sen_Slope_2001-2024_precip_cum_annual_1deg.tif'
  write_tiff, slopeFile, outSlope, GEOTIFF=ref, /FLOAT, COMPRESSION=1
  print, "Saved: ", slopeFile

  interceptFile = outpath + 'Trend_Sen_Intercept_2001-2024_precip_cum_annual_1deg.tif'
  write_tiff, interceptFile, outIntercept, GEOTIFF=ref, /FLOAT, COMPRESSION=1
  print, "Saved: ", interceptFile

  sigFile = outpath + 'Trend_Sen_Significance_2001-2024_precip_cum_annual_1deg.tif'
  write_tiff, sigFile, outSig, GEOTIFF=ref, /FLOAT, COMPRESSION=1
  print, "Saved: ", sigFile

  print, "Done."
end