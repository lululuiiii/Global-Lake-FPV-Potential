%% 01_decompose_GHI_to_DNI_DHI_2024.m
% Decomposes hourly MERRA-2 Global Horizontal Irradiance (SWGDN, W/m^2) into
% Direct Normal Irradiance (DNI) and Diffuse Horizontal Irradiance (DHI)
% across global HydroLAKES grid cells for 2024 using the DISC model (PV_LIB).

clear; clc;

base_path = fullfile('.', 'data', 'pvlib_inputs');
ghi_dir   = fullfile(base_path, 'surface incoming shortwave flux', '2024');
pres_dir  = fullfile(base_path, 'surface pressure', '2024');
dni_dir   = fullfile(base_path, 'AC_power', 'DNI');
dhi_dir   = fullfile(base_path, 'AC_power', 'DHI');

if ~exist(dni_dir, 'dir'), mkdir(dni_dir); end
if ~exist(dhi_dir, 'dir'), mkdir(dhi_dir); end

lon_data  = load(fullfile(base_path, 'lon.mat'));
lat_data  = load(fullfile(base_path, 'lat.mat'));
lake_data = load(fullfile(base_path, 'HydroLAKES.mat'));

lon  = lon_data.lon;
lat  = lat_data.lat;
lake = logical(lake_data.lake);

grid_size  = size(lat);
lake_idx   = find(lake(:));
lake_lat   = lat(lake_idx);
lake_lon   = lon(lake_idx);
num_points = numel(lake_idx);

file_list = dir(fullfile(ghi_dir, '*.mat'));
fprintf('Found %d hourly GHI files for 2024.\n', numel(file_list));

if isempty(gcp('nocreate'))
    parpool('local');
end

parfor f = 1:numel(file_list)
    fname = file_list(f).name;
    try
        s_ghi  = load(fullfile(ghi_dir, fname));
        s_pres = load(fullfile(pres_dir, fname));

        GHI_vec  = double(s_ghi.SWGDN(lake_idx));
        Pres_vec = double(s_pres.PS(lake_idx));

        GHI_vec(isnan(GHI_vec) | GHI_vec < 0) = 0;
        Pres_vec(isnan(Pres_vec) | Pres_vec <= 0) = 101325;

        dt_num = datenum(fname(1:end-4), 'yyyymmddHHMMSS');
        [yr, mo, dy] = datevec(dt_num);
        doy = pvl_date2doy(yr, mo, dy);
        time_struct = pvl_maketimestruct(dt_num, 0);

        SunZen = zeros(num_points, 1);
        for i = 1:num_points
            loc = pvl_makelocationstruct(lake_lat(i), lake_lon(i));
            [~, ~, AppSunEl, ~] = pvl_ephemeris(time_struct, loc, Pres_vec(i), 15);
            if isscalar(AppSunEl)
                SunZen(i) = 90 - AppSunEl;
            else
                SunZen(i) = 90 - AppSunEl(1);
            end
        end

        [DNI_vec, ~] = pvl_disc(GHI_vec, SunZen, doy, Pres_vec);
        DNI_vec(isnan(DNI_vec) | DNI_vec < 0 | SunZen >= 90 | GHI_vec <= 0) = 0;

        cosZ = max(0, cosd(SunZen));
        DHI_vec = GHI_vec - DNI_vec .* cosZ;
        DHI_vec(isnan(DHI_vec) | DHI_vec < 0 | SunZen >= 90 | GHI_vec <= 0) = 0;

        DNI_full = NaN(grid_size);
        DHI_full = NaN(grid_size);
        DNI_full(lake_idx) = DNI_vec;
        DHI_full(lake_idx) = DHI_vec;

        save_irradiance(fullfile(dni_dir, fname), 'DNI', DNI_full);
        save_irradiance(fullfile(dhi_dir, fname), 'DHI', DHI_full);
    catch ME
        fprintf('  [Failed] %s: %s\n', fname, ME.message);
    end
end

delete(gcp('nocreate'));
fprintf('Hourly GHI -> DNI/DHI decomposition completed.\n');

function save_irradiance(filepath, varname, data)
    S.(varname) = data;
    save(filepath, '-struct', 'S');
end
