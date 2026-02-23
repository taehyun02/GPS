function xyzCoords = convertToXYZ(latitudes, longitudes, altitudes)
    % WGS84 타원체 상수
    a = 6378137; % 장반경 (m)
    f = 1 / 298.257223563; % 편평률
    e2 = 2 * f - f^2; % 이심률 제곱

    % 라디안으로 변환
    latRad = deg2rad(latitudes);
    lonRad = deg2rad(longitudes);

    % 반지름 계산
    N = a ./ sqrt(1 - e2 .* sin(latRad).^2);

    % XYZ 좌표 계산
    X = (N + altitudes) .* cos(latRad) .* cos(lonRad);
    Y = (N + altitudes) .* cos(latRad) .* sin(lonRad);
    Z = ((1 - e2) .* N + altitudes) .* sin(latRad);

    % 결과 반환 (열 벡터로 구성된 행렬)
    xyzCoords = [X', Y', Z'];

end

