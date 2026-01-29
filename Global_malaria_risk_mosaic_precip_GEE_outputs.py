import os
import glob
from osgeo import gdal


def mosaic_monthly_data():
    # --- Configuration ---
    # Input directory containing the pieces (Precipitation tiles)
    input_dir = "/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/"

    # Output directory for the final mosaics
    output_dir = "/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/preci/mosaic/"

    # Reference file to match resolution and extent (Using MaxTemp mosaic as grid master)
    ref_file_path = "/gpfs/data1/lobodagp/dchen/Tony/Global_malaria_risk/temp/max/mosaic/MaxTemp_1km_2001_01_Mosaic.tif"

    # Time range
    start_year = 2001
    end_year = 2024

    # Ensure output directory exists
    if not os.path.exists(output_dir):
        os.makedirs(output_dir)
        print(f"Created output directory: {output_dir}")

    # Set GDAL to use 20 cores for internal operations
    gdal.SetConfigOption("GDAL_NUM_THREADS", "20")

    # --- Step 1: Get Reference Information ---
    print(f"Reading reference file: {ref_file_path}")
    ref_ds = gdal.Open(ref_file_path)
    if ref_ds is None:
        raise FileNotFoundError(f"Could not open reference file: {ref_file_path}")

    # Get Projection
    ref_proj = ref_ds.GetProjection()

    # Get GeoTransform to calculate bounds and resolution
    # gt = [min_x, pixel_width, rot_x, max_y, rot_y, pixel_height]
    gt = ref_ds.GetGeoTransform()

    min_x = gt[0]
    max_y = gt[3]
    pixel_width = gt[1]
    pixel_height = gt[5]  # Usually negative for north-up images

    # Calculate max_x and min_y based on raster size
    max_x = min_x + (ref_ds.RasterXSize * pixel_width)
    min_y = max_y + (ref_ds.RasterYSize * pixel_height)

    # Output bounds format for gdal.Warp: [minX, minY, maxX, maxY]
    output_bounds = [min_x, min_y, max_x, max_y]

    # Resolution (gdal.Warp expects positive values for xRes and yRes)
    x_res = abs(pixel_width)
    y_res = abs(pixel_height)

    ref_ds = None  # Close reference dataset

    # --- Step 2: Iterate and Process ---
    for year in range(start_year, end_year + 1):
        for month in range(1, 13):
            # Format month as 2 digits (01, 02, etc.)
            month_str = f"{month:02d}"

            # Construct the file pattern to find all pieces for this month
            # Pattern matches: Precip_V2_YYYY_MM-*.tif
            # Example input: Precip_V2_2001_01-0000005888-0000011776.tif
            file_pattern = os.path.join(input_dir, f"Precip_V2_{year}_{month_str}-*.tif")

            # Find all matching files
            input_files = glob.glob(file_pattern)

            if not input_files:
                print(f"No files found for {year}-{month_str}. Skipping.")
                continue

            # Define output filename
            output_filename = f"Precip_V2_{year}_{month_str}_Mosaic.tif"
            output_path = os.path.join(output_dir, output_filename)

            if os.path.exists(output_path):
                print(f"Output for {year}-{month_str} already exists. Skipping.")
                continue

            print(f"Processing {year}-{month_str}: Found {len(input_files)} tiles. Mosaicking...")

            try:
                # Use gdal.Warp to mosaic and align to reference
                # This handles stitching, clipping/extending to bounds, and setting resolution
                gdal.Warp(
                    output_path,
                    input_files,
                    format='GTiff',
                    outputBounds=output_bounds,
                    xRes=x_res,
                    yRes=y_res,
                    dstSRS=ref_proj,
                    # NearestNeighbour is usually safer for discrete data, but for continuous fields
                    # like Precip, Bilinear is often acceptable. Using Nearest to preserve exact values.
                    resampleAlg=gdal.GRA_NearestNeighbour,
                    warpOptions=["NUM_THREADS=20"],
                    creationOptions=[
                        "COMPRESS=LZW",
                        "TILED=YES",
                        "BIGTIFF=IF_NEEDED",
                        "PREDICTOR=2",
                        "NUM_THREADS=20"
                    ]
                )
                print(f"  -> Saved to: {output_path}")

            except Exception as e:
                print(f"  -> Error processing {year}-{month_str}: {e}")

    print("Processing complete.")


if __name__ == "__main__":
    mosaic_monthly_data()