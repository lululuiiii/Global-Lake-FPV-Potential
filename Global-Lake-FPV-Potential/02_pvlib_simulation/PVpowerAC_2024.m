function PVP = PVpowerAC_2024(fname, base_path)
% PVpowerAC_2024  Coupled thermodynamic-electrical FPV AC power simulation.
%
% Computes hourly AC power output (W) across global HydroLAKES pixels using
% 2024 MERRA-2 atmospheric forcing, ERA5-Land lake mixed-layer temperatures,
% and the Sandia Array Performance Model (First Solar FS-272 + SMA STP30000TL-US-10).

    persistent lon lat lake array_azimuth ModuleParameters Inverter Array

    if isempty(lon)
        fprintf('  Loading static grid and equipment parameters...\n');
        base_data = load(fullfile(base_path, 'lon.mat'));
        lon = base_data.lon;

        base_data = load(fullfile(base_path, 'lat.mat'));
        lat = base_data.lat;

        base_data = load(fullfile(base_path, 'HydroLAKES.mat'));
        lake_data = base_data.lake;
        if ~islogical(lake_data), lake = logical(lake_data); else, lake = lake_data; end

        base_data = load(fullfile(base_path, 'array_azimuth.mat'));
        array_azimuth = base_data.array_azimuth;

        % First Solar FS-272 thin-film PV module parameters (Supplementary Table 1)
        ModuleParameters = struct();
        ModuleParameters.Isc0     = 1.19;
        ModuleParameters.Voc0     = 90.0;
        ModuleParameters.Imp0     = 1.07;
        ModuleParameters.Vmp0     = 67.9;
        ModuleParameters.Ix0      = 1.05;
        ModuleParameters.Ixx0     = 0.85;
        ModuleParameters.AlphaIsc = 0.0004;
        ModuleParameters.AlphaImp = 0.0004;
        ModuleParameters.BetaVoc  = -0.225;
        ModuleParameters.BetaVmp  = -0.2;
        ModuleParameters.mBetaVoc = 0;
        ModuleParameters.mBetaVmp = 0;
        ModuleParameters.n        = 1.452;
        ModuleParameters.Ns       = 116;
        ModuleParameters.a        = [0.9417, 0.06516, -0.02022, 0.00219, -0.0000907];
        ModuleParameters.b        = [1, -0.002438, 0.00031, -0.00001246, 2.11E-07, -1.36E-09];
        ModuleParameters.c        = [1.002, -0.002, -0.5279, -9.615, 1.005, -0.005, 1.112, -0.112];
        ModuleParameters.delT     = 3;
        ModuleParameters.fd       = 1;

        % SMA STP30000TL-US-10 inverter parameters (Supplementary Table 2)
        Inverter = struct();
        Inverter.Vac      = 480;
        Inverter.Pac0     = 30010;
        Inverter.Pdc0     = 30592.27344;
        Inverter.Vdc0     = 720;
        Inverter.Vdcmax   = 800;
        Inverter.Idcmax   = 42.489269;
        Inverter.MPPT_min = 500;
        Inverter.MPPT_max = 800;
        Inverter.C0       = -3.55E-07;
        Inverter.C1       = -0.000019;
        Inverter.C2       = -0.000345;
        Inverter.C3       = -0.000308;
        Inverter.Pnt      = 9.003;
        Inverter.Ps0      = 20;

        % Latitude-dependent optimal tilt angle constrained to 10-40 deg (Supplementary Eq. 1)
        Array.Tilt = min(max(abs(lat) * 0.87 + 3.1, 10), 40);
        Array.Azimuth = reshape(array_azimuth, [], 1);
        Array.Ms = 11;
        Array.Mp = 40;
        Array.a  = -3.56;
        Array.b  = -0.075;
    end

    lake_indices    = find(lake(:));
    latitude        = reshape(lat, [], 1);
    longitude       = reshape(lon, [], 1);
    num_lake_points = length(lake_indices);

    data = load(fullfile(base_path, 'surface incoming shortwave flux', '2024', fname));
    GHI_full = reshape(data.SWGDN, [], 1);

    data = load(fullfile(base_path, 'surface pressure', '2024', fname));
    PresPa_full = reshape(data.PS, [], 1);

    data = load(fullfile(base_path, 'Lake mix-layer temperature', '2024', fname));
    Temp_lake_full = reshape(double(data.lmlt) - 273.15, [], 1);

    data = load(fullfile(base_path, '2m eastward wind', '2024', fname));
    U2M_full = reshape(data.U2M, [], 1);

    data = load(fullfile(base_path, '2m northward wind', '2024', fname));
    V2M_full = reshape(data.V2M, [], 1);
    Wspd_full = sqrt(U2M_full.^2 + V2M_full.^2);

    data = load(fullfile(base_path, 'AC_power', 'DNI', fname));
    DNI_full = reshape(data.DNI, [], 1);

    data = load(fullfile(base_path, 'AC_power', 'DHI', fname));
    DHI_full = reshape(data.DHI, [], 1);

    DNI_full(isnan(DNI_full) | DNI_full < 0) = 0;
    DHI_full(isnan(DHI_full) | DHI_full < 0) = 0;
    invalid_mask = DHI_full > GHI_full & GHI_full > 0;
    DNI_full(invalid_mask & DNI_full > GHI_full) = GHI_full(invalid_mask & DNI_full > GHI_full) * 0.9;
    DHI_full(invalid_mask) = GHI_full(invalid_mask) * 0.8;

    GHI          = GHI_full(lake_indices);
    PresPa       = PresPa_full(lake_indices);
    Temperature  = Temp_lake_full(lake_indices);
    Wspd         = Wspd_full(lake_indices);
    DNI          = DNI_full(lake_indices);
    DHI          = DHI_full(lake_indices);
    lake_lat     = latitude(lake_indices);
    lake_lon     = longitude(lake_indices);
    lake_azimuth = Array.Azimuth(lake_indices);
    lake_tilt    = Array.Tilt(lake_indices);

    invalid_temp = Temperature < -50 | Temperature > 60 | isnan(Temperature);
    if any(invalid_temp)
        default_temp = 15 - 0.6 * (abs(lake_lat(invalid_temp)) - 30);
        Temperature(invalid_temp) = min(max(default_temp, -10), 35);
    end

    Data = datenum(fname(1:end-4), 'yyyymmddHHMMSS');
    Time = repmat(pvl_maketimestruct(Data, 0), num_lake_points, 1);

    SunAz    = zeros(num_lake_points, 1);
    SunEl    = zeros(num_lake_points, 1);
    AppSunEl = zeros(num_lake_points, 1);
    for i = 1:num_lake_points
        loc = pvl_makelocationstruct(lake_lat(i), lake_lon(i));
        [SunAz_t, SunEl_t, AppSunEl_t, ~] = pvl_ephemeris(Time(i), loc, PresPa(i), Temperature(i));
        SunAz(i)    = extract_scalar(SunAz_t);
        SunEl(i)    = extract_scalar(SunEl_t);
        AppSunEl(i) = extract_scalar(AppSunEl_t);
    end

    AppSunEl_clean = min(max(AppSunEl, 0.1), 90);
    AMrel = pvl_relativeairmass(90 - AppSunEl_clean);
    AMrel(isinf(AMrel) | AMrel > 40) = 40;
    AMrel(isnan(AMrel) | AMrel < 1)  = 1;

    AMa = min(max(pvl_absoluteairmass(AMrel, PresPa), 1), 50);

    AOI = pvl_getaoi(lake_tilt, lake_azimuth, 90 - AppSunEl, SunAz);
    AOI_clean = AOI;
    AOI_clean(isnan(AOI_clean) | AOI_clean > 90) = 90;
    AOI_clean(AOI_clean < 0) = 0;

    F1 = min(max(polyval(ModuleParameters.a, AMa), 0.9), 1.2);
    F2 = min(max(polyval(ModuleParameters.b, AOI_clean), 0.9), 1.1);

    Eb = zeros(size(AOI));
    valid_aoi = AOI_clean < 90;
    Eb(valid_aoi) = DNI(valid_aoi) .* cosd(AOI_clean(valid_aoi));

    [~, month]   = datevec(Data);
    EdiffSky     = zeros(num_lake_points, 1);
    EdiffGround  = zeros(num_lake_points, 1);
    water_albedo = zeros(num_lake_points, 1);
    for i = 1:num_lake_points
        EdiffSky(i)     = pvl_isotropicsky(lake_tilt(i), DHI(i));
        water_albedo(i) = calculate_water_albedo(lake_lat(i), lake_lon(i), AppSunEl(i), month);
        EdiffGround(i)  = pvl_grounddiffuse(lake_tilt(i), GHI(i), water_albedo(i));
    end

    E     = Eb + EdiffSky + EdiffGround;
    Ediff = EdiffSky + EdiffGround;

    E0 = 1000;
    SF = 0.98;
    Ee = F1 .* ((Eb .* F2 + ModuleParameters.fd .* Ediff) / E0) * SF;
    Ee(isnan(Ee) | Ee < 0) = 0;
    Ee(Ee > 1.2) = 1.2;

    celltemp = pvl_sapmcelltemp(E, E0, Array.a, Array.b, Wspd, Temperature, ModuleParameters.delT);

    mSAPMResults = pvl_sapm(ModuleParameters, Ee, celltemp);
    mSAPMResults.Vmp = max(0, mSAPMResults.Vmp);
    mSAPMResults.Imp = max(0, mSAPMResults.Imp);
    mSAPMResults.Pmp = max(0, mSAPMResults.Pmp);

    dc_voltage = mSAPMResults.Vmp * Array.Ms;
    dc_power   = mSAPMResults.Pmp * Array.Ms * Array.Mp;

    ACPower = pvl_snlinverter(Inverter, dc_voltage, dc_power);
    zero_power = dc_power <= 0 | isnan(dc_power) | isnan(ACPower);
    ACPower(zero_power) = -Inverter.Pnt;

    PVP_full = NaN(size(latitude));
    PVP_full(lake_indices) = ACPower;
    PVP = reshape(PVP_full, size(lat));
end

function scalar_value = extract_scalar(input_value)
    if isempty(input_value)
        scalar_value = 0;
    elseif isscalar(input_value)
        scalar_value = input_value;
    else
        scalar_value = input_value(1);
    end
end

function albedo = calculate_water_albedo(lat, ~, sun_el, month)
    sun_el_clean = max(1, min(90, sun_el));
    if sun_el_clean >= 45
        base_albedo = 0.05;
    elseif sun_el_clean >= 20
        base_albedo = 0.06 + 0.04 * (45 - sun_el_clean) / 25;
    elseif sun_el_clean >= 10
        base_albedo = 0.10 + 0.08 * (20 - sun_el_clean) / 10;
    else
        base_albedo = 0.18 + 0.12 * (10 - sun_el_clean) / 9;
    end

    abs_lat = abs(lat);
    if abs_lat < 15
        lat_factor = 0.95;
    elseif abs_lat < 35
        lat_factor = 0.98;
    elseif abs_lat < 55
        lat_factor = 1.00;
    elseif abs_lat < 66.5
        lat_factor = 1.08;
    else
        lat_factor = 1.15;
    end

    season_factor = 1.0;
    if abs_lat > 23.5
        if (lat > 0 && month >= 5 && month <= 8) || (lat < 0 && (month <= 2 || month >= 11))
            season_factor = 0.97;
        elseif (lat > 0 && (month == 12 || month <= 2)) || (lat < 0 && month >= 6 && month <= 8)
            season_factor = 1.03;
        end
    end

    albedo = max(0.03, min(0.30, base_albedo * lat_factor * season_factor));
end
