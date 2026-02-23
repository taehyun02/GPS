function HW2_MAIN_SNR()
    % 메인 함수: 여러 RINEX OBS 파일을 읽고 PRN별 시간별 SNR 값을 시각화
    file_paths = { ...
        
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_0206.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_0306.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\NMEA\kanghwado241215_0406.nmea", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_0506.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_0606.obs", ... 
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_0706.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_0806.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_0906.obs", ... 
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_1006.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_1106.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_1206.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_1213.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_1313.obs", ...
        "C:\Users\1004t\주요문서\GPS\gps_project\UBX2\kanghwado241215_1413.obs", ...
    };

    % RINEX OBS 파일 읽기 및 데이터 통합
    combinedRinexData = [];
    for k = 1:length(file_paths)
        filePath = file_paths{k};
        [~, ~, ext] = fileparts(filePath); % 파일 확장자 추출
        
        fprintf('파일 처리 중: %s\n', file_paths{k});
        if strcmpi(ext, '.nmea')
            rinexData = parseGPGSV_SNR(filePath);
            combinedRinexData = [combinedRinexData; rinexData]; % 데이터 통합

        else

            rinexData = ReadRINEXObservation(file_paths{k});
            combinedRinexData = [combinedRinexData; rinexData]; % 데이터 통합
            assignin('base','combinedRinexData',combinedRinexData);
            fprintf('파일 처리 완료: %s\n', file_paths{k});
        end

    end

    % PRN별 SNR 데이터 준비
    prnData = extractPRNSNR(combinedRinexData);

    % 변환된 구조체 저장
    assignin('base', 'prnData', prnData);

    % 시간별 SNR 시각화
    visualizePRNSNR(prnData);
    
    % 물
    % compareSineWaveAndSNRSelectedPRN(prnData)
end


function prnData = extractPRNSNR(rinexData)
    % PRN별 SNR 데이터를 저장할 구조체
    prnData = struct(); 

    for i = 1:length(rinexData)
        % 현재 시간 정보를 datetime으로 변환
        timeStruct = rinexData(i).Time;
        time = datetime(timeStruct.Year, timeStruct.Month, timeStruct.Day, ...
                        timeStruct.Hour, timeStruct.Minute, timeStruct.Second);

        satellites = rinexData(i).Satellites; % 현재 시간에 관측된 위성 정보

        % 위성 데이터 반복
        for j = 1:length(satellites)
            prn = satellites(j).prn; % PRN 번호
            snr = satellites(j).value4; % value4가 SNR 값

            % 유효한 SNR 값인지 확인
            if isempty(snr) || isnan(snr)
                continue;
            end

            % PRN 번호별로 데이터 추가
            if ~isfield(prnData, prn)
                % 처음 등록될 때 필드 초기화
                prnData.(prn).Time = datetime.empty; % Time 필드 초기화
                prnData.(prn).SNR = [];             % SNR 필드 초기화
            end

            % 시간과 SNR 값 추가
            prnData.(prn).Time(end+1) = time; % datetime 추가
            prnData.(prn).SNR(end+1) = snr;   % SNR 값 추가
        end
    end
end

function visualizePRNSNR(prnData)
    % PRN 번호 목록 가져오기
    prnList = fieldnames(prnData); 
    numPRNs = length(prnList);

    % 서브플롯당 표시할 PRN 개수
    prnsPerFigure = 4; % 한 Figure당 최대 4개의 PRN을 표시
    subplotRows = 2; % 서브플롯 행 개수
    subplotCols = 2; % 서브플롯 열 개수

    % PRN 번호별 데이터 시각화
    figureCounter = 1; % Figure 카운터
    prnCounter = 0;    % 현재까지 그린 PRN 수

    for i = 1:numPRNs
        % 새로운 Figure를 시작해야 하는 경우
        if mod(prnCounter, prnsPerFigure) == 0
            figure('Name', sprintf('PRN별 SNR 변화 - 페이지 %d', figureCounter), ...
                   'Position', [100, 100, 1200, 800]);
            figureCounter = figureCounter + 1;
            subplotIdx = 1; % 새 Figure에서 서브플롯 인덱스를 초기화
        end

        % 현재 PRN 데이터 가져오기
        prn = prnList{i};
        timeData = prnData.(prn).Time;
        snrData = prnData.(prn).SNR;

        % 진행 상황 표시
        fprintf('Processing PRN %s... Figure %d\n', prn, figureCounter - 1);

        % 서브플롯에 그래프 그리기
        subplot(subplotRows, subplotCols, subplotIdx);
        plot(timeData, snrData, 'LineWidth', 1.5, 'DisplayName', sprintf('PRN %s', prn));
        
        % 서브플롯 설정
        xlabel('시간');
        ylabel('SNR 값 (dB-Hz)');
        title(sprintf('PRN %s SNR 변화', prn));
        grid on;
        legend('show', 'Location', 'northeast');

        % 다음 서브플롯 인덱스 및 PRN 카운터 증가
        subplotIdx = subplotIdx + 1;
        prnCounter = prnCounter + 1;
    end
end


function compareSineWaveAndSNRSelectedPRN(prnData, selectedPRNs)
    % 간조와 만조 시간 설정
    timeLowTide1 = datetime(2024, 12, 15, 2, 0, 0); % 첫 번째 간조 시간
    timeHighTide = datetime(2024, 12, 15, 8, 17, 0); % 만조 시간
    timeLowTide2 = datetime(2024, 12, 15, 14, 48, 0); % 두 번째 간조 시간

    % 총 주기 (간조 → 만조 → 간조)
    durationLowToHigh = hours(timeHighTide - timeLowTide1); % 간조 → 만조 시간 (시간 단위)
    durationHighToLow = hours(timeLowTide2 - timeHighTide); % 만조 → 간조 시간 (시간 단위)

    % 물 높이 변화량
    deltaH = [8.22, -7.30]; % 상승 및 하강 높이
    amplitude = abs(deltaH(1)); % 진폭
    averageHeight = mean(deltaH); % 중앙 높이

    % 시간 벡터 생성
    timeVec = timeLowTide1:minutes(2):timeLowTide2;
    relativeTime = hours(timeVec - timeLowTide1); % 간조 시작으로부터의 상대 시간 (시간 단위)

    % 사인 함수 정의
    sineWave = zeros(size(timeVec));
    for i = 1:length(timeVec)
        if timeVec(i) <= timeHighTide
            % 간조 → 만조
            sineWave(i) = amplitude * sin(pi * (relativeTime(i) / durationLowToHigh)) + averageHeight;
        else
            % 만조 → 간조
            sineWave(i) = amplitude * sin(pi * (1 + (relativeTime(i) - durationLowToHigh) / durationHighToLow)) + averageHeight;
        end
    end

    % 선택한 PRN에 대해 비교
    for i = 1:length(selectedPRNs)
        prn = selectedPRNs{i};

        % PRN 데이터 확인
        if ~isfield(prnData, prn)
            fprintf('PRN %s: 데이터가 없습니다. 건너뜁니다.\n', prn);
            continue;
        end

        snr = prnData.(prn).SNR;
        times = prnData.(prn).Time;

        % 유효 데이터 추출
        validIdx = (times >= timeLowTide1) & (times <= timeLowTide2);
        snrValues = snr(validIdx);
        timeStamps = times(validIdx);

        if isempty(snrValues)
            fprintf('PRN %s: 해당 시간 범위에 SNR 데이터가 없습니다.\n', prn);
            continue;
        end

        % 사인 함수와 SNR 비교
        [isMember, idx] = ismember(timeStamps, timeVec); % 시간 매칭
        matchedSineWave = nan(size(timeStamps));
        matchedSineWave(isMember) = sineWave(idx(isMember)); % 유효한 매칭 값만 추출
        validIdx = ~isnan(matchedSineWave) & ~isnan(snrValues); % 유효한 데이터 필터링

        if sum(validIdx) > 1
            % 상관계수 계산
            correlationCoefficient = corr(matchedSineWave(validIdx), snrValues(validIdx), 'Type', 'Pearson');
            fprintf('PRN %s의 사인 함수와 SNR 간 상관계수: %.2f\n', prn, correlationCoefficient);
        else
            fprintf('PRN %s: 유효 데이터가 부족하여 상관계수를 계산할 수 없습니다.\n', prn);
            continue;
        end

        % 시각화 (PRN별로)
        figure('Name', sprintf('PRN %s: 사인 함수와 SNR 비교', prn));
        yyaxis left;
        plot(timeVec, sineWave, 'b-', 'LineWidth', 1.5);
        ylabel('사인 함수 (물 높이 모델링)');
        yyaxis right;
        scatter(timeStamps, snrValues, 'r.');
        ylabel('SNR (dB)');
        xlabel('시간');
        title(sprintf('PRN %s: 사인 함수와 SNR 비교', prn));
        grid on;
    end
end