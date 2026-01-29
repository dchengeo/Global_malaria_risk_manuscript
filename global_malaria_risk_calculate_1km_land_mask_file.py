from osgeo import gdal
import glob
import os 


infile=r'C:\CD\GIS_Layers\World.shp'
outfile=r'D:\lobodagp\dchen\Tony\Global_malaria_risk\GIS\World_1km.tif'

infile_ref=r'C:\Test\5y_t_debug\2001_optTdays.tif'
gdalSrc = gdal.Open(infile_ref)
upx, xres, xskew, upy, yskew, yres = gdalSrc.GetGeoTransform()
cols = gdalSrc.RasterXSize
rows = gdalSrc.RasterYSize

xmin = upx + 0 * xres + 0 * xskew
xmax = upx + cols * xres + rows * xskew
ymin = upy + 0 * yskew + rows * yres
ymax = upy + 0 * yskew + 0 * yres


os.system('gdal_rasterize -a CountryId -co COMPRESS=LZW -tr '+str(xres)+' '+str(yres)+' -te '+ str(xmin)+' '+str(
    ymin)+' '+str(xmax)+' '+str(ymax) +' -ot Int16 ' + infile + ' ' + outfile)
print(outfile+' is done!')
