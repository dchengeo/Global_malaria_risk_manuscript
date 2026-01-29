pro Global_malaria_risk_calculate_LC_trend

  ; --- Configuration ---
  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/LC/V2/1d/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/LC/V2/1d/trend/'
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
  xVector = dindgen(n_years) + start_year
  
  ; Pairs for Sen's Slope
  n_pairs = (n_years * (n_years - 1)) / 2
  
  ; Background value for outputs
  background_val = -99.0

  ; Loop through Land Cover Classes 1 to 9
  for lc = 1, 9 do begin
    
    lc_str = strcompress(string(lc), /remove_all)
    print, "------------------------------------------------"
    print, "Processing LC Class: ", lc_str

    ; --- Load Data Stack ---
    print, "Loading Data Stack..."
    ; Initialize with NaN to distinguish missing data from zero (Robust Logic)
    data_stack = make_array(nx, ny, n_years, /FLOAT, VALUE=!Values.F_NAN)
    
    for year = start_year, end_year do begin
        idx = year - start_year
        ; Construct filename: 2001_lc1_1deg.tif
        fname = inpath + string(year, format='(I4)') + '_lc' + lc_str + '_1deg.tif'
        
        if file_test(fname) then begin
            data_stack[*, *, idx] = read_tiff(fname)
        endif else begin
            print, "Warning: Missing file ", fname, " (Will be treated as NaN)"
        endelse
    endfor

    ; --- Initialize Outputs ---
    outSlope = make_array(nx, ny, /FLOAT, VALUE=background_val)
    outIntercept = make_array(nx, ny, /FLOAT, VALUE=background_val)
    outSig = make_array(nx, ny, /FLOAT, VALUE=background_val)

    print, "Calculating Sen's Slope and Significance (Strict Check + Tie Correction)..."

    for i = 0, nx - 1 do begin
        for j = 0, ny - 1 do begin
            
            ; Check Mask
            if (M_mask[i, j] eq 0) then continue
            
            ts = reform(data_stack[i, j, *])
            
            ; STRICT CHECK: If we have fewer valid numbers than total years, skip.
            if total(finite(ts)) LT n_years then continue

            ; Safety check: if time series is perfectly flat (all values identical), skip
            if (max(ts) eq min(ts)) then begin
                outSlope[i, j] = 0.0
                outSig[i, j] = 1.0
                continue
            endif

            ; --- Mann-Kendall S and Sen's Slope Pairs ---
            pair_slopes = fltarr(n_pairs)
            k = 0L
            S = 0.0

            for t1 = 0, n_years - 2 do begin
                for t2 = t1 + 1, n_years - 1 do begin
                    diff = ts[t2] - ts[t1]
                    
                    ; S statistic
                    if (diff GT 0) then S = S + 1.0 $
                    else if (diff LT 0) then S = S - 1.0
                    
                    ; Slope pair
                    dx = float(t2 - t1)
                    if dx ne 0 then pair_slopes[k] = diff / dx
                    k++
                endfor
            endfor

            ; 1. Sen's Slope (Median)
            sen_slope = median(pair_slopes)
            outSlope[i, j] = sen_slope

            ; 2. Intercept
            intercepts = ts - (sen_slope * xVector)
            outIntercept[i, j] = median(intercepts)

            ; 3. Significance (p-value)
            n = float(n_years)
            
            ; Standard Variance: Var(S) = [n(n-1)(2n+5)] / 18
            variance_S = (n * (n - 1.0) * (2.0 * n + 5.0)) / 18.0
            
            ; Tie Correction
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
                variance_S = variance_S - (correction / 18.0)
            endif
            
            if (S GT 0) then Z = (S - 1.0) / sqrt(variance_S) $
            else if (S LT 0) then Z = (S + 1.0) / sqrt(variance_S) $
            else Z = 0.0
            
            if (variance_S GT 0) then begin
                outSig[i, j] = 1.0 - errorf(abs(Z) / sqrt(2.0))
            endif else begin
                outSig[i, j] = 1.0 ; No variance = not significant
            endelse
        endfor
        
        if (i mod 50 eq 0) then print, "  ... Row ", i, " complete"
    endfor

    ; --- Save Outputs ---
    print, "Saving outputs for LC Class ", lc_str
    
    slopeFile = outpath + 'Trend_Sen_Slope_2001-2024_lc' + lc_str + '_1deg.tif'
    write_tiff, slopeFile, outSlope, GEOTIFF=ref, /FLOAT, COMPRESSION=1
    
    interceptFile = outpath + 'Trend_Sen_Intercept_2001-2024_lc' + lc_str + '_1deg.tif'
    write_tiff, interceptFile, outIntercept, GEOTIFF=ref, /FLOAT, COMPRESSION=1

    sigFile = outpath + 'Trend_Sen_Significance_2001-2024_lc' + lc_str + '_1deg.tif'
    write_tiff, sigFile, outSig, GEOTIFF=ref, /FLOAT, COMPRESSION=1
    
  endfor

  print, "Done."
end