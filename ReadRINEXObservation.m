function rinexData = ReadRINEXObservation(file_path)
    % RINEX OBS 파일 읽기 및 파싱
    % file_path: RINEX OBS 파일 경로
    % rinexData: 시간별 및 위성별 데이터를 저장하는 구조체

    % 파일 열기
    fileID = fopen(file_path, 'r');
    if fileID == -1
        error('파일을 열 수 없습니다: %s', file_path);
    end
    
    rinexData = []; % 최종 결과 저장
    currentTime = []; % 현재 시간 정보
    satelliteData = []; % 위성 데이터 임시 저장
    
    while ~feof(fileID)
        line = fgetl(fileID); % 한 줄 읽기

        % 시간 정보 파싱
        if startsWith(line, '>')
            currentTime = parseTimeLine(line);
            
            % 기존 데이터가 있다면 저장
            if ~isempty(satelliteData)
                rinexData = [rinexData; struct('Time', prevTime, 'Satellites', satelliteData)];
            end
            
            % 새로운 시간으로 초기화
            satelliteData = [];
            prevTime = currentTime;

        % 위성 데이터 파싱
        elseif ~isempty(currentTime) && ~startsWith(line, '>')
            satellite = parseSatelliteLine(line);
            if ~isempty(satellite)
                satelliteData = [satelliteData; satellite];
            end
        end
    end

    % 마지막 시간 데이터 저장
    if ~isempty(satelliteData)
        rinexData = [rinexData; struct('Time', currentTime, 'Satellites', satelliteData)];
    end

    % 파일 닫기
    fclose(fileID);
end

%% 시간 정보 파싱 함수
function timeStruct = parseTimeLine(line)
    % > 2024 12 15 02 06 35.0030000
    tokens = textscan(line, '> %f %f %f %f %f %f %*f %*f');
    timeStruct = struct('Year', tokens{1}, 'Month', tokens{2}, 'Day', tokens{3}, ...
                        'Hour', tokens{4}, 'Minute', tokens{5}, 'Second', tokens{6});
end

%% 위성 데이터 파싱 함수
function satelliteStruct = parseSatelliteLine(line)
    % 위성 데이터 줄 (4개 또는 8개의 값)
    % 예1: G27 25923901.837 136231053.0171 1854.561 35.000 25923913.454 106154120.6991 1445.654 37.000
    % 예2: G16 16453967.002 86466408.222 -16.448 46.000
    tokens = textscan(line, '%s %f %f %f %f %f %f %f %f'); % 최대 8개까지 읽음

    % 값이 4개 또는 8개인 경우만 처리
    validValues = ~cellfun(@isempty, tokens(2:end)); % 값이 비어있지 않은지 확인
    numValues = sum(validValues); % 유효한 값의 개수
    
    if ~isempty(tokens{1}) && (numValues == 4 || numValues == 8) % 값이 4개 또는 8개인 경우
        satelliteStruct = struct('prn', tokens{1}{1}, ...
                                 'value1', tokens{2}, 'value2', tokens{3}, ...
                                 'value3', tokens{4}, 'value4', tokens{5}, ...
                                 'value5', tokens{6}, 'value6', tokens{7}, ...
                                 'value7', tokens{8}, 'value8', tokens{9});
    else
        % 비정상적이거나 값이 부족한 경우 무시
        satelliteStruct = [];
    end
end

