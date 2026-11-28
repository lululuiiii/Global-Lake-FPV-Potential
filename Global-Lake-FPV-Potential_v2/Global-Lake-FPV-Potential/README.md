# Global Technical Potential of Lake-Based Floating Photovoltaics (FPV)

This repository contains the complete core MATLAB workflow used for empirical threshold inversion from 554 operational FPV projects, nested spatial suitability screening of 1.42 million HydroLAKES water bodies, transboundary lake partitioning, solar irradiance decomposition (DISC model), hourly thermodynamic-electrical PVLIB simulations, and sensitivity visualization in the manuscript *"Over 99% of global lake-based floating photovoltaic potential remains undeveloped"*.

## Requirements
- **MATLAB** (R2022b or later) with the **Mapping Toolbox**, **Statistics and Machine Learning Toolbox**, and **Parallel Computing Toolbox**
- **PV_LIB Toolbox for MATLAB** (Sandia National Laboratories; https://pvpmc.sandia.gov/)

## Repository Structure

```text
Global-Lake-FPV-Potential/
├── LICENSE
├── README.md
├── 01_spatial_screening/
│   ├── 01_extract_empirical_thresholds.m     # Derives P5/P25/P75/P95 thresholds from 554 FPV sites & plots Supplementary Fig. 1
│   ├── 02_screen_and_partition_lakes.m       # Nested Boolean screening (Levels 0-3), national clipping & Fig. 5 export
│   └── 03_extract_transboundary_lakes.m      # Extracts area-allocation details for all 268 shared transboundary lakes
├── 02_pvlib_simulation/
│   ├── 01_decompose_GHI_to_DNI_DHI_2024.m    # Decomposes hourly MERRA-2 GHI into DNI and DHI using the DISC model
│   ├── PVpowerAC_2024.m                   # Core hourly thermodynamic-electrical FPV simulation function (PV_LIB)
│   └── 02_run_batch_PVpowerAC_2024.m         # Parallel batch wrapper for processing 8,784 hourly files across 2024
└── 03_sensitivity_and_figures/
    ├── plot_Fig4_regional_pie.m              # Generates the continental share pie chart (Fig. 4)
    └── plot_FigS2_sensitivity_tornado.m      # Computes minimum lake area sensitivity & plots tornado chart (Supplementary Fig. 2)
```

## Execution Workflow
1. **Empirical Threshold Inversion (554 Operational FPV Sites)**
   - Run `01_spatial_screening/01_extract_empirical_thresholds.m` to compute nonparametric percentiles (`P5`, `P25`, `P75`, `P95`) across all environmental and infrastructural variables for the 554 operational FPV installations, export `fpv_site_selection_thresholds.xlsx` (Supplementary Table 3), and generate Supplementary Fig. 1.
2. **Global Spatial Suitability Screening & Transboundary Partitioning**
   - Run `01_spatial_screening/02_screen_and_partition_lakes.m` to load `fpv_site_selection_thresholds.xlsx`, classify 1.42 million HydroLAKES polygons into Suitability Levels 0–3, perform national boundary clipping (`World_countries.shp`) with sovereign partitioning of the North American Great Lakes, and export summary tables and Fig. 5.
   - Run `01_spatial_screening/03_extract_transboundary_lakes.m` to archive area-allocation details for all 268 transboundary suitable lakes.
3. **Irradiance Decomposition & Hourly Thermodynamic-Electrical Simulation**
   - Add the Sandia **PV_LIB Toolbox for MATLAB** to the MATLAB path.
   - Run `02_pvlib_simulation/01_decompose_GHI_to_DNI_DHI_2024.m` to decompose hourly MERRA-2 `SWGDN` (GHI) into `DNI` and `DHI` via `pvl_disc` using solar zenith angles and local surface pressure (`PS`).
   - Run `02_pvlib_simulation/02_run_batch_PVpowerAC_2024.m`, which invokes `PVpowerAC_2024.m` in parallel across all 8,784 hourly files of 2024 to compute AC power output using the First Solar FS-272 module, SMA STP30000TL-US-10 inverter, latitude-constrained tilt angles (10°–40°), dynamic water-surface albedo, and ERA5-Land lake mixed-layer temperatures.
4. **Visualization & Sensitivity Analysis**
   - Run `03_sensitivity_and_figures/plot_Fig4_regional_pie.m` to generate Fig. 4.
   - Run `03_sensitivity_and_figures/plot_FigS2_sensitivity_tornado.m` to compute the single-sided minimum lake area sensitivity and generate Supplementary Fig. 2.

## Data Availability
Primary input datasets are publicly available from their respective repositories and are not mirrored here due to file size limits:
- **MERRA-2** (`M2T1NXINT`, `M2T1NXLFO`, `M2T1NXLND`): NASA GES DISC (https://disc.gsfc.nasa.gov/)
- **ERA5-Land** (Lake mixed-layer temperature): Copernicus C3S Climate Data Store (https://cds.climate.copernicus.eu/)
- **HydroLAKES v1.0**: HydroSHEDS (https://www.hydrosheds.org/products/hydrolakes)
- **Operational FPV footprints**: Global 10 m centralized PV dataset (Zeng et al., *Int. J. Appl. Earth Obs. Geoinf.*, 2025)
- **Power transmission lines & Protected areas**: OpenStreetMap (https://www.openstreetmap.org/) and WDPA (https://www.protectedplanet.net/)
- **Urban accessibility**: Global Map of Accessibility (Weiss et al., *Nature*, 2018)

## License
This code is released under the MIT License. See `LICENSE` for details.
