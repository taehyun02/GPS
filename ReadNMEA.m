function parsedData = ReadNMEA(fileName)
    % NMEA 로그 파일을 파싱하여 정보를 구조체 배열로 반환하는 함수

    % 파일을 읽기 모드로 열기
    fid = fopen(fileName, 'r');
    if fid == -1
        error('파일을 열 수 없습니다: %s', fileName);
    end
    
    % 로그 파일 내용 읽기
    fileContent = fread(fid, '*char')'; % 문자 배열로 읽기
    fclose(fid);
    
    % NMEA 메시지를 줄 단위로 분리
    lines = strsplit(fileContent, '\n');
    
    % 구조체 배열을 저장할 변수
    parsedData = struct('utcTime', {}, 'latitude', {}, 'longitude', {}, 'gpsStatus', {}, 'numSatellites', {}, 'hdop', {}, 'altitude', {});
    
    % 각 줄에 대해 NMEA 메시지 파싱
    for i = 1:length(lines)
        line = strtrim(lines{i});
        
        % 빈 줄이나 잘못된 메시지 무시
        if strncmp(line, 'NMEA', 4)
            line = strrep(line, 'NMEA,', '');  % 'NMEA,'를 빈 문자열로 대체
        end
        
        % 'GGA'로 시작하는 메시지를 찾기 위한 정규식 사용
        if ~isempty(regexp(line, '^\$..GGA', 'once'))  % $ 뒤에 아무 두 글자가 온 후 GGA가 시작하는지 확인
            data = parseNMEAGGA(line);  % GGA 메시지 파싱 함수 호출
            
            % 파싱된 데이터가 비어있지 않으면 배열에 추가
            if ~isempty(data)
                parsedData(end+1) = data;   % 파싱된 데이터를 배열에 추가
            end
        end
    end
end

function parsedData = parseNMEAGGA(nmeaData)
    % NMEA GGA 메시지를 파싱하는 함수
    
    % '$'로 시작하는 메시지에서 각 부분을 쉼표로 분리
    nmeaParts = strsplit(nmeaData, ',');
    
    % NMEA GGA 메시지 포맷에 맞춰 데이터 추출
    utcTime = "20241215"+nmeaParts{2};       % UTC 시간
    latitude = nmeaParts{3};       % 위도
    latDirection = nmeaParts{4};   % 위도 방향 (N/S)
    longitude = nmeaParts{5};      % 경도
    lonDirection = nmeaParts{6};   % 경도 방향 (E/W)
    gpsStatus = nmeaParts{7};      % GPS 상태
    numSatellites = nmeaParts{8};  % 위성 수
    hdop = str2double(nmeaParts{9});           % HDOP
    altitude = str2double(nmeaParts{10});

    % 위도와 경도를 Degrees로 변환
    latitude = str2double(latitude(1:2)) + str2double(latitude(3:end)) / 60;
    if strcmp(latDirection, 'S')
        latitude = -latitude; % 남위는 음수
    end
    
    longitude = str2double(longitude(1:3)) + str2double(longitude(4:end)) / 60;
    if strcmp(lonDirection, 'W')
        longitude = -longitude; % 서경은 음수
    end
    
    % UTC 시간을 datetime 형식으로 변환
    utcTime = datetime(utcTime, 'InputFormat', 'yyyyMMddHHmmss.SS');
    
    % 결과를 구조체로 반환
    parsedData = struct('utcTime', utcTime, ...
                        'latitude', latitude, ...
                        'longitude', longitude, ...
                        'gpsStatus', gpsStatus, ...
                        'numSatellites', numSatellites, ...
                        'hdop', hdop, ...
                        'altitude', altitude);
end
