% 파일 읽기
file_path ="C:\Users\user\Desktop\gps_data\HW2\NMEA\kanghwado.nmea";
fileID = fopen(file_path, 'r');
lines = textscan(fileID, '%s', 'Delimiter', '\n');
fclose(fileID);

% PRN별 데이터 저장
satellite_data = containers.Map();

% 데이터 파싱
for line_idx = 1:length(lines{1})
    line = strtrim(lines{1}{line_idx});

    % '$'로 시작하는 새로운 문장이 섞여있는 경우 처리
    if contains(line, '$') && count(line, '$') > 1
        % 여러 문장이 한 줄에 있을 경우 '$' 기준으로 분리
        sentences = strsplit(line, '$');
        sentences = strcat('$', strtrim(sentences(~cellfun('isempty', sentences))));
    else
        sentences = {line};
    end

    % 각 문장 처리
    for k = 1:length(sentences)
        sentence = sentences{k};
        if startsWith(sentence, '$GPGSV')
            fields = split(sentence, ',');

            for i = 5:4:length(fields) - 3  % 위성 데이터는 4개씩 묶임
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

                    % 고도각이 15도 초과인 경우만 저장
                    if elevation > 0
                        if ~isKey(satellite_data, prn)
                            satellite_data(prn) = struct('elevation', [], 'azimuth', [], 'snr', []);
                        end
                        data = satellite_data(prn);
                        data.elevation(end + 1) = elevation;
                        data.azimuth(end + 1) = azimuth;
                        data.snr(end + 1) = snr;
                        satellite_data(prn) = data;
                    end
                catch
                    % 오류 발생 시 (숫자가 아니거나 필드가 부족한 경우) 무시
                    continue;
                end
            end
        end
    end
end

% PRN별 통계 계산 및 출력
fprintf('%-5s %-15s %-15s %-10s %-10s %-10s\n', 'PRN', 'Elevation Avg', 'Azimuth Avg', 'SNR Avg', 'SNR Max', 'SNR Min');
keys_data = keys(satellite_data);

for k = 1:length(keys_data)
    prn = keys_data{k};
    data = satellite_data(prn);

    if ~isempty(data.snr)  % 유효한 데이터가 있는 경우만 계산
        avg_elevation = mean(data.elevation);
        avg_azimuth = mean(data.azimuth);
        avg_snr = mean(data.snr);
        max_snr = max(data.snr);
        min_snr = min(data.snr);

        fprintf('%-5s %-15.2f %-15.2f %-10.2f %-10.2f %-10.2f\n', prn, avg_elevation, avg_azimuth, avg_snr, max_snr, min_snr);
    else
        fprintf('%-5s No valid data (Elevation <= 10)\n', prn);
    end
end

% % PRN별 SNR 데이터를 꺾은선 그래프로 시각화
% keys_data = keys(satellite_data); % PRN 번호 가져오기
% num_prns = length(keys_data); % 총 PRN 개수
% 
% figure('Position', [100, 100, 1200, 800]); % Figure 크기 설정
% hold on;
% 
% % 컬러맵 설정 (PRN 개수만큼 고유 색상 생성)
% color_map = jet(num_prns); % 'jet' 컬러맵 사용 (다양한 색상 제공)
% 
% for i = 1:num_prns
%     prn = keys_data{i}; % PRN 번호 (예: '03')
%     data = satellite_data(prn); % 해당 PRN의 데이터 가져오기
%     snr_values = data.snr; % 해당 PRN의 SNR 데이터
% 
%     % X축: 시간 인덱스, Y축: SNR 값
%     if ~isempty(snr_values) % SNR 값이 있는 경우에만 그리기
%         % 고유 색상 선택 (컬러맵에서 가져오기)
%         plot(1:length(snr_values), snr_values, 'LineWidth', 0.5, ...
%              'DisplayName', ['PRN ' prn], 'Color', color_map(i, :));
%     end
% end
% 
% % 그래프 설정
% xlabel('시간 (시간 단위)');
% ylabel('SNR 값');
% title('PRN 번호별 SNR 변화');
% legend('show', 'Location', 'northeastoutside'); % 범례 위치 설정
% grid on;
% 
% % X축 범위를 시간 단위로 설정
% x_range = 0:3600:50000; % 0초부터 50,000초까지 1시간 단위 (3600초)
% xticks(x_range); % X축 틱 설정
% xticklabels(arrayfun(@(x) sprintf('%d hr', x / 3600), x_range, 'UniformOutput', false)); % 시간 단위 레이블 설정
% 
% % 축 범위 설정
% xlim([0, 50000]); % X축 범위
% ylim([10, 100]);  % Y축 범위
% 
% hold off;

% PRN별 SNR 데이터를 서브플롯으로 시각화
keys_data = keys(satellite_data); % PRN 번호 가져오기
num_prns = length(keys_data); % 총 PRN 개수

figure('Name', 'PRN별 SNR 변화', 'Position', [100, 100, 1200, 800]); % Figure 설정

% 서브플롯의 행과 열 계산 (최적화된 배치)
num_cols = ceil(sqrt(num_prns)); % 열의 개수
num_rows = ceil(num_prns / num_cols); % 행의 개수

for i = 1:num_prns
    prn = keys_data{i}; % PRN 번호
    data = satellite_data(prn); % 해당 PRN의 데이터 가져오기
    snr_values = data.snr; % 해당 PRN의 SNR 값

    % 서브플롯 생성
    subplot(num_rows, num_cols, i); 
    if ~isempty(snr_values) % SNR 값이 있는 경우만 그리기
        plot(1:length(snr_values), snr_values, 'LineWidth', 1.2, 'Color', [0 0.5 0.8]);
    end

    % 서브플롯 설정
    title(['PRN ' prn]); % PRN 번호 제목
    xlabel('시간 (인덱스)'); % X축 레이블
    ylabel('SNR 값'); % Y축 레이블
    ylim([10, 100]); % SNR 값의 범위 설정
    grid on; % 그리드 표시
end

sgtitle('PRN별 SNR 변화'); % 전체 제목 설정
