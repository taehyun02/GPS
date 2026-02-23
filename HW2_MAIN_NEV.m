function HW2_MAIN_NEV()
    % 메인 함수: 모든 데이터를 참값과 비교하고 NEV 시간 추이 및 RMSE 시각화
    fileNames = {
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0206.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0306.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0406.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0506.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0606.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0706.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0806.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0906.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_1006.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_1106.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_1206.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_1213.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_1313.nmea",
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_1413.nmea",
    };

    % 데이터 저장 구조체 초기화
    fileData = struct('Time', {}, 'NEV', {});
    allNEV = [];  % 모든 파일의 NEV 값을 누적 저장
    allTimes = []; % 시간 누적 저장
    allXYZ = [];
    % 데이터 읽기 및 처리
    for i = 1:length(fileNames)
        fprintf('Parsing NMEA data from file: %s\n', fileNames{i});
        parsedData = ReadNMEA(fileNames{i});

        % 유효 데이터 필터링
        rawLatitudes = [parsedData.latitude];
        rawLongitudes = [parsedData.longitude];
        rawAltitudes = [parsedData.altitude];
        validIdx = ~isnan(rawLatitudes) & ~isnan(rawLongitudes) & ~isnan(rawAltitudes);
        
        xyzCoords = convertToXYZ(rawLatitudes(validIdx), rawLongitudes(validIdx), rawAltitudes(validIdx));
        allXYZ = [allXYZ; xyzCoords];
        assignin("base","allXYZ",allXYZ)
        times = [parsedData(validIdx).utcTime]; % 시간 정보
        % 참값 계산: 첫 파일의 10분 동안 평균값
        if i == 1
            % 시작 시간
            startTime = times(1);
            endTime = startTime + minutes(10); % 10분 후까지의 시간 설정
            
            % 10분 이내 데이터 필터링
            idx10Min = times >= startTime & times <= endTime;
            if ~any(idx10Min)
                error('첫 파일에서 10분 이내의 데이터가 없습니다.');
            end
        
            % 필터링된 좌표만 평균 계산
            trueXYZ = mean(xyzCoords(idx10Min, :), 1, 'omitnan');
            fprintf('참값 (File 1 10분 평균 XYZ): [X] %.2f, [Y] %.2f, [Z] %.2f\n', ...
                    trueXYZ(1), trueXYZ(2), trueXYZ(3));
        end


        % NEV 오차 계산
        for j = 1:size(xyzCoords, 1)
            nev = xyz2topo(trueXYZ, xyzCoords(j, :)); % NEV 변환
            fileData(i).Time(j) = times(j); % 시간 저장
            fileData(i).NEV(j, :) = nev;   % NEV 값 저장

            % 전체 데이터 누적
            allTimes = [allTimes; times(j)];
            allNEV = [allNEV; nev];
        end

    end
    assignin("base","allTimes",allTimes);
    assignin("base","allNEV", allNEV);
    assignin("base","allXYZ", allXYZ);
    assignin("base","trueXYZ",trueXYZ);

    % 전체 NEV 시각화 및 시간별 RMSE 계산
    visualizeNEVTimeSeries(allTimes, allNEV);
    calculateRMSEOverTime(allTimes, allNEV);
    
    
    analyzeTideNEV(allNEV, allTimes);
    analyzeTideXYZ(allXYZ,allTimes,trueXYZ)
end

%% NEV 시간 시각화 함수
function visualizeNEVTimeSeries(times, nevData)
    % NEV 시간 추이 꺾은선 그래프
    figure('Name', 'NEV 시간 추이 분석', 'Position', [100, 100, 1200, 600]);

    % 시간 정렬
    [times, idx] = sort(times); % 시간 순서대로 정렬
    nevData = nevData(idx, :);

    % N 그래프
    subplot(3, 1, 1);
    plot(times, nevData(:, 1) * 100, 'r', 'LineWidth', 1.5);
    title('N (North) 오차 추이');
    ylabel('오차 (cm)');
    ylim([-10 10]); 
    grid on;

    % E 그래프
    subplot(3, 1, 2);
    plot(times, nevData(:, 2) * 100, 'g', 'LineWidth', 1.5);
    title('E (East) 오차 추이');
    ylabel('오차 (cm)');
    ylim([-10 10]); 
    grid on;

    % V 그래프
    subplot(3, 1, 3);
    plot(times, nevData(:, 3) * 100, 'b', 'LineWidth', 1.5);
    title('V (Vertical) 오차 추이');
    xlabel('시간');
    ylabel('오차 (cm)');
    ylim([-10 10]); 
    grid on;

    sgtitle('시간에 따른 NEV 오차 변화');
end

%% 시간별 RMSE 계산 및 시각화 함수
function calculateRMSEOverTime(times, nevData)
    % 시간 단위로 RMSE 계산
    uniqueTimes = unique(times);
    uniqueTimes = sort(uniqueTimes); % 시간 정렬 추가

    rmseN = zeros(length(uniqueTimes), 1);
    rmseE = zeros(length(uniqueTimes), 1);
    rmseV = zeros(length(uniqueTimes), 1);

    for i = 1:length(uniqueTimes)
        tIdx = times == uniqueTimes(i);
        nData = nevData(tIdx, 1);
        eData = nevData(tIdx, 2);
        vData = nevData(tIdx, 3);

        rmseN(i) = sqrt(mean(nData.^2));
        rmseE(i) = sqrt(mean(eData.^2));
        rmseV(i) = sqrt(mean(vData.^2));
    end

    % RMSE 시각화
    figure('Name', '시간별 RMSE 추이', 'Position', [100, 100, 1200, 600]);
    hold on; grid on;
    plot(uniqueTimes, rmseN * 100, 'r-', 'LineWidth', 1.5, 'DisplayName', 'N 방향 RMSE');
    plot(uniqueTimes, rmseE * 100, 'g-', 'LineWidth', 1.5, 'DisplayName', 'E 방향 RMSE');
    plot(uniqueTimes, rmseV * 100, 'b-', 'LineWidth', 1.5, 'DisplayName', 'V 방향 RMSE');
    xlabel('시간');
    ylabel('RMSE (cm)');
    title('시간별 RMSE 추이');
    legend('show');
    datetick('x', 'HH:MM', 'keeplimits');
    hold off;
end

function analyzeTideNEV(allNEV, allTimes)

    timeHighTide = datetime(2024, 12, 15, 8, 17, 0); % 만조 시간
    timeLowTide = datetime(2024, 12, 15, 14, 48, 0); % 간조 시간

    % 시간 전후 5분 범위 설정
    timeRange = minutes(5);
    highTideRange = [timeHighTide - timeRange, timeHighTide + timeRange];
    lowTideRange = [timeLowTide - timeRange, timeLowTide + timeRange];
    
    % 만조 시간 전후 NEV 수집
    highIdx = (allTimes >= highTideRange(1)) & (allTimes <= highTideRange(2));
    highTideNEV = allNEV(highIdx, :);
    
    % 간조 시간 전후 NEV 수집
    lowIdx = (allTimes >= lowTideRange(1)) & (allTimes <= lowTideRange(2));
    lowTideNEV = allNEV(lowIdx, :);
    
    % 평균 및 표준편차 계산
    highMean = mean(highTideNEV, 1, 'omitnan');
    highStd = std(highTideNEV, 0, 1, 'omitnan');
    lowMean = mean(lowTideNEV, 1, 'omitnan');
    lowStd = std(lowTideNEV, 0, 1, 'omitnan');
    
    % RMSE 계산
    highRMSE = sqrt(mean(highTideNEV.^2, 1, 'omitnan'));
    lowRMSE = sqrt(mean(lowTideNEV.^2, 1, 'omitnan'));
    
    % 결과 출력
    fprintf('\n만조 전후 5분 NEV 분석 결과:\n');
    fprintf('평균: N=%.4f, E=%.4f, V=%.4f\n', highMean);
    fprintf('표준편차: N=%.4f, E=%.4f, V=%.4f\n', highStd);
    fprintf('RMSE: N=%.4f, E=%.4f, V=%.4f\n', highRMSE);
    
    fprintf('\n간조 전후 5분 NEV 분석 결과:\n');
    fprintf('평균: N=%.4f, E=%.4f, V=%.4f\n', lowMean);
    fprintf('표준편차: N=%.4f, E=%.4f, V=%.4f\n', lowStd);
    fprintf('RMSE: N=%.4f, E=%.4f, V=%.4f\n', lowRMSE);
    
    % 시각화: NEV 값 히스토그램
    figure('Name', 'NEV Histogram - High Tide vs Low Tide');
    subplot(2, 1, 1);
    histogram(highTideNEV(:, 1), 'BinWidth', 0.001, 'FaceColor', 'r');
    hold on;
    histogram(highTideNEV(:, 2), 'BinWidth', 0.001, 'FaceColor', 'g');
    histogram(highTideNEV(:, 3), 'BinWidth', 0.001, 'FaceColor', 'b');
    title('만조 전후 5분 NEV 히스토그램');
    xlabel('값');
    ylabel('빈도');
    legend('North', 'East', 'Vertical');
    grid on;
    
    subplot(2, 1, 2);
    histogram(lowTideNEV(:, 1), 'BinWidth', 0.001, 'FaceColor', 'r');
    hold on;
    histogram(lowTideNEV(:, 2), 'BinWidth', 0.001, 'FaceColor', 'g');
    histogram(lowTideNEV(:, 3), 'BinWidth', 0.001, 'FaceColor', 'b');
    title('간조 전후 5분 NEV 히스토그램');
    xlabel('값');
    ylabel('빈도');
    legend('North', 'East', 'Vertical');
    grid on;
end


function analyzeTideXYZ(allXYZ, allTimes, trueXYZ)
    % 만조 및 간조 시간 정의
    timeHighTide = datetime(2024, 12, 15, 8, 17, 0); % 만조 시간
    timeLowTide = datetime(2024, 12, 15, 14, 48, 0); % 간조 시간

    % 시간 전후 5분 범위 설정
    timeRange = minutes(5);
    highTideRange = [timeHighTide - timeRange, timeHighTide + timeRange];
    lowTideRange = [timeLowTide - timeRange, timeLowTide + timeRange];

    % 크기 확인
    if size(allXYZ, 1) ~= length(allTimes)
        error('allXYZ와 allTimes의 길이가 일치하지 않습니다.');
    end

    % 만조 시간 전후 XYZ 데이터 수집
    highIdx = (allTimes >= highTideRange(1)) & (allTimes <= highTideRange(2));
    highTideXYZ = allXYZ(highIdx, :);

    % 간조 시간 전후 XYZ 데이터 수집
    lowIdx = (allTimes >= lowTideRange(1)) & (allTimes <= lowTideRange(2));
    lowTideXYZ = allXYZ(lowIdx, :);

    % 데이터 유효성 검사
    if isempty(highTideXYZ)
        warning('만조 시간 전후 5분의 XYZ 데이터가 없습니다.');
        highTideXYZ = nan(1, size(allXYZ, 2));
    end

    if isempty(lowTideXYZ)
        warning('간조 시간 전후 5분의 XYZ 데이터가 없습니다.');
        lowTideXYZ = nan(1, size(allXYZ, 2));
    end

    % XYZ 오차 계산
    highTideErrors = highTideXYZ - trueXYZ;
    lowTideErrors = lowTideXYZ - trueXYZ;

    % 평균 및 표준편차 계산
    highMean = mean(highTideErrors, 1, 'omitnan');
    highStd = std(highTideErrors, 0, 1, 'omitnan');
    lowMean = mean(lowTideErrors, 1, 'omitnan');
    lowStd = std(lowTideErrors, 0, 1, 'omitnan');

    % RMSE 계산
    highRMSE = sqrt(mean(highTideErrors.^2, 1, 'omitnan'));
    lowRMSE = sqrt(mean(lowTideErrors.^2, 1, 'omitnan'));

    % 결과 출력
    fprintf('\n만조 전후 5분 XYZ 분석 결과:\n');
    fprintf('평균 오차: X=%.4f, Y=%.4f, Z=%.4f\n', highMean);
    fprintf('표준편차: X=%.4f, Y=%.4f, Z=%.4f\n', highStd);
    fprintf('RMSE: X=%.4f, Y=%.4f, Z=%.4f\n', highRMSE);

    fprintf('\n간조 전후 5분 XYZ 분석 결과:\n');
    fprintf('평균 오차: X=%.4f, Y=%.4f, Z=%.4f\n', lowMean);
    fprintf('표준편차: X=%.4f, Y=%.4f, Z=%.4f\n', lowStd);
    fprintf('RMSE: X=%.4f, Y=%.4f, Z=%.4f\n', lowRMSE);

    % 시각화: XYZ 오차 히스토그램
    figure('Name', 'XYZ Histogram - High Tide vs Low Tide');
    subplot(2, 1, 1);
    histogram(highTideErrors(:, 1), 'BinWidth', 0.01, 'FaceColor', 'r');
    hold on;
    histogram(highTideErrors(:, 2), 'BinWidth', 0.01, 'FaceColor', 'g');
    histogram(highTideErrors(:, 3), 'BinWidth', 0.01, 'FaceColor', 'b');
    title('만조 전후 5분 XYZ 오차 히스토그램');
    xlabel('오차 (m)');
    ylabel('빈도');
    legend('X', 'Y', 'Z');
    grid on;

    subplot(2, 1, 2);
    histogram(lowTideErrors(:, 1), 'BinWidth', 0.01, 'FaceColor', 'r');
    hold on;
    histogram(lowTideErrors(:, 2), 'BinWidth', 0.01, 'FaceColor', 'g');
    histogram(lowTideErrors(:, 3), 'BinWidth', 0.01, 'FaceColor', 'b');
    title('간조 전후 5분 XYZ 오차 히스토그램');
    xlabel('오차 (m)');
    ylabel('빈도');
    legend('X', 'Y', 'Z');
    grid on;
end
