import pandas as pd
import numpy as np


def clean_data(val):
    """Removes quotes and whitespace from string values."""
    if isinstance(val, str):
        return val.replace('"', '').strip()
    return val


# 1. Load the new data
input_file = r'H:\Other computers\Dropbox\Tables\Global_malaria_risk\slope_distribution_V3.csv'
try:
    df = pd.read_csv(input_file)
    print(f"Loaded {input_file} with {len(df)} variables.")
except FileNotFoundError:
    print(f"Error: {input_file} not found. Please upload the file.")
    df = pd.DataFrame()

if not df.empty:
    # Clean column headers (remove quotes and spaces)
    df.columns = [clean_data(col) for col in df.columns]

    # Clean all string data in the dataframe
    for col in df.columns:
        if df[col].dtype == object:
            df[col] = df[col].apply(clean_data)

    # Ensure numeric columns are actually numeric
    num_cols = ['Min', '0.05', '0.1', 'Median', '0.9', '0.95', 'Max']
    for col in num_cols:
        if col in df.columns:
            df[col] = pd.to_numeric(df[col], errors='coerce')

    # Print found variables for verification
    if 'Name' in df.columns:
        print("Variables found:", df['Name'].tolist())

    # 2. Perform Calculations (Logic from original Excel file)
    # Logic: Round Min/Max to nearest int -> Find max absolute value -> Create symmetric range

    # Round Min/Max to nearest integer (handle NaNs just in case)
    df['act_min'] = df['Min'].apply(lambda x: round(x) if pd.notnull(x) else 0).astype(int)
    df['act_max'] = df['Max'].apply(lambda x: round(x) if pd.notnull(x) else 0).astype(int)

    # Determine the symmetric bound (largest distance from 0)
    df['bound'] = df[['act_min', 'act_max']].abs().max(axis=1)

    # FIX: For very small ranges (e.g. -0.5 to 0.5), rounding gives 0, creating a bound of 0.
    # If bound is 0 but the data itself is not all zeros (Min or Max != 0), enforce a minimum bound of 1.
    mask_zero_bound = (df['bound'] == 0) & ((df['Min'] != 0) | (df['Max'] != 0))
    df.loc[mask_zero_bound, 'bound'] = 1

    # Set range min/max
    df['range_min'] = -df['bound']
    df['range_max'] = df['bound']

    # --- NEW: Calculate "a" slope ---
    # Logic: We want Sigmoid(a * bound) ~= 0.99
    # a = ln(99) / bound
    numerator = np.log(99)


    def calculate_slope(bound):
        if bound == 0:
            return np.nan  # Avoid division by zero
        val = numerator / bound

        # --- MODIFICATION ---
        # Increased rounding precision from 1 to 6 decimal places.
        # This prevents small slopes (for large ranges) from rounding down to 0.
        return round(val, 6)


    df['calc_a'] = df['bound'].apply(calculate_slope)

    # 3. Construct the Output DataFrame matching the Excel structure
    # Target Headers based on your provided vars.csv:
    # Name, Min, 0.05, 0.1, Median, 0.9, 0.95, Max, (Empty), act_min, act_max, range_min, range_max, "a" slope, (Empty), Start, inc, a, (Empty), Notes

    # Create the output container
    output_df = pd.DataFrame()

    # Map the data columns
    output_df['Name'] = df['Name']
    output_df['Min'] = df['Min']
    output_df['0.05'] = df['0.05']
    output_df['0.1'] = df['0.1']
    output_df['Median'] = df['Median']
    output_df['0.9'] = df['0.9']
    output_df['0.95'] = df['0.95']
    output_df['Max'] = df['Max']

    # Add Spacer 1
    output_df[''] = np.nan

    # Add Calculated Ranges
    output_df['act_min'] = df['act_min']
    output_df['act_max'] = df['act_max']
    output_df['range_min'] = df['range_min']
    output_df['range_max'] = df['range_max']

    # Add "a" slope (populated with higher precision)
    output_df['"a" slope'] = df['calc_a']

    # Add Spacer 2
    output_df[' _2'] = np.nan

    # Add Setup Columns (Empty placeholders)
    output_df['Start'] = np.nan
    output_df['inc'] = np.nan
    output_df['a'] = np.nan

    # Add Spacer 3
    output_df[' _3'] = np.nan

    # Add Notes Column
    output_df['Notes'] = np.nan

    # Populate Notes rows
    notes_text = [
        '1. Round min and max of the data range to create "actual min" and "actual max" values',
        '2. Compare the absolute values for "act_min" and "act_max" and assign the large value for the "range_min" and "range_max"',
        '3. Using the equation for sigmoid function identify at which value of "a" (sigmoid slope - to 1 decimal point) the curve covers the spread of the data'
    ]

    for i, note in enumerate(notes_text):
        if i < len(output_df):
            output_df.at[i, 'Notes'] = note

    # 4. Save to CSV
    output_filename = r'H:\Other computers\Dropbox\Tables\Global_malaria_risk\a_slope_v3.csv'
    output_df.to_csv(output_filename, index=False)

    print(f"Successfully created {output_filename}")
    print("Column structure matches original 'vars' sheet with new data populated.")
    print("'a' slope column is automatically populated with 6 decimal precision to avoid zero values.")