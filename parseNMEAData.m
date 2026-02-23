function parseNMEAData(filePath)
    % NMEA 파일에서 PRN별 SNR과 고도각 데이터 추출
    fileID = fopen("C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_0206.nmea", 'r');
    if fileID == -1
        error('파일을 열 수 없습니다.');
    end

    elevationData = struct(); % PRN별 데이터 저장용 구조체
    currentTime = NaT;        % 현재 시간 초기화

    while ~feof(fileID)
        line = strtrim(fgetl(fileID));

        % 여러 문장이 섞여 있는 경우 분리
        if contains(line, '$') && count(line, '$') > 1
            sentences = strsplit(line, '$');
            sentences = strcat('$', strtrim(sentences(~cellfun('isempty', sentences))));
        else
            sentences = {line};
        end

        % 각 문장을 처리
        observedPRNs = containers.Map(); % 세트 내 PRN 중복 추적용
        for k = 1:length(sentences)
            sentence = sentences{k};

            % 시간 정보 추출
            if startsWith(sentence, '$GNRMC') || startsWith(sentence, '$GPGGA')
                tokens = split(sentence, ',');
                if length(tokens) >= 2 && ~isempty(tokens{2})
                    try
                        extractedTime = tokens{2};
                        currentTime = datetime(extractedTime, 'InputFormat', 'HHmmss.SS', 'Format', 'HH:mm:ss');
                    catch
                        fprintf('시간 변환 실패: %s\n', sentence);
                        continue;
                    end
                end
            end

            % GPGSV 메시지에서 고도각 및 SNR 추출
            if startsWith(sentence, '$GPGSV')
                tokens = split(sentence, ',');

                for i = 5:4:length(tokens)-3
                    try
                        prn = tokens{i};                      % PRN 번호
                        elevation = str2double(tokens{i+1});  % 고도각
                        snr = str2double(tokens{i+3});        % SNR 값

                        % 데이터 유효성 확인
                        if isempty(prn) || isnan(elevation) || elevation <= 0 || isnan(snr)
                            continue;
                        end

                        % 세트 내 중복 PRN 무시
                        if isKey(observedPRNs, prn)
                            continue;
                        end
                        observedPRNs(prn) = true; % PRN 추가

                        % PRN 데이터 저장
                        prnField = matlab.lang.makeValidName(prn);
                        if ~isfield(elevationData, prnField)
                            elevationData.(prnField) = struct('Time', [], 'Elevation', [], 'SNR', []);
                        end

                        elevationData.(prnField).Time(end+1) = currentTime;
                        elevationData.(prnField).Elevation(end+1) = elevation;
                        elevationData.(prnField).SNR(end+1) = snr;

                    catch
                        fprintf('데이터 처리 중 오류 발생: %s\n', sentence);
                        continue;
                    end
                end
            end
        end
    end

    fclose(fileID);

    % 결과 저장 및 확인
    assignin('base', 'elevationData', elevationData);
    disp('데이터 처리가 완료되었습니다.');
end
