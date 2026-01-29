PRO Global_malaria_risk_resample_yearly_optTdays_to_1d

  ; --- Configuration ---
  inpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/rangeT/monthly/yearly/'
  outpath = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/rangeT/monthly/yearly/1d/'

  ; Create output directory if it doesn't exist
  if ~file_test(outpath, /DIRECTORY) then file_mkdir, outpath

  ; 1-Degree Grid Mask (defines output dimensions)
  maskFile = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/GIS/1deg_grid.tif'
  print, "Reading 1-deg Mask: ", maskFile
  M_mask = read_tiff(maskFile, GEOTIFF=ref)
  dims_out = size(M_mask, /DIMENSIONS)
  nCols_out = dims_out[0]
  nRows_out = dims_out[1]
  print, "Output Grid Dimensions: ", nCols_out, "x", nRows_out

  ; Land Mask (defines valid land pixels for averaging)
  landmaskFile = '/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/GIS/World_1km.tif'
  print, "Reading Land Mask: ", landmaskFile
  landmask = read_tiff(landmaskFile)
  dims_in = size(landmask, /DIMENSIONS)
  nCols_in = dims_in[0]
  nRows_in = dims_in[1]

  ; --- Processing Loop ---
  for year = 2001, 2024 do begin

    strYear = string(year, format='(I4)')
    inFile = inpath + strYear + '_optTdays.tif'
    outfile = outpath + strYear + '_mean_optTdays_1deg.tif'

    ; Check if Output Exists
    if file_test(outfile) then begin
        print, "Output exists, skipping: ", outfile
        continue
    endif

    ; Check if Input Exists
    if file_test(inFile) then begin
        
        print, "Processing: ", inFile
        indata = read_tiff(inFile)
        
        ; Initialize Output Array based on 1-deg mask size
        outdata = intarr(nCols_out, nRows_out)

        ; --- Resampling Logic ---
        ; Using original offsets and strides
        startX = 45L

        For i = 0, nCols_out - 1 do begin

            if ((i GT 0) and ((i MOD 3) EQ 0)) then stepX = 111L else stepX = 110L
            endX = startX + stepX

            ; Bounds check X
            if endX ge nCols_in then endX = nCols_in - 1
            if startX ge nCols_in then break ; Stop if we go past input width

            startY = 63

            for j = 0, nRows_out - 1 do begin

                if ((j GT 0) and ((j MOD 3) EQ 0)) then stepY = 111 else stepY = 110
                endY = startY + stepY

                ; Bounds check Y
                if endY ge nRows_in then endY = nRows_in - 1
                if startY ge nRows_in then break ; Stop if we go past input height

                ; Extract Subsets
                sub = indata[startX:endX, startY:endY]
                landsub = landmask[startX:endX, startY:endY]

                ; Calculate mean over land pixels only
                valid_idx = where(landsub GT 0, count)

                if count GT 0 then begin
                    a = sub[valid_idx]
                    outfrac = fix(mean(a))
                    outdata[i, j] = outfrac
                endif else begin
                    outdata[i, j] = 0 ; No land pixels in this cell
                endelse

                startY = endY + 1

            endfor ;j

            startX = endX + 1

        Endfor; i

        ; Write Output
        write_tiff, outfile, outdata, GEOTIFF=ref, /SHORT, COMPRESSION=1
        print, outfile+' is done!'
    endif else begin
        print, "Warning: Input file missing: ", inFile
    endelse

  endfor; year

END