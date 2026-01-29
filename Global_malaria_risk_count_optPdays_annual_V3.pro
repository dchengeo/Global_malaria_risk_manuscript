pro Global_malaria_risk_count_optPdays_annual_V3

inpath='/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/optPdays/'
outpath='/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/optPdays/annual/'
if file_test(outpath) eq 0 then file_mkdir, outpath

for year=2001, 2024 do begin
            infilelist=file_search(strcompress(inpath+string(year)+'_??_??_optP.tif', /remove_all), count=c)
            
            if c eq 0 then continue
            infile_ref=infilelist[0]
            indata_ref=read_tiff(infile_ref)
            
            ref=QUERY_TIFF(infile_ref, GEOTIFF=map_info)
            ns=(size(indata_ref))[1]
            nl=(size(indata_ref))[2]
            
            temp=intarr(ns, nl, c)
            
            for i=0, c-1 do begin
                infile=infilelist[i]
                indata=read_tiff(infile)

                temp[*, *, i]=indata
            endfor
            
            
            t=total(temp, 3, /PRESERVE_TYPE)
            
            outfile=strcompress(outpath+string(year)+'_optPdays_annual.tif', /remove_all)
            write_tiff, outfile, t, /short, GEOTIFF=map_info
            print, outfile+' is done!'
endfor

end