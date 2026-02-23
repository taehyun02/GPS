function gpgsvData = parseGPGSV_SNR(filePath)
    % GPGSV 메시지에서 시간별 PRN에 따른 SNR 값을 파싱
    % gpgsvData.Time: Year, Month, Day, Hour, Minute, Second 구조체 형태
    
    fileID = fopen(filePath, 'r');
    if fileID == -1
        error('파일을 열 수 없습니다: %s', filePath);
    end
    
    gpgsvData = []; 
    currentTime = []; 
    satelliteData = []; 
    
    % 날짜 정보 설정 (수동 입력)
    year = 2024;
    month = 12;
    day = 15;

    while ~feof(fileID)
        line = strtrim(fgetl(fileID));

        % 시간 정보 파싱 (GNRMC 또는 GNGGA 메시지)
        if startsWith(line, '$GNRMC') || startsWith(line, '$GNGGA')
            timeOnly = parseNMEATime(line);
            
            % 날짜와 시간 결합 (datetime 형식으로 변환)
            if ~isempty(timeOnly)
                currentTime = datetime(year, month, day, ...
                                      hour(timeOnly), minute(timeOnly), second(timeOnly));
            end

            % datetime 객체를 구조체로 변환 (Year, Month, Day, Hour, Minute, Second)
            if ~isempty(currentTime)
                currentTimeStruct = splitDatetimeToStruct(currentTime);
            end

            % 이전 시간대 데이터 저장
            if ~isempty(satelliteData)
                gpgsvData = [gpgsvData; struct('Time', prevTimeStruct, 'Satellites', satelliteData)];
            end
            satelliteData = [];
            prevTimeStruct = currentTimeStruct;

        % GPGSV 메시지 처리
        elseif startsWith(line, '$GPGSV') && ~isempty(currentTimeStruct)
            tokens = split(line, ',');
            for i = 5:4:length(tokens)-3
                prn = strtrim(tokens{i});
                snr = str2double(tokens{i+3});

                if ~isempty(prn)
                    satelliteStruct = struct('prn', ['G' prn], ...
                                             'value1', NaN, 'value2', NaN, ...
                                             'value3', NaN, 'value4', snr, ...
                                             'value5', NaN, 'value6', NaN, ...
                                             'value7', NaN, 'value8', NaN);
                    satelliteData = [satelliteData; satelliteStruct];
                end
            end
        end
    end

    % 마지막 데이터 저장
    if ~isempty(satelliteData)
        gpgsvData = [gpgsvData; struct('Time', currentTimeStruct, 'Satellites', satelliteData)];
    end

    fclose(fileID);
    fprintf('GPGSV 데이터 파싱 완료: %s\n', filePath);
    assignin('base', 'gpgsvData', gpgsvData);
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

%% datetime 객체를 구조체로 변환하는 함수
function timeStruct = splitDatetimeToStruct(datetimeTime)
    % datetime 객체를 Year, Month, Day, Hour, Minute, Second 구조체로 변환
    timeStruct = struct('Year', year(datetimeTime), ...
                        'Month', month(datetimeTime), ...
                        'Day', day(datetimeTime), ...
                        'Hour', hour(datetimeTime), ...
                        'Minute', minute(datetimeTime), ...
                        'Second', second(datetimeTime));
end
