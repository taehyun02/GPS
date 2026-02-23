function HW2_MAIN_ELEVATION
    
    % 여러 NMEA 파일에서 GPGSV 메시지 처리 및 고도별 SNR 분석
    elevationData = struct(); % 위성별 고도각 및 SNR 저장용 구조체

    % 파일 경로 설정
    filePaths = {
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
   
   
    TimeData = datetime.empty;

    % 데이터 수집
    for fileIdx = 1:length(filePaths)
        filePath = filePaths{fileIdx};
        fprintf('Processing file: %s\n', filePath);

        fileID = fopen(filePath, 'r');
        if fileID == -1
            warning('파일을 열 수 없습니다: %s', filePath);
            continue;
        end

        currentTime = ""; % 현재 시간 초기화
        lineNumber = 0;

        while ~feof(fileID)
            line = strtrim(fgetl(fileID));
            lineNumber = lineNumber + 1;
            % 여러 문장이 섞여 있는 경우 분리
            if contains(line, '$') && count(line, '$') > 1
                sentences = strsplit(line, '$');
                sentences = strcat('$', strtrim(sentences(~cellfun('isempty', sentences))));
            else
                sentences = {line};
            end
            
            for k = 1:length(sentences)
                sentence = sentences{k};

                % 시간 정보 추출 (GNRMC)
                if startsWith(sentence, '$GNRMC')
                    tokens = split(sentence, ',');
                   
                    currentTime = tokens{2};
                    currentTime = datetime(currentTime, 'InputFormat', 'HHmmss.SS');
                    TimeData(end+1) = currentTime;
                    processedPRNs = struct(); % 새로운 시간 시작 시 초기화
                   
                end

                % GPGSV 메시지에서 고도각 및 SNR 추출
                if startsWith(sentence, '$GPGSV')
                    tokens = split(sentence, ',');
                
                    for i = 5:4:length(tokens)-3
                        try
                            prn = tokens{i};                      % PRN 번호
                            elevation = str2double(tokens{i+1});  % 고도각
                            snr = str2double(tokens{i+3});        % SNR 값
                            azimuth = str2double(tokens{i+2});    % 방위각
                
                            % SNR 값이 NaN이거나 고도각이 NaN이면 무시
                            if isnan(snr) || isnan(elevation) || isnan(azimuth) || elevation <= 0
                                continue;
                            end
                
                            % PRN 번호 유효성 검사 및 필드 이름 생성
                            if ~isempty(prn)
                                % PRN 번호를 'G'로 시작하는 필드 이름으로 변환
                                prnField = matlab.lang.makeValidName(['G', prn]);
                
                                % 동일 PRN에서 첫 번째 데이터만 처리
                                if isfield(processedPRNs, prnField)
                                    continue;
                                else
                                    processedPRNs.(prnField) = true;
                                end
                
                                % PRN 번호에 해당하는 필드가 없으면 초기화
                                if ~isfield(elevationData, prnField)
                                    elevationData.(prnField) = struct('Elevation', [], 'SNR', [], 'Azimuth', []);
                                end
                
                                % 유효한 고도와 SNR 값만 저장
                                elevationData.(prnField).Elevation(end+1) = elevation;
                                elevationData.(prnField).SNR(end+1) = snr;
                                elevationData.(prnField).Azimuth(end+1) = azimuth;
                            end
                
                        catch
                            fprintf('데이터 처리 중 오류 발생. 건너뜀.\n');
                            continue;
                        end
                    end
                end

            end
        end
        fclose(fileID);
    end

    % 데이터 정렬
    elevationData = sortPRNFields(elevationData);

    assignin("base","elevationData",elevationData)
    assignin("base","currentTime",TimeData)

    % 고도 구간별 SNR 분석
    analyzeSNRByElevation(elevationData);

    % 고도별 SNR 값을 반환하는 함수 (1도 단위)
    getSNRByElevation(elevationData);
    
    % PRN별 고도각과 SNR 상관성 시각화
    calculateAndVisualizeCorrelation(elevationData);
  

end

%% 고도 범위에 따른 SNR 평균 분석 함수 (15도 단위 세분화)
function analyzeSNRByElevation(elevationData)
    % 고도 범위 초기화
    elevationRanges = [0 15; 15 30; 30 45; 45 60; 60 75; 75 90];
    rangeLabels = {'0°-15°', '15°-30°', '30°-45°', '45°-60°', '60°-75°', '75°-90°'};
    rangeSNR = cell(1, size(elevationRanges, 1)); % 각 범위별 SNR 저장

    % 위성별 데이터를 고도 범위에 따라 그룹화
    prnList = fieldnames(elevationData);
    for i = 1:length(prnList)
        prn = prnList{i};
        elevation = elevationData.(prn).Elevation;
        snr = elevationData.(prn).SNR;

        % 각 범위별로 SNR 값을 저장
        for j = 1:size(elevationRanges, 1)
            lowerBound = elevationRanges(j, 1);
            upperBound = elevationRanges(j, 2);
            rangeSNR{j} = [rangeSNR{j}, snr(elevation >= lowerBound & elevation < upperBound)];
        end
    end

    % 고도 범위별 SNR 평균 계산
    avgSNR = cellfun(@(x) mean(x, 'omitnan'), rangeSNR);

    % 결과 시각화
    figure('Name', '고도에 따른 SNR 분석 (15도 단위)', 'Position', [100, 100, 800, 400]);
    bar(avgSNR, 'FaceColor', [0.2, 0.6, 0.8]); % 막대 그래프 색상 지정
    set(gca, 'XTickLabel', rangeLabels);
    ylabel('평균 SNR (dB)');
    title('고도각에 따른 평균 SNR 값 (15도 단위)');
    grid on;
end

%% 고도별 SNR 값을 반환하는 함수 (1도 단위)
function snrByElevation = getSNRByElevation(elevationData)
    % 고도 각도 1° ~ 90°까지 초기화
    snrByElevation = struct();
    for d = 1:90
        fieldName = sprintf('degree_%d', d); % 필드 이름 생성
        snrByElevation.(fieldName) = struct('SNR', [], 'Azimuth', []);
    end
    
    % PRN별 데이터를 고도각에 따라 분류
    prnList = fieldnames(elevationData);
    for i = 1:length(prnList)
        prn = prnList{i};
        elevation = elevationData.(prn).Elevation; % 고도각 데이터
        snr = elevationData.(prn).SNR;            % SNR 데이터
        azimuth = elevationData.(prn).Azimuth;    % 방위각 데이터

        for j = 1:length(elevation)
            if ~isnan(elevation(j)) && ~isnan(snr(j)) % 유효한 데이터만 처리
                degree = floor(elevation(j)); % 고도각을 내림하여 정수로 만듦
                if degree >= 1 && degree <= 90 % 1° ~ 90° 범위 확인
                    fieldName = sprintf('degree_%d', degree);
                    snrByElevation.(fieldName).SNR(end+1) = snr(j); % SNR 저장
                    snrByElevation.(fieldName).Azimuth(end+1) = azimuth(j);
                end
            end
        end
    end
    assignin("base","snrByElevation",snrByElevation);

    % 결과 출력: 각 고도각별 데이터 개수
    fprintf('고도각별 SNR 값 개수:\n');
    for d = 1:90
        fieldName = sprintf('degree_%d', d);
        fprintf('%2d°: %d개 데이터\n', d, length(snrByElevation.(fieldName).SNR));
    end
    
    allElevations = 10:78;
    excludeElevations = [27, 42];
    specificElevations = setdiff(allElevations, excludeElevations);

    % 고도각별 SNR 값 구조체를 CSV 파일로 저장
    % exportSNRToCSV(snrByElevation, 'filteredElevations.csv', specificElevations);
    
    % 27 42도만 시각화
    % visualizeAzimuthDistributionByElevation(snrByElevation,[27,42]);
    

    visualizeAzimuthDistributionByElevation(snrByElevation);

end

function exportSNRToCSV(snrByElevation, fileName, specificElevations)
    % snrByElevation: 고도각별 SNR 데이터 구조체
    % fileName: 저장할 CSV 파일 이름
    % specificElevations: 추출하고자 하는 고도각 배열 (예: [27, 42])

    % 고도각 및 SNR 데이터를 저장할 배열 초기화
    data = []; % 고도각과 SNR을 저장할 빈 배열 초기화

    % 입력된 각도에 해당하는 데이터만 추출
    for i = 1:length(specificElevations)
        degree = specificElevations(i); % 원하는 각도
        fieldName = sprintf('degree_%d', degree);
        
        % 구조체에 해당 각도가 있는지 확인
        if isfield(snrByElevation, fieldName)
            snrValues = snrByElevation.(fieldName).SNR; % SNR 값 가져오기
            if ~isempty(snrValues)
                % 고도각과 SNR 값을 결합해 저장
                data = [data; repmat(degree, numel(snrValues), 1), snrValues(:)]; %#ok<AGROW>
            end
        end
    end

    % 데이터가 비어 있는지 확인
    if isempty(data)
        warning('선택한 고도각에 해당하는 데이터가 없습니다.');
        return;
    end

    % 테이블 생성
    snrTable = array2table(data, 'VariableNames', {'Elevation', 'SNR'});

    % CSV 파일로 저장
    writetable(snrTable, fileName);
    fprintf('선택한 고도각 데이터가 %s 파일로 저장되었습니다.\n', fileName);
end


function calculateAndVisualizeCorrelation(elevationData)
    % PRN 목록 가져오기
    prnList = fieldnames(elevationData);
    numPRNs = length(prnList);

    % 상관계수 저장 변수
    correlationCoefficients = nan(1, numPRNs);

    % 각 PRN에 대해 상관계수 계산
    for i = 1:numPRNs
        prn = prnList{i};
        elevation = elevationData.(prn).Elevation; % 고도각 데이터
        snr = elevationData.(prn).SNR;            % SNR 데이터

        % 유효한 데이터만 사용
        validIdx = ~isnan(elevation) & ~isnan(snr);
        elevation = elevation(validIdx);
        snr = snr(validIdx);

        % 데이터 부족 처리
        if sum(validIdx) < 5
            fprintf('PRN %s: 데이터 부족으로 상관계수 계산 불가.\n', prn);
            correlationCoefficients(i) = NaN;
            continue;
        end

        % 상수 데이터 확인
        if isscalar(unique(elevation)) || isscalar(unique(snr))
            fprintf('PRN %s: 상수 데이터로 인해 상관계수 계산 불가.\n', prn);
            correlationCoefficients(i) = NaN;
            continue;
        end

        % 상관계수 계산 (수식 사용)
        x = elevation - mean(elevation); % 고도각 편차
        y = snr - mean(snr);             % SNR 편차
        numerator = sum(x .* y);         % 공분산
        denominator = sqrt(sum(x.^2) * sum(y.^2)); % 표준편차 곱
        correlationCoefficients(i) = numerator / denominator;
    end

    % NaN 제외한 유효한 데이터 필터링
    validIdx = ~isnan(correlationCoefficients);
    validPRNs = prnList(validIdx);
    validCoefficients = correlationCoefficients(validIdx);

    % 유효 상관계수 시각화
    figure('Name', 'PRN별 고도각-SNR 유효 상관계수', 'Position', [100, 100, 800, 400]);
    bar(validCoefficients, 'FaceColor', [0.2, 0.6, 0.8]);
    set(gca, 'XTick', 1:length(validPRNs), 'XTickLabel', validPRNs);
    xlabel('PRN');
    ylabel('상관계수');
    title('PRN별 고도각과 SNR 유효 상관계수');
    ylim([-1, 1]); % 상관계수 범위 설정
    grid on;

    % 결과 출력
    fprintf('\nPRN별 고도각-SNR 상관계수:\n');
    for i = 1:numPRNs
        fprintf('PRN %s: %.2f\n', prnList{i}, correlationCoefficients(i));
    end
end

function calculateAndVisualizeCorrelationByWaterHeight(elevationData, tideTimes, deltaH)
    % 입력: elevationData - 위성별 고도각 및 SNR 데이터
    %       tideTimes - [간조1, 만조, 간조2] 시간 벡터
    %       deltaH - [간조1 → 만조, 만조 → 간조2] 물 높이 변화량

    % 시간 범위 및 물 높이 모델링
    timeVec = linspace(tideTimes(1), tideTimes(3), 1000); % 간조~만조~간조 전체 시간 벡터
    waterHeight = modelWaterHeight(timeVec, tideTimes(1), tideTimes(2), tideTimes(3), deltaH(1), deltaH(2));

    % PRN 목록 가져오기
    prnList = fieldnames(elevationData);
    numPRNs = length(prnList);

    % 상관계수 저장 변수
    correlationCoefficients = nan(1, numPRNs);

    % 각 PRN에 대해 상관계수 계산
    for i = 1:numPRNs
        prn = prnList{i};
        snr = elevationData.(prn).SNR; % SNR 데이터
        times = elevationData.(prn).Time; % SNR의 시간 데이터
        
        % SNR 데이터와 시간 매칭
        [matchedSNR, matchedHeight] = matchSNRAndHeight(times, snr, timeVec, waterHeight);
        
        % 상관계수 계산
        if ~isempty(matchedSNR) && ~isempty(matchedHeight)
            correlationCoefficients(i) = corr(matchedSNR, matchedHeight', 'Type', 'Pearson');
        end
    end

    % 유효 데이터 시각화
    validIdx = ~isnan(correlationCoefficients);
    validPRNs = prnList(validIdx);
    validCoefficients = correlationCoefficients(validIdx);

    figure('Name', 'PRN별 물 높이-SNR 상관계수', 'Position', [100, 100, 800, 400]);
    bar(validCoefficients, 'FaceColor', [0.2, 0.6, 0.8]);
    set(gca, 'XTick', 1:length(validPRNs), 'XTickLabel', validPRNs);
    xlabel('PRN');
    ylabel('상관계수');
    title('PRN별 물 높이와 SNR 상관계수');
    ylim([-1, 1]);
    grid on;
end

function waterHeight = modelWaterHeight()
    % 간조, 만조 시간 및 물 높이 변화량
    tideTimes = [datetime(2024, 12, 15, 2, 0, 0), ...  % 간조 시간
                 datetime(2024, 12, 15, 8, 21, 0), ... % 만조 시간
                 datetime(2024, 12, 15, 14, 48, 0)];   % 간조 시간
    deltaH = [8.22, -7.30]; % 물 높이 변화량 (간조 → 만조, 만조 → 간조)

    currentTimes = datetime(2024, 12, 15, 0, 0, 0):minutes(1):datetime(2024, 12, 15, 23, 59, 0);
    % 모델링을 기반으로 물 높이를 추정하는 함수
    % currentTimes: datetime 배열 (모든 시간)
    % tideTimes: [간조1, 만조, 간조2] (datetime 배열)
    % deltaH: [간조 → 만조, 만조 → 간조] (높이 변화량, m)
    
    % 간조 및 만조 시간 정의
    startLowTide = tideTimes(1); % 첫 번째 간조
    highTide = tideTimes(2);     % 만조
    endLowTide = tideTimes(3);   % 두 번째 간조

    % 각 구간 높이 변화량 및 총 높이 변화 계산
    lowToHighChange = deltaH(1); % 간조 → 만조
    highToLowChange = deltaH(2); % 만조 → 간조
    totalHeightChange = lowToHighChange + abs(highToLowChange); % 전체 변화량

    % 사인 함수 파라미터
    A = totalHeightChange / 2; % 진폭
    C = 0; % 중앙값 (간조를 기준으로 설정)
    T = hours(endLowTide - startLowTide); % 총 주기 (시간 단위)

    % 기준 시간 t0 (첫 번째 간조 시간)
    t0 = startLowTide;

    % 물 높이 데이터 초기화
    waterHeight = nan(size(currentTimes));

    % 각 시간에 대해 물 높이를 계산
    for i = 1:length(currentTimes)
        currentTime = currentTimes(i);

        % 현재 시간과 기준 시간의 차이를 계산 (시간 단위)
        elapsedTime = hours(currentTime - t0);

        % 사인 함수 모델로 물 높이 추정
        if currentTime >= startLowTide && currentTime <= endLowTide
            waterHeight(i) = A * sin((2 * pi / T) * elapsedTime) + C;
        else
            % 범위를 벗어난 시간은 NaN으로 유지
            waterHeight(i) = NaN;
        end
    end
end


function visualizeAzimuthDistributionByElevation(snrByElevation, specificElevations)
    % 고도 각도별 방위각 분포를 시각화
    figure('Name', '고도 각도별 방위각 분포', 'Position', [100, 100, 1200, 800]);

    % 특정 고도 각도를 처리
    if nargin < 2
        % 기본적으로 모든 범위를 시각화
        elevationRanges = [1 15; 16 30; 31 45; 46 60; 61 75; 76 90];
        rangeLabels = {'1°-15°', '16°-30°', '31°-45°', '46°-60°', '61°-75°', '76°-90°'};
        numRanges = size(elevationRanges, 1);

        % 서브플롯 생성
        for i = 1:numRanges
            % 현재 고도 각도 범위 추출
            lowerBound = elevationRanges(i, 1);
            upperBound = elevationRanges(i, 2);

            % 해당 고도 범위의 방위각 데이터 수집
            azimuthData = [];
            for degree = lowerBound:upperBound
                fieldName = sprintf('degree_%d', degree);
                if isfield(snrByElevation, fieldName) && ~isempty(snrByElevation.(fieldName).Azimuth)
                    azimuthData = [azimuthData, snrByElevation.(fieldName).Azimuth]; %#ok<AGROW>
                end
            end

            % 히스토그램 생성
            subplot(3, 2, i); % 3x2 서브플롯
            histogram(azimuthData, 0:10:360, 'FaceColor', [0.2, 0.6, 0.8]); % 10° 단위 히스토그램
            xlim([0 360]); % 방위각 범위 (0° ~ 360°)
            xlabel('방위각 (°)');
            ylabel('빈도');
            title(sprintf('방위각 분포 (%s)', rangeLabels{i}));
            grid on;
        end

        % 전체 제목 추가
        sgtitle('고도 각도별 방위각 분포');

    else
        % 특정 고도 각도를 처리
        numElevations = length(specificElevations);

        for i = 1:numElevations
            elevation = specificElevations(i);

            % 방위각 데이터 수집
            fieldName = sprintf('degree_%d', elevation);
            if isfield(snrByElevation, fieldName) && ~isempty(snrByElevation.(fieldName).Azimuth)
                azimuthData = snrByElevation.(fieldName).Azimuth;
            else
                azimuthData = []; % 해당 데이터가 없으면 빈 배열로 설정
            end

            % 히스토그램 생성
            subplot(1, numElevations, i); % 1행으로 특정 고도 각도만 플롯
            histogram(azimuthData, 0:10:360, 'FaceColor', [0.2, 0.6, 0.8]); % 10° 단위 히스토그램
            xlim([0 360]); % 방위각 범위 (0° ~ 360°)
            xlabel('방위각 (°)');
            ylabel('빈도');
            title(sprintf('방위각 분포 (%d°)', elevation));
            grid on;
        end

        % 전체 제목 추가
        sgtitle('특정 고도 각도별 방위각 분포');
    end
end

% 데이터 처리 완료 후 PRN 번호 오름차순 정렬
function elevationData = sortPRNFields(elevationData)
    % 필드 이름 가져오기
    fields = fieldnames(elevationData);

    % 필드 이름에서 PRN 번호 추출 (예: 'G26' → 26)
    prnNumbers = cellfun(@(x) str2double(x(2:end)), fields); % 'G26'에서 숫자 추출

    % PRN 번호 오름차순으로 정렬
    [~, sortIdx] = sort(prnNumbers);

    % 새로운 구조체 생성
    sortedData = struct();
    for i = 1:length(sortIdx)
        oldField = fields{sortIdx(i)}; % 정렬된 순서의 기존 필드 이름
        sortedData.(oldField) = elevationData.(oldField); % 데이터 복사
    end

    % 정렬된 데이터 반환
    elevationData = sortedData;
end
