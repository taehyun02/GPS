function gpgsvData = parseGPGSV_Elevation(filePath)
    % GPGSV 메시지에서 시간별 PRN에 따른 고도 값을 파싱
    
    fileID = fopen("C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_0406.nmea", 'r');
    if fileID == -1
        error('파일을 열 수 없습니다: %s', filePath);
    end

    gpgsvData = []; % 시간 및 고도 데이터를 저장할 구조체
    satelliteData = []; 
    currentTime = [];
    
    % 날짜 정보 설정 (수동 입력)
    year = 2024; month = 12; day = 15;

    while ~feof(fileID)
        line = strtrim(fgetl(fileID));

        % 시간 정보 파싱 (GNRMC 메시지 기준)
        if startsWith(line, '$GNRMC')
            timeOnly = parseNMEATime(line);
            if ~isempty(timeOnly)
                currentTime = datetime(year, month, day, ...
                                       hour(timeOnly), minute(timeOnly), second(timeOnly))
            end

        % GPGSV 메시지 처리
        elseif startsWith(line, '$GPGSV') && ~isempty(currentTime)
            tokens = split(line, ',');
            for i = 4:4:length(tokens)-3
                prn = str2double(tokens{i});          % PRN 번호
                elevation = str2double(tokens{i+1}); % 고도 값
                
                if ~isnan(prn) && ~isnan(elevation)
                    satelliteData = [satelliteData; struct('PRN', prn, 'Time', currentTime, 'Elevation', elevation)];
                end
            end
        end
    end
    fclose(fileID);

    % 중복 제거 및 정리
    gpgsvData = satelliteData;
    fprintf('GPGSV 고도 데이터 파싱 완료.\n');
end

%% NMEA 시간 정보 파싱 함수
function timeOnly = parseNMEATime(line)
    tokens = split(line, ',');
    timeStr = tokens{2}; % HHMMSS.SS 형식
    if ~isempty(timeStr) && length(timeStr) >= 6
        timeOnly = datetime(timeStr, 'InputFormat', 'HHmmss.SS', 'Format', 'HH:mm:ss');
    else
        timeOnly = [];
    end
end
