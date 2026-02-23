function HW2_MAIN_XYZ()

    fileNames = {
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0206.nmea",
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_0306.nmea",
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_0406.nmea",
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_0506.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0606.nmea", % 물이 제일 빠르게 들어올 때
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_0706.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0806.nmea",
        % % 만조 포함 : 05:17
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_0906.nmea",
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_1006.nmea",
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_1106.nmea",
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_1206.nmea",
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_1213.nmea",
        % "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_1313.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_1413.nmea",
        % 간조 포함 : 14:48
    };
    
    % 간조와 만조 시간 정의
    timeLowTide = datetime(2024, 12, 15, 14, 48, 0); % 간조 시간
    timeHighTide = datetime(2024, 12, 15, 8, 21, 0); % 만조 시간
    timeRange = minutes(5); % 비교를 위한 시간 범위

   
    % 2. 파일별 데이터 저장을 위한 구조체 초기화
    fileData = struct('latitudes', {}, 'longitudes', {}, 'altitudes', {}, 'hdops', {}, 'utcTimes', {}, 'xyzCoords', {}, 'xyzMean', {});

    % 3. 각 파일 처리
    for i = 1:length(fileNames)
        fileName = fileNames{i};
        fprintf('Parsing NMEA data from file: %s\n', fileName);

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

    % 간조 및 만조 시간 주변 데이터 비교
    compareLowHighTide(fileData, timeLowTide, timeHighTide, timeRange);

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

        results{i, 1} = sprintf('File %d', i);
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
    % visualizeDeviationWithGUI(fileData);
end

function compareLowHighTide(fileData, timeLowTide, timeHighTide, timeRange)
    % 간조 및 만조 시간 설정
    lowTideRange = [timeLowTide - timeRange, timeLowTide + timeRange];
    highTideRange = [timeHighTide - timeRange, timeHighTide + timeRange];

    % 간조 및 만조 데이터 저장
    lowTideData = [];
    highTideData = [];

    % 각 파일에서 간조 및 만조 주변 데이터 필터링
    for i = 1:length(fileData)
        times = fileData(i).utcTimes;
        altitudes = fileData(i).altitudes;
        xyzCoords = fileData(i).xyzCoords;

        % 간조 데이터 추출
        lowIdx = (times >= lowTideRange(1)) & (times <= lowTideRange(2));
        lowTideData = [lowTideData; xyzCoords(lowIdx, :)];

        % 만조 데이터 추출
        highIdx = (times >= highTideRange(1)) & (times <= highTideRange(2));
        highTideData = [highTideData; xyzCoords(highIdx, :)];
    end

    % XYZ 평균 및 표준 편차 계산
    lowTideMean = mean(lowTideData, 1, 'omitnan');
    lowTideStd = std(lowTideData, 0, 1, 'omitnan');
    highTideMean = mean(highTideData, 1, 'omitnan');
    highTideStd = std(highTideData, 0, 1, 'omitnan');

    % 결과 출력
    fprintf('간조 주변 데이터 (XYZ 평균): X=%.2f, Y=%.2f, Z=%.2f\n', lowTideMean);
    fprintf('간조 주변 데이터 (XYZ 표준 편차): X=%.8f, Y=%.8f, Z=%.8f\n', lowTideStd);
    fprintf('만조 주변 데이터 (XYZ 평균): X=%.2f, Y=%.2f, Z=%.2f\n', highTideMean);
    fprintf('만조 주변 데이터 (XYZ 표준 편차): X=%.8f, Y=%.8f, Z=%.8f\n', highTideStd);

    % 시각화
    figure('Name', '간조 및 만조 비교', 'Position', [100, 100, 800, 400]);
    subplot(1, 2, 1);
    bar([lowTideMean; highTideMean]);
    set(gca, 'XTickLabel', {'Low Tide', 'High Tide'});
    title('XYZ 평균 비교');
    ylabel('값');
    legend('X', 'Y', 'Z');

    subplot(1, 2, 2);
    bar([lowTideStd; highTideStd]);
    set(gca, 'XTickLabel', {'Low Tide', 'High Tide'});
    title('XYZ 표준 편차 비교');
    ylabel('값');
    legend('X', 'Y', 'Z');
end
