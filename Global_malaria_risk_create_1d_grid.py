#this grid is created based on "F:\Global_malaria_risk\NDVI\NDVI_global_2001_01_01.tif"

from osgeo import gdal, osr
import numpy as np
import math


def create_1deg_template(output_path):
    # --- 1. Define the Extent based on your GDAL Info ---
    # Input Bounds: 
    # UL: (-118.4518534, 53.5665404)
    # LR: (170.2217632, -55.0667269)

    # We snap these to the nearest integer degree to ensure a clean 1-degree grid
    # that fully contains the input data.
    min_lon = math.floor(-118.4518534)  # Becomes -119.0
    max_lat = math.ceil(53.5665404)  # Becomes 54.0

    max_lon = math.ceil(170.2217632)  # Becomes 171.0
    min_lat = math.floor(-55.0667269)  # Becomes -56.0

    # --- 2. Calculate Dimensions ---
    pixel_size = 1.0  # 1 degree per pixel

    width = int((max_lon - min_lon) / pixel_size)
    height = int((max_lat - min_lat) / pixel_size)

    print(f"Creating Grid:")
    print(f"Origin (UL): {min_lon}, {max_lat}")
    print(f"Dimensions: {width} cols x {height} rows")

    # --- 3. Create the Raster ---
    driver = gdal.GetDriverByName('GTiff')
    dataset = driver.Create(
        output_path,
        width,
        height,
        1,  # Number of bands
        gdal.GDT_Byte,  # Data type (Byte is sufficient for a mask/template)
        options=['COMPRESS=LZW']
    )

    # --- 4. Set Geotransform ---
    # Format: [Top_Left_X, W_E_Pixel_Res, Rotation, Top_Left_Y, Rotation, N_S_Pixel_Res]
    # Note: N_S_Pixel_Res is usually negative for north-up images
    geotransform = (min_lon, pixel_size, 0, max_lat, 0, -pixel_size)
    dataset.SetGeoTransform(geotransform)

    # --- 5. Set Coordinate Reference System (WGS84) ---
    srs = osr.SpatialReference()
    srs.ImportFromEPSG(4326)  # 4326 is the code for WGS84
    dataset.SetProjection(srs.ExportToWkt())

    # --- 6. Fill with Data (Optional) ---
    # Filling with 1s to act as a valid mask, or 0s. 
    # Here we create an array of ones.
    data = np.ones((height, width), dtype=np.uint8)
    dataset.GetRasterBand(1).WriteArray(data)

    # Set NoData value if needed (e.g., 0)
    dataset.GetRasterBand(1).SetNoDataValue(0)

    # --- 7. Close/Save ---
    dataset = None
    print(f"Successfully created: {output_path}")


if __name__ == "__main__":
    create_1deg_template(r"D:\lobodagp\dchen\Tony\Global_malaria_risk\GIS\1deg_grid.tif")