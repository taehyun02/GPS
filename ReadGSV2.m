% 파일 읽기
file_path = "C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado241215_0406.nmea";
fileID = fopen(file_path, 'r');
lines = textscan(fileID, '%s', 'Delimiter', '\n');
fclose(fileID);

% PRN별 데이터 저장 구조체
satellite_data = struct();

% 데이터 파싱
current_time = NaN; % 현재 시간 추적용 변수 초기화
filtered_time_window = []; % 10분 단위로 필터링된 시간 저장

for line_idx = 1:length(lines{1})
    line = strtrim(lines{1}{line_idx});

    % '$'로 시작하는 새로운 문장이 섞여있는 경우 처리
    if contains(line, '$') && count(line, '$') > 1
        sentences = strsplit(line, '$');
        sentences = strcat('$', strtrim(sentences(~cellfun('isempty', sentences))));
    else
        sentences = {line};
    end

    % 각 문장 처리
    for k = 1:length(sentences)
        sentence = sentences{k};

        % 시간 정보 추출 (GNRMC 또는 GNGGA 문장에서 시간 추출)
        if startsWith(sentence, '$GNRMC') || startsWith(sentence, '$GNGGA')
            fields = split(sentence, ',');
            try
                time_str = fields{2}; % 시간 필드 (HHMMSS 형식)
                if ~isempty(time_str) && length(time_str) >= 6
                    current_time = str2double(time_str(1:2)) * 3600 + ...
                                   str2double(time_str(3:4)) * 60 + ...
                                   str2double(time_str(5:6)); % 초 단위로 변환
                    rounded_time = floor(current_time / 600) * 600; % 10분 단위 반올림
                    filtered_time_window = rounded_time;
                end
            catch
                current_time = NaN;
            end
        end

        % GPGSV 문장 처리
        if startsWith(sentence, '$GPGSV')
            fields = split(sentence, ',');

            for i = 5:4:length(fields) - 3
                try
                    % PRN, 고도각, 방위각, SNR 값 추출
                    prn = strtrim(fields{i});
                    elevation = str2double(fields{i + 1});
                    azimuth = str2double(fields{i + 2});
                    snr = str2double(fields{i + 3});

                    % PRN 번호 검증 (2자리 숫자만 처리)
                    if ~(length(prn) == 2 && all(isstrprop(prn, 'digit')))
                        continue;
                    end

                    % 고도각이 15도 초과이고, 10분 단위에 포함된 경우만 저장
                    if elevation > 15 && ~isnan(filtered_time_window)
                        prnField = matlab.lang.makeValidName(prn); % PRN을 구조체 필드명으로 변환

                        % 해당 PRN 필드가 없으면 초기화
                        if ~isfield(satellite_data, prnField)
                            satellite_data.(prnField) = struct('elevation', [], 'azimuth', [], 'snr', [], 'time', []);
                        end

                        % 데이터 추가
                        satellite_data.(prnField).elevation(end + 1) = elevation;
                        satellite_data.(prnField).azimuth(end + 1) = azimuth;
                        satellite_data.(prnField).snr(end + 1) = snr;
                        satellite_data.(prnField).time(end + 1) = filtered_time_window; % 10분 단위 시간 저장
                    end
                catch
                    continue; % 오류 발생 시 무시
                end
            end
        end
    end
end

% 작업 공간에 저장
assignin("base", "satellite_data", satellite_data);

% PRN별 통계 계산 및 출력
fprintf('%-5s %-15s %-15s %-10s %-10s %-10s\n', 'PRN', 'Elevation Avg', 'Azimuth Avg', 'SNR Avg', 'SNR Max', 'SNR Min');
prnFields = fieldnames(satellite_data);

for k = 1:length(prnFields)
    prn = prnFields{k};
    data = satellite_data.(prn);

    if ~isempty(data.snr) % 유효한 데이터가 있는 경우만 계산
        avg_elevation = mean(data.elevation);
        avg_azimuth = mean(data.azimuth);
        avg_snr = mean(data.snr);
        max_snr = max(data.snr);
        min_snr = min(data.snr);

        fprintf('%-5s %-15.2f %-15.2f %-10.2f %-10.2f %-10.2f\n', prn, avg_elevation, avg_azimuth, avg_snr, max_snr, min_snr);
    else
        fprintf('%-5s No valid data\n', prn);
    end
end
% PRN별 SNR 시각화
plotSNRByPRN(satellite_data);

%% PRN별 시간에 따른 SNR 값 시각화
function plotSNRByPRN(satellite_data)
    % PRN 목록 가져오기
    prnFields = fieldnames(satellite_data);
    numPRNs = length(prnFields);

    % 서브플롯 설정
    plots_per_figure = 4; % 한 레이어당 4개의 서브플롯
    numFigures = ceil(numPRNs / plots_per_figure); % 필요한 레이어 개수

    % 각 레이어에 대해 반복
    for figIdx = 1:numFigures
        figure('Name', sprintf('PRN별 SNR 시각화 - 레이어 %d', figIdx), 'Position', [100, 100, 1200, 800]);

        % 서브플롯 생성
        for subIdx = 1:plots_per_figure
            prnIdx = (figIdx - 1) * plots_per_figure + subIdx; % 현재 PRN 인덱스
            if prnIdx > numPRNs
                break; % 모든 PRN이 처리되었으면 중단
            end

            prn = prnFields{prnIdx}; % PRN 필드명
            data = satellite_data.(prn); % 해당 PRN의 데이터

            % 시간 및 SNR 데이터 추출
            timeData = datetime(data.time, 'ConvertFrom', 'posixtime', 'Format', 'HH:mm:ss'); % 시간 변환
            snrData = data.snr;

            % 서브플롯에 SNR 값 그래프 그리기
            subplot(2, 2, subIdx); % 2x2 서브플롯
            plot(timeData, snrData, '-o', 'LineWidth', 1.5, 'MarkerSize', 4);
            title(sprintf('PRN %s - 시간별 SNR', prn));
            xlabel('시간 (HH:mm:ss)');
            ylabel('SNR 값 (dB-Hz)');
            ylim([10, 60]); % SNR 값 범위 설정 (예: 10~60 dB-Hz)
            grid on;

            % X축 눈금 설정
            xtickformat('HH:mm:ss');
            xticks(linspace(min(timeData), max(timeData), 6)); % X축 눈금 간격 조정
        end

        % 레이어 제목 설정
        sgtitle(sprintf('PRN별 시간에 따른 SNR 시각화 - 레이어 %d', figIdx));
    end
end
