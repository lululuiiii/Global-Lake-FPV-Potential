# Global Technical Potential of Lake-Based Floating Photovoltaics (FPV)

This repository contains the core MATLAB workflow for empirical threshold inversion from 554 operational FPV projects, nested spatial suitability screening of 1.42 million HydroLAKES water bodies, transboundary lake partitioning, solar irradiance decomposition (DISC model), hourly thermodynamic-electrical PVLIB simulations, 30-site operational validation, and sensitivity visualization in *"Global floating photovoltaics tap less than 1% of inland lake technical potential"*.

## Requirements
- **MATLAB** (R2022b or later) with the **Mapping Toolbox**, **Statistics and Machine Learning Toolbox**, and **Parallel Computing Toolbox**
- **PV_LIB Toolbox for MATLAB** (Sandia National Laboratories; https://pvpmc.sandia.gov/)

## Repository Structure

```text
Global-Lake-FPV-Potential/
├── LICENSE
├── README.md
├── 01_spatial_screening/
│   ├── 01_extract_empirical_thresholds.m           # Derives P5/P25/P75/P95 thresholds from 554 FPV sites & plots Supplementary Fig. 1
│   ├── 02_screen_and_partition_lakes.m             # Nested Boolean screening (Levels 0-3), national clipping & Fig. 3b export
│   ├── 03_extract_transboundary_lakes.m            # Extracts area-allocation details for all 268 shared transboundary lakes
│   └── 04_single_factor_exclusion_attribution.m    # Computes single-factor exclusion rates by count & area (Supplementary Table 5)
├── 02_pvlib_simulation/
│   ├── 01_decompose_GHI_to_DNI_DHI_2024.m          # Decomposes hourly MERRA-2 GHI into DNI and DHI using the DISC model
│   ├── PVpowerAC_2024.m                            # Core hourly thermodynamic-electrical FPV simulation function (PV_LIB)
│   ├── 02_run_batch_PVpowerAC_2024.m               # Parallel batch wrapper for processing 8,784 hourly files across 2024
│   └── 03_validate_30_operational_sites.m          # 30-site operational validation with spiral search & climate bias (Supplementary Tables 4 & 6)
└── 03_sensitivity_and_figures/
    ├── plot_Fig3a_regional_pie.m                   # Generates the continental share chart (Fig. 3a)
    ├── plot_FigS2_sensitivity_tornado.m            # Computes minimum lake area sensitivity & plots tornado chart (Supplementary Fig. 2)
    └── compose_NC_figures_one_step.m               # Composites and styles all 7 main figures (Figs. 1-7) in Nature Communications format
```

## Input Grid Specification
All gridded meteorological (`SWGDN`, `PS`, `U2M`, `V2M`), lake mixed-layer temperature (`lmlt`), and HydroLAKES mask (`lake`) `.mat` inputs in `02_pvlib_simulation/` are pre-aligned to the standard MERRA-2 global grid (`361 × 576`, `0.5° × 0.625°` spatial resolution) for the full calendar year of 2024 (8,784 hourly steps).

## Execution Workflow
1. **Empirical Thresholds & Spatial Screening (`01_spatial_screening/`)**
   - `01_extract_empirical_thresholds.m` → computes `P5/P25/P75/P95` thresholds (Supplementary Table 3) and Supplementary Fig. 1.
   - `02_screen_and_partition_lakes.m` → classifies 1.42 million lakes into Levels 0–3, clips national boundaries, partitions the North American Great Lakes, and exports Fig. 3a/3b summary tables and Fig. 3b.
   - `03_extract_transboundary_lakes.m` → archives split details for all 268 transboundary suitable lakes.
   - `04_single_factor_exclusion_attribution.m` → quantifies single-factor exclusion rates (Supplementary Table 5).
2. **Irradiance Decomposition, Simulation & Validation (`02_pvlib_simulation/`)**
   - Add **PV_LIB Toolbox for MATLAB** to the MATLAB path.
   - `01_decompose_GHI_to_DNI_DHI_2024.m` → decomposes hourly GHI (`SWGDN`) into `DNI` and `DHI` via `pvl_disc`.
   - `02_run_batch_PVpowerAC_2024.m` → invokes `PVpowerAC_2024.m` in parallel across all 8,784 hourly files of 2024.
   - `03_validate_30_operational_sites.m` → validates simulated annual yields against 30 operational FPV plants (`PR = 0.78`) and exports climate-stratified error statistics.
3. **Visualization & Sensitivity (`03_sensitivity_and_figures/`)**
   - `plot_Fig3a_regional_pie.m` → generates Fig. 3a.
   - `plot_FigS2_sensitivity_tornado.m` → generates Supplementary Fig. 2.
   - `compose_NC_figures_one_step.m` → formats and composites all 7 main figures (Figs. 1–7) in Nature Communications style (Arial, NPG palette, 600 DPI).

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
