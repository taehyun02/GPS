function HW1_MAIN()
    % 메인 함수: 여러 NMEA 로그 파일을 읽고 데이터를 처리 및 시각화합니다.

    % 1. NMEA 로그 파일 경로 배열
    Rtap2U = {
        "C:\Users\1004t\주요문서\GPS\RTAP2U\NMEA\A.nmea",
        "C:\Users\1004t\주요문서\GPS\RTAP2U\NMEA\B.nmea",
        "C:\Users\1004t\주요문서\GPS\RTAP2U\NMEA\C.nmea",
        "C:\Users\1004t\주요문서\GPS\RTAP2U\NMEA\D.nmea"
    };
    
    Android = {
        "C:\Users\1004t\주요문서\GPS\Android\A.nmea",
        "C:\Users\1004t\주요문서\GPS\Android\B.nmea",
        "C:\Users\1004t\주요문서\GPS\Android\C.nmea",
        "C:\Users\1004t\주요문서\GPS\Android\D.nmea"

    };

    Iphone = {

        "C:\Users\1004t\주요문서\GPS\Iphone\A.log",
        "C:\Users\1004t\주요문서\GPS\Iphone\B.log",
        "C:\Users\1004t\주요문서\GPS\Iphone\C.log",
        "C:\Users\1004t\주요문서\GPS\Iphone\D.log"
    };

    fileNames = Rtap2U ;
    
    % 2. 파일별 데이터 저장을 위한 구조체 초기화
    fileData = struct('filename',{},'latitudes', {}, 'longitudes', {}, 'altitudes', {}, 'hdops', {}, 'utcTimes', {}, 'xyzCoords', {}, 'xyzMean', {});
    % 3. 각 파일 처리
    for i = 1:length(fileNames)
        fileName = fileNames{i};
        [~, name, ~] = fileparts(fileName); % 파일명 추출 (확장자 제외)
        
        fileData(i).filename = name;

        fprintf('Parsing NMEA data from file: %s\n', name);

        % 3.1 데이터 파싱
        parsedData = ReadNMEA(fileName);
        if isempty(parsedData)
            warning('파일에서 데이터를 읽을 수 없습니다: %s', fileName);
            continue;
        end

        % 3.2 데이터 저장 및 검증
        rawLatitudes = [parsedData.latitude];
        rawLongitudes = [parsedData.longitude];
        rawAltitudes = [parsedData.altitude];
        rawHdops = str2double([parsedData.hdop]);

        % 유효 데이터 필터링
        validIdx = ~isnan(rawLatitudes) & ~isnan(rawLongitudes) & ~isnan(rawAltitudes);
        if ~any(validIdx)
            warning('파일 %d에서 유효한 데이터가 없습니다.', i);
            continue;
        end

        % 유효 데이터만 저장
        fileData(i).latitudes = rawLatitudes(validIdx);
        fileData(i).longitudes = rawLongitudes(validIdx);
        fileData(i).altitudes = rawAltitudes(validIdx);
        fileData(i).hdops = rawHdops;
        fileData(i).utcTimes = [parsedData(validIdx).utcTime];
        fileData(i).xyzCoords = convertToXYZ(fileData(i).latitudes, fileData(i).longitudes, fileData(i).altitudes);

        % XYZ 평균값 계산 (NaN 제거 후 계산)
        fileData(i).xyzMean = mean(fileData(i).xyzCoords, 1, 'omitnan');
    end

    % GUI 창 생성
    fig = uifigure('Name', 'NMEA Data Summary', 'Position', [100, 100, 600, 500]);

    % 결과를 저장할 셀 배열 초기화
    results = cell(length(fileData), 7);

    % 4. 평균값 계산 및 출력
    for i = 1:length(fileData)
        if isempty(fileData(i).latitudes)
            results{i, 1} = sprintf('File %d', i);
            results{i, 2:end} = {'N/A', 'N/A', 'N/A', 'N/A', 'N/A', 'N/A'};
            continue;
        end

        avgLatitude = mean(fileData(i).latitudes, 'omitnan');
        avgLongitude = mean(fileData(i).longitudes, 'omitnan');
        avgAltitude = mean(fileData(i).altitudes, 'omitnan');
        avgX = fileData(i).xyzMean(1);
        avgY = fileData(i).xyzMean(2);
        avgZ = fileData(i).xyzMean(3);
        name = fileData(i).filename;

        results{i, 1} = sprintf('%s',name );
        results{i, 2} = sprintf('%.6f', avgLatitude);
        results{i, 3} = sprintf('%.6f', avgLongitude);
        results{i, 4} = sprintf('%.2f', avgAltitude);
        results{i, 5} = sprintf('%.2f', avgX);
        results{i, 6} = sprintf('%.2f', avgY);
        results{i, 7} = sprintf('%.2f', avgZ);
    end

    % 결과를 테이블 형식으로 표시
    uitable(fig, 'Data', results, 'ColumnName', {'File', 'Latitude', 'Longitude', 'Altitude (m)', 'X (m)', 'Y (m)', 'Z (m)'}, ...
            'Position', [50, 50, 500, 400]);

    % 시각화 함수 호출
    visualizeData(fileData);
    visualizeDeviationWithGUI(fileData);
    calculateFileDistances(fileData);
    calculatePolygonArea(fileData);

end

function calculateFileDistances(fileData)
    % TrueData
    truedata = [44.9, 61.9]; % TrueData (1번 원소, 2번 원소)

    % 각 파일의 중심 좌표 추출
    numFiles = length(fileData);
    if numFiles < 2
        warning('파일이 2개 미만이므로 거리 계산을 수행할 수 없습니다.');
        return;
    end

    % 파일별 xyzMean 추출
    means = cell2mat(arrayfun(@(f) f.xyzMean, fileData, 'UniformOutput', false)');

    % 파일 간 거리 계산
    distances = zeros(numFiles, 1); % 파일 간 거리 저장
    for i = 1:numFiles
        j = mod(i, numFiles) + 1; % 다음 파일 (1 → 2, 2 → 3, ..., n → 1)
        distances(i) = norm(means(i, :) - means(j, :)); % 유클리드 거리
    end

    % 결과 출력: 각 파일 간 거리
    fprintf('\n파일 간 거리 (m):\n');
    for i = 1:numFiles
        j = mod(i, numFiles) + 1; % 다음 파일
        fprintf('%s ↔ %s: %.2f m\n', fileData(i).filename, fileData(j).filename, distances(i));
    end

    % 트루데이터와 비교
    fprintf('\n실제 줄자로 측량한 값과 비교 결과:\n');
    for i = 1:numFiles
        if mod(i, 2) == 1
            % 첫 번째, 세 번째 줄은 TrueData의 첫 번째 원소와 비교
            trueDiff = abs(distances(i) - truedata(1));
            fprintf('%s ↔ %s 거리: %.2f m (TrueData[1]: %.2f, 차이: %.2f m)\n', ...
                fileData(i).filename, fileData(mod(i, numFiles) + 1).filename, distances(i), truedata(1), trueDiff);
        else
            % 두 번째, 네 번째 줄은 TrueData의 두 번째 원소와 비교
            trueDiff = abs(distances(i) - truedata(2));
            fprintf('%s ↔ %s 거리: %.2f m (TrueData[2]: %.2f, 차이: %.2f m)\n', ...
                fileData(i).filename, fileData(mod(i, numFiles) + 1).filename, distances(i), truedata(2), trueDiff);
        end
    end
end

function calculatePolygonArea(fileData)
    % 4개의 평균 좌표를 추출
    numFiles = length(fileData);
    if numFiles ~= 4
        warning('4개의 파일 데이터가 필요합니다.');
        return;
    end

    % 각 파일의 평균 좌표 추출
    avgCoords = cell2mat(arrayfun(@(f) f.xyzMean, fileData, 'UniformOutput', false)');

    % 기준점을 첫 번째 점으로 설정
    P0 = avgCoords(1, :);

    % 면적 계산
    totalArea = 0;
    for i = 2:(numFiles - 1)
        % 현재 삼각형: P0, P[i], P[i+1]
        P1 = avgCoords(i, :);
        P2 = avgCoords(i + 1, :);

        % 벡터 계산
        v1 = P1 - P0;
        v2 = P2 - P0;

        % 삼각형의 넓이 계산
        crossProduct = cross(v1, v2);
        area = 0.5 * norm(crossProduct);

        % 면적 누적
        totalArea = totalArea + area;
    end

    % 출력
    fprintf('4개의 점으로 만든 면적의 넓이: %.2f m^2\n', totalArea);
end

