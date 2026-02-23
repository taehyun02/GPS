function HW1_MAIN_CompareDevices()
    % 메인 함수: 여러 NMEA 로그 파일을 읽고 데이터를 처리합니다.

    % 1. NMEA 로그 파일 경로 배열 정의
    devices = struct( ...
        'name', {"RTAP2U", "Android", "iPhone"}, ...
        'filePaths', { ...
            { ...
                "C:\Users\1004t\주요문서\GPS\RTAP2U\NMEA\A.nmea", ...
                "C:\Users\1004t\주요문서\GPS\RTAP2U\NMEA\B.nmea", ...
                "C:\Users\1004t\주요문서\GPS\RTAP2U\NMEA\C.nmea", ...
                "C:\Users\1004t\주요문서\GPS\RTAP2U\NMEA\D.nmea" ...
            }, ...
            { ...
                "C:\Users\1004t\주요문서\GPS\Android\A.nmea", ...
                "C:\Users\1004t\주요문서\GPS\Android\B.nmea", ...
                "C:\Users\1004t\주요문서\GPS\Android\C.nmea", ...
                "C:\Users\1004t\주요문서\GPS\Android\D.nmea" ...
            }, ...
            { ...
                "C:\Users\1004t\주요문서\GPS\Iphone\A.log", ...
                "C:\Users\1004t\주요문서\GPS\Iphone\B.log", ...
                "C:\Users\1004t\주요문서\GPS\Iphone\C.log", ...
                "C:\Users\1004t\주요문서\GPS\Iphone\D.log" ...
            } ...
        }, ...
        'heights', { ...
            [1.41, 1.405, 1.405, 1.41], ... % RTAP2U 높이 (m 단위)
            [1.24, 1.25, 1.27, 1.29], ... % Android 높이
            [1.31, 1.315, 1.405, 1.31] ... % iPhone 높이
        });

    % RTAP2U 데이터를 처리하여 각 파일별 참값 계산
    fprintf('Processing RTAP2U data for true positions...\n');
    rtap2uData = processFiles(devices(1).filePaths, devices(1).heights);
    rtap2uTruePositions = []; % 각 파일별 참값 저장
    for j = 1:length(rtap2uData)
        if ~isempty(rtap2uData(j).data.xyzCoords)
            meanXYZ = mean(rtap2uData(j).data.xyzCoords, 1);
            rtap2uTruePositions = [rtap2uTruePositions; meanXYZ];
        end
    end

    % 각 기기별 평균값 저장 구조체 초기화
    deviceMeanValues = struct();
    allMeanValues = []; % 모든 기기의 평균값을 저장
    deviceLabels = {}; % 기기 이름 저장
    fileName = ["A" , "B", "C", "D"];

    % 다른 기기 데이터 처리
    for i = 2:length(devices) % RTAP2U는 참값으로만 사용
        fprintf('Processing data for %s...\n', devices(i).name);
        filesData = processFiles(devices(i).filePaths, devices(i).heights);
        meanValues = [];

        for j = 1:length(filesData)
            if ~isempty(filesData(j).data.xyzCoords)
                meanXYZ = mean(filesData(j).data.xyzCoords, 1);
                meanValues = [meanValues; meanXYZ];
                allMeanValues = [allMeanValues; meanXYZ];
                deviceLabels = [deviceLabels; devices(i).name];
            end
        end

        deviceMeanValues.(devices(i).name) = meanValues;
    end

    % RTAP2U 데이터 포함
    allMeanValues = [rtap2uTruePositions; allMeanValues];
    deviceLabels = [repmat({"RTAP2U"}, size(rtap2uTruePositions, 1), 1); deviceLabels];

    % 기기별 평균값 시각화
    visualizeMeanValues(allMeanValues, deviceLabels);
    analyzeDeviceErrors(deviceMeanValues, rtap2uTruePositions);

    % Call layered comparison visualization
    visualizeLayeredComparison(deviceMeanValues, rtap2uTruePositions);
    
    % NEV로 나타낸 사각형 3D 비교
    createRectangleFromNEV(deviceMeanValues, rtap2uTruePositions)

    % 시간에 따른 수평 및 수직 오차 그래프 + 3차원 오차 그래프
    HVErrorsOverTime(rtap2uTruePositions, devices, fileName);

    % 시간에 따른 NEV 오차 그래프
    NEVOverTime(rtap2uTruePositions, devices, fileName);

    % 시간에 따른 XYZ 오차 그래프
    XYZOverTime(rtap2uTruePositions, devices, fileName)

    % NEV 산점도  
    visualizeNEVFromRawData(rtap2uTruePositions, devices, fileName)
end

function filesData = processFiles(filePaths, receiverHeights)
    % 지정된 파일 경로에서 각 파일의 데이터를 처리
    filesData = struct('fileName', {}, 'data', {});

    timeWindow = 15 * 60; % 15분 (초 단위)

    for i = 1:length(filePaths)
        filePath = filePaths{i};
        parsedData = ReadNMEA(filePath);

        if isempty(parsedData)
            warning('No valid data in file: %s', filePath);
            continue;
        end

        % UTC 시간 필터링
        utcTimes = [parsedData.utcTime];
        startTime = min(utcTimes);
        endTime = startTime + timeWindow;
        validIdx = (utcTimes >= startTime & utcTimes <= endTime);

        % 유효 데이터만 저장
        fileData = struct();
        fileData.latitudes = [parsedData(validIdx).latitude]';
        fileData.longitudes = [parsedData(validIdx).longitude]';
        fileData.altitudes = [parsedData(validIdx).altitude]' - receiverHeights(i); % 수신기 높이 보정
        fileData.utcTimes = utcTimes(validIdx)';

        % XYZ 좌표 변환
        if ~isempty(fileData.latitudes)
            fileData.xyzCoords = convertToXYZ(fileData.latitudes, fileData.longitudes, fileData.altitudes);
        else
            fileData.xyzCoords = [];
        end

        % 파일 데이터를 구조체에 저장
        filesData(end+1).fileName = filePath; %#ok<AGROW>
        filesData(end).data = fileData;
    end
end

function visualizeMeanValues(meanValues, labels)
    % 기기별 평균값을 한 레이어에서 시각화
    figure('Name', 'Device Mean Values with Surfaces');
    hold on;
    grid on;

    % 기기별 기호 및 색상 설정
    symbols = struct('RTAP2U', 'o', 'Android', 's', 'iPhone', '^');
    colors = struct('RTAP2U', 'g', 'Android', 'y', 'iPhone', 'r');
    surfaceColors = struct('RTAP2U', [0.6, 1, 0.6], ... % 초록색
                       'Android', [1, 1, 0.6], ...  % 노란색
                       'iPhone', [1, 0.6, 0.6]);   % 빨간색

    uniqueLabels = unique(labels);
    for i = 1:length(uniqueLabels)
        deviceLabel = uniqueLabels{i};
        idx = strcmp(labels, deviceLabel);
        
        % 평균값 추출
        deviceMeanValues = meanValues(idx, :);

        % 점 표시
        scatter3(deviceMeanValues(:, 1), deviceMeanValues(:, 2), deviceMeanValues(:, 3), ...
            50, colors.(deviceLabel), symbols.(deviceLabel), 'filled', 'DisplayName', deviceLabel);

        % 면 생성 및 시각화 (convex hull 사용)
        if size(deviceMeanValues, 1) >= 3 % 최소 3점이 있어야 면 생성 가능
            k = convhull(deviceMeanValues(:, 1), deviceMeanValues(:, 2), deviceMeanValues(:, 3));
            trisurf(k, deviceMeanValues(:, 1), deviceMeanValues(:, 2), deviceMeanValues(:, 3), ...
                'FaceColor', surfaceColors.(deviceLabel), 'FaceAlpha', 0.5, 'EdgeColor', 'none');
        end
    end

    xlabel('X (m)'); ylabel('Y (m)'); zlabel('Z (m)');
    legend('show');
    title('Mean Positions and Surfaces of Devices');
    view(3);
    hold off;
end

function analyzeDeviceErrors(deviceMeanValues, rtap2uTruePositions)
    % 기기별 파일별 평균값에 대한 dXYZ와 dNEV 계산 및 시각화
    fileName = ["A" , "B", "C", "D"];

    fprintf('========================== Error Analysis for Devices =========================\n');
    devices = fieldnames(deviceMeanValues);

    for i = 1:length(devices)
        deviceName = devices{i};
        meanValues = deviceMeanValues.(deviceName);

        % dXYZ 계산
        dXYZ = meanValues - rtap2uTruePositions;

        % dNEV 계산
        dNEV = zeros(size(dXYZ));
        for j = 1:size(dXYZ, 1)
            dNEV(j, :) = xyz2topo(rtap2uTruePositions(j, :), meanValues(j, :));
        end

        % 수평 오차와 수직 오차 계산
        horizontalErrors = sqrt(dNEV(:, 1).^2 + dNEV(:, 2).^2); % sqrt(North^2 + East^2)
        verticalErrors = abs(dNEV(:, 3)); % Vertical 오차 (절대값)

        % 에러 출력
        fprintf('\nDevice: %s\n', deviceName);
        fprintf('-------------------------------------------------------------------------------\n');
        for j = 1:size(dXYZ, 1)
            fprintf('%s [XYZ 평균 오차] : [X] %10.6fm  | [Y] %10.6fm  | [Z] %10.6fm\n', ...
                fileName(j), dXYZ(j, 1), dXYZ(j, 2), dXYZ(j, 3));
            fprintf('  [NEV 평균 오차] : [N] %10.6fm  | [E] %10.6fm  | [V] %10.6fm\n', ...
                dNEV(j, 1), dNEV(j, 2), dNEV(j, 3));
            fprintf('  [수평 오차]     : %10.6fm  | [수직 오차] %10.6fm\n', ...
                horizontalErrors(j), verticalErrors(j));
        end
        fprintf('-------------------------------------------------------------------------------\n');

        % 시각화
        figure('Name', ['Errors for ', deviceName], 'NumberTitle', 'off'); % 새 figure 생성
        
        % dXYZ 시각화
        subplot(3, 1, 1);
        bar(dXYZ);
        title([deviceName, ' - dXYZ Errors']);
        xlabel('File');
        ylabel('Error (m)');
        legend({'dX', 'dY', 'dZ'}, 'Location', 'best');
        xticks(1:length(fileName)); % x축의 위치를 설정
        xticklabels(fileName);      % x축 레이블을 A, B, C, D로 변경
        
        % dNEV 시각화
        subplot(3, 1, 2);
        bar(dNEV);
        title([deviceName, ' - dNEV Errors']);
        xlabel('File');
        ylabel('Error (m)');
        legend({'North', 'East', 'Vertical'}, 'Location', 'best');
        xticks(1:length(fileName)); % x축의 위치를 설정
        xticklabels(fileName);      % x축 레이블을 A, B, C, D로 변경

        % 수평 및 수직 오차 시각화
        subplot(3, 1, 3);
        bar([horizontalErrors, verticalErrors]);
        title([deviceName, ' - Horizontal and Vertical Errors']);
        xlabel('File');
        ylabel('Error (m)');
        legend({'Horizontal', 'Vertical'}, 'Location', 'best');
        xticks(1:length(fileName)); % x축의 위치를 설정
        xticklabels(fileName);      % x축 레이블을 A, B, C, D로 변경

    end
end



function visualizeLayeredComparison(deviceMeanValues, rtap2uTruePositions)
    % 기기별 기호 및 색상 설정
    symbols = struct('RTAP2U', 'o', 'Android', 's', 'iPhone', '^');
    colors = struct('RTAP2U', 'g', 'Android', 'r', 'iPhone', 'b'); % 색깔 변경
    
    devices = fieldnames(deviceMeanValues);
    numFiles = size(rtap2uTruePositions, 1);

    for layer = 1:numFiles
        figure('Name', sprintf('Layer %d Comparison', layer), 'NumberTitle', 'off'); % 개별 figure 생성
        hold on;

        for i = 1:length(devices)
            deviceName = devices{i};
            meanValues = deviceMeanValues.(deviceName);

            if layer <= size(meanValues, 1)
                pos = meanValues(layer, :);

                scatter3(pos(1), pos(2), pos(3), 100, colors.(deviceName), symbols.(deviceName), ...
                    'DisplayName', deviceName);
            end
        end

        truePos = rtap2uTruePositions(layer, :);
        scatter3(truePos(1), truePos(2), truePos(3), 150, 'k', 's', 'filled', ...
            'DisplayName', 'RTAP2U True');

        % Customize plot
        title(sprintf('Layer %d Comparison', layer));
        xlabel('X (m)');
        ylabel('Y (m)');
        zlabel('Z (m)');
        legend('show');
        grid on;
        axis equal;
        hold off;
    end
end


function createRectangleFromNEV(deviceMeanValues, rtap2uTruePositions)
    % 사각형 구성 및 기기별 NEV 3D 시각화
    fileName = ["A", "B", "C", "D"];

    % 기기 이름
    devices = fieldnames(deviceMeanValues);

    % RTAP2U 참값
    rtap2uNevPositions = zeros(4, 3); % RTAP2U NEV 좌표 (4x3: [N, E, V])
    truePos = rtap2uTruePositions(1, :); % 기준점으로 첫 번째 참값 사용

    for fileIdx = 1:4
        if fileIdx <= size(rtap2uTruePositions, 1)
            % dNEV 계산: RTAP2U 자체 기준으로 변환
            dNEV = xyz2topo(truePos, rtap2uTruePositions(fileIdx, :));
            rtap2uNevPositions(fileIdx, :) = dNEV; % [N, E, V]
        else
            warning('Missing RTAP2U data for File %s', fileName(fileIdx));
        end
    end

    % 각 기기별 NEV 좌표 계산 및 저장
    allNevPositions = struct(); % 기기별 NEV 좌표 저장

    for i = 1:length(devices) % Android, iPhone 루프
        deviceName = devices{i};
        meanValues = deviceMeanValues.(deviceName);

        nevPositions = zeros(4, 3); % NEV 좌표 (4x3: [N, E, V] for 4 files)

        for fileIdx = 1:4 % 각 파일(A, B, C, D)
            if fileIdx <= size(meanValues, 1)
                devicePos = meanValues(fileIdx, :);

                % dNEV 계산
                dNEV = xyz2topo(truePos, devicePos);

                % NEV 좌표 저장 (N, E, V)
                nevPositions(fileIdx, :) = dNEV; % [N, E, V]
            else
                warning('Missing data for %s File %s', deviceName, fileName(fileIdx));
            end
        end

        % 기기별 NEV 좌표 저장
        allNevPositions.(deviceName) = nevPositions;
    end

    % 결과 시각화 (모든 기기 3D 사각형 및 RTAP2U 참값 사각형 포함)
    visualizeDeviceNEV3D(allNevPositions, rtap2uNevPositions);
end

function visualizeDeviceNEV3D(allNevPositions, rtap2uNevPositions)
    % 기기별 NEV 데이터 시각화 및 3D 사각형 생성
    figure('Name', '3D NEV Rectangles', 'NumberTitle', 'off');
    hold on;
    grid on;
    colors = struct('Android', 'r', 'iPhone', 'b', 'RTAP2U', 'g'); % 기기별 색상

    % RTAP2U 참값 사각형 추가
    plot3([rtap2uNevPositions(:, 2); rtap2uNevPositions(1, 2)], ... % E (x축)
          [rtap2uNevPositions(:, 1); rtap2uNevPositions(1, 1)], ... % N (y축)
          [rtap2uNevPositions(:, 3); rtap2uNevPositions(1, 3)], ... % V (z축)
          'LineWidth', 2, 'Color', colors.RTAP2U, 'DisplayName', 'RTAP2U True Rectangle');

    % 기기별 데이터 시각화
    devices = fieldnames(allNevPositions);
    for i = 1:length(devices)
        deviceName = devices{i};
        nevPositions = allNevPositions.(deviceName);

        % 점 시각화 (E, N, V 순서)
        scatter3(nevPositions(:, 2), nevPositions(:, 1), nevPositions(:, 3), 100, ...
            colors.(deviceName), 'filled', 'DisplayName', deviceName);

        % 사각형 연결 (E, N, V 순서) - 범례 제거
        for j = 1:4
            nextIdx = mod(j, 4) + 1; % 인덱스 순환
            plot3([nevPositions(j, 2), nevPositions(nextIdx, 2)], ... % E (x축)
                  [nevPositions(j, 1), nevPositions(nextIdx, 1)], ... % N (y축)
                  [nevPositions(j, 3), nevPositions(nextIdx, 3)], ... % V (z축)
                  'LineWidth', 2, 'Color', colors.(deviceName), 'HandleVisibility', 'off'); % 범례 숨김
        end
    end

    % 축 설정
    xlabel('East (m)');
    ylabel('North (m)');
    zlabel('Vertical (m)');
    title('3D NEV Rectangles');

    % Vertical(Z) 축 범위 확장 (위아래 2배)
    currentZLim = zlim; % 현재 Z축 범위 가져오기
    zlim([currentZLim(1) * 5, currentZLim(2) * 5]); % 위아래 다섯 배로 확장

    % 범례 표시
    legend('show');
    axis equal;
    hold off;
end


function HVErrorsOverTime(rtap2uTruePositions, devices, fileName)
    % RTAP2U 참값 기준으로 원시 데이터를 사용한 NEV 수평 및 수직 오차 계산 및 시각화 (안드로이드와 아이폰 분리)

    % 색상 설정
    colors = struct('Horizontal', 'r', 'Vertical', 'b');

    % 안드로이드와 아이폰 데이터를 각각 처리
    for i = 2:length(devices) % Android와 iPhone에 대해 처리
        deviceName = devices(i).name;

        % 새로운 figure 생성 (수평 및 수직 오차)
        figure('Name', sprintf('NEV Horizontal and Vertical Errors - %s', deviceName), 'NumberTitle', 'off');

        % 파일별 데이터 처리
        for fileIdx = 1:length(fileName)
            % 서브플롯 생성 (2x2 배열로 설정)
            subplot(2, 2, fileIdx); % 파일별 서브플롯 (2x2)
            hold on;
            grid on;

            % 원시 데이터 처리
            rawData = processFiles(devices(i).filePaths, devices(i).heights); % 원시 데이터

            if isempty(rawData(fileIdx).data.xyzCoords)
                continue;
            end

            % 원시 좌표와 시간 정보 가져오기
            rawCoords = rawData(fileIdx).data.xyzCoords;
            utcTimes = rawData(fileIdx).data.utcTimes;

            % 시간 기준 시작값 0으로 설정
            startTime = utcTimes(1); % 첫 번째 시간
            relativeTimes = utcTimes - startTime; % 상대 시간 계산

            % 수평 및 수직 오차 계산
            horizontalErrors = zeros(size(rawCoords, 1), 1);
            verticalErrors = zeros(size(rawCoords, 1), 1);
            truePosition = rtap2uTruePositions(fileIdx, :); % 파일별 참값 선택

            for k = 1:size(rawCoords, 1)
                dNEV = xyz2topo(truePosition, rawCoords(k, :)); % 파일별 참값과 비교
                horizontalErrors(k) = sqrt(dNEV(1)^2 + dNEV(2)^2); % 수평 오차
                verticalErrors(k) = abs(dNEV(3)); % 수직 오차
            end

            % 수평 및 수직 오차 산점도 시각화
            scatter(relativeTimes, horizontalErrors, 10, colors.Horizontal, 'filled', ...
                'DisplayName', 'Horizontal Error'); % 수평 오차
            scatter(relativeTimes, verticalErrors, 10, colors.Vertical, 'o', ...
                'DisplayName', 'Vertical Error'); % 수직 오차

            % 서브플롯 제목 및 레이블 설정
            title(sprintf('%s: Horizontal&Vertical Error', fileName(fileIdx)));
            xlabel('Time (s)');
            ylabel('Error (m)');
        end

        % 범례 추가 (각 서브플롯에 동일 범례 표시)
        legend('show');
    end

    % 3D 거리 오차 시각화를 위한 새로운 figure 생성
    for i = 2:length(devices) % Android와 iPhone에 대해 처리
        deviceName = devices(i).name;
    
        % 새로운 figure 생성 (3D 거리 오차 시각화)
        figure('Name', sprintf('3D Distance Errors - %s', deviceName), 'NumberTitle', 'off');
    
        % 파일별 데이터 처리
        for fileIdx = 1:length(fileName)
            % 서브플롯 생성 (2x2 배열로 설정)
            subplot(2, 2, fileIdx); % 파일별 서브플롯 (2x2)
            hold on;
            grid on;
    
            % 원시 데이터 처리
            rawData = processFiles(devices(i).filePaths, devices(i).heights); % 원시 데이터
    
            if isempty(rawData(fileIdx).data.xyzCoords)
                continue;
            end
    
            % 원시 좌표와 시간 정보 가져오기
            rawCoords = rawData(fileIdx).data.xyzCoords;
            utcTimes = rawData(fileIdx).data.utcTimes;
    
            % 시간 기준 시작값 0으로 설정
            startTime = utcTimes(1); % 첫 번째 시간
            relativeTimes = utcTimes - startTime; % 상대 시간 계산
    
            % 3D 거리 오차 계산
            distanceErrors = zeros(size(rawCoords, 1), 1); % 3D 거리 오차를 저장할 배열
            truePosition = rtap2uTruePositions(fileIdx, :); % 파일별 참값 선택
    
            for k = 1:size(rawCoords, 1)
                dNEV = xyz2topo(truePosition, rawCoords(k, :)); % 파일별 참값과 비교
                distanceErrors(k) = norm(dNEV); % 3D 거리 오차 계산
            end
    
            % 3D 거리 오차 산점도 시각화
            scatter(relativeTimes, distanceErrors, 10, 'r', 'filled', ...
                'DisplayName', sprintf('File %s', fileName(fileIdx)));
    
            % 서브플롯 제목 및 레이블 설정
            title(sprintf('%s: 3D Distance Errors', fileName(fileIdx)));
            xlabel('Time (s)');
            ylabel('3D Distance Error (m)');
        end
    
        % 범례 추가 (각 서브플롯에 동일 범례 표시)
        legend('show');
        hold off;
    end

end





function NEVOverTime(rtap2uTruePositions, devices, fileName)
    % RTAP2U 참값 기준으로 원시 데이터를 사용한 NEV 값 계산 및 시각화 (안드로이드와 아이폰 분리)

    % 색상 설정
    colors = struct('Android', 'r', 'iPhone', 'b');

    % 안드로이드와 아이폰 데이터를 각각 처리
    for i = 2:length(devices) % Android와 iPhone에 대해 처리
        deviceName = devices(i).name;

        % 새로운 figure 생성
        figure('Name', sprintf('NEV Values Over Time - %s', deviceName), 'NumberTitle', 'off');

        % 파일별 데이터 처리
        for fileIdx = 1:length(fileName)
            % 서브플롯 생성 (2x2 배열로 설정)
            subplot(2, 2, fileIdx); % 파일별 서브플롯 (2x2)
            hold on;
            grid on;

            % 원시 데이터 처리
            rawData = processFiles(devices(i).filePaths, devices(i).heights); % 원시 데이터
            
            if isempty(rawData(fileIdx).data.xyzCoords)
                continue;
            end
            
            % 원시 좌표와 시간 정보 가져오기
            rawCoords = rawData(fileIdx).data.xyzCoords;
            utcTimes = rawData(fileIdx).data.utcTimes;

            % 시간 기준 시작값 0으로 설정
            startTime = utcTimes(1); % 첫 번째 시간
            relativeTimes = utcTimes - startTime; % 상대 시간 계산
            
            % NEV 계산
            nevValues = zeros(size(rawCoords, 1), 3); % NEV 값을 저장할 2차원 배열 (초기화)
            truePosition = rtap2uTruePositions(fileIdx, :); % 파일별 참값 선택
            for k = 1:size(rawCoords, 1)
                dNEV = xyz2topo(truePosition, rawCoords(k, :)); % 파일별 참값과 비교
                nevValues(k, :) = dNEV; % 행(row) 단위로 값 추가
            end
            
            % NEV 값 시각화
            plot(relativeTimes, nevValues(:, 1), 'Color', 'r', 'LineStyle', '-', ...
                'DisplayName', 'North'); % North 값
            plot(relativeTimes, nevValues(:, 2), 'Color', 'b', 'LineStyle', '-', ...
                'DisplayName', 'East'); % East 값
            plot(relativeTimes, nevValues(:, 3), 'Color', 'g', 'LineStyle', '-', ...
                'DisplayName', 'Vertical'); % Vertical 값

            % 서브플롯 제목 및 레이블 설정
            title(sprintf('%s: NEV Errors Over Time ', fileName(fileIdx)));
            xlabel('시간 (s)');
            ylabel('NEV (m)');
        end

        % 범례 추가 (각 서브플롯에 동일 범례 표시)
        legend('show');
    end
end

function XYZOverTime(rtap2uTruePositions, devices, fileName)
    % RTAP2U 참값 기준으로 원시 데이터를 사용한 XYZ 오차 계산 및 시각화 (안드로이드와 아이폰 분리)

    % 색상 설정
    colors = struct('X', 'r', 'Y', 'b', 'Z', 'g');

    % 안드로이드와 아이폰 데이터를 각각 처리
    for i = 2:length(devices) % Android와 iPhone에 대해 처리
        deviceName = devices(i).name;

        % 새로운 figure 생성
        figure('Name', sprintf('XYZ Errors Over Time - %s', deviceName), 'NumberTitle', 'off');

        % 파일별 데이터 처리
        for fileIdx = 1:length(fileName)
            % 서브플롯 생성 (2x2 배열로 설정)
            subplot(2, 2, fileIdx); % 파일별 서브플롯 (2x2)
            hold on;
            grid on;

            % 원시 데이터 처리
            rawData = processFiles(devices(i).filePaths, devices(i).heights); % 원시 데이터
            
            if isempty(rawData(fileIdx).data.xyzCoords)
                continue;
            end
            
            % 원시 좌표와 시간 정보 가져오기
            rawCoords = rawData(fileIdx).data.xyzCoords;
            utcTimes = rawData(fileIdx).data.utcTimes;

            % 시간 기준 시작값 0으로 설정
            startTime = utcTimes(1); % 첫 번째 시간
            relativeTimes = utcTimes - startTime; % 상대 시간 계산
            
            % XYZ 오차 계산
            xyzErrors = rawCoords - rtap2uTruePositions(fileIdx, :); % 참값과의 차이 계산

            % XYZ 오차 시각화
            plot(relativeTimes, xyzErrors(:, 1), 'Color', colors.X, 'LineStyle', '-', ...
                'DisplayName', 'X Error'); % X 오차
            plot(relativeTimes, xyzErrors(:, 2), 'Color', colors.Y, 'LineStyle', '-', ...
                'DisplayName', 'Y Error'); % Y 오차
            plot(relativeTimes, xyzErrors(:, 3), 'Color', colors.Z, 'LineStyle', '-', ...
                'DisplayName', 'Z Error'); % Z 오차

            % 서브플롯 제목 및 레이블 설정
            title(sprintf('%s: XYZ Errors Over Time', fileName(fileIdx)));
            xlabel('Time (s)');
            ylabel('XYZ Error (m)');
        end

        % 범례 추가 (각 서브플롯에 동일 범례 표시)
        legend('show');
    end
end

function visualizeNEVFromRawData(rtap2uTruePositions, devices, fileNames)
    % RTAP2U 참값 기준으로 원시 XYZ 데이터를 NEV로 변환 후 기기별, 파일별로 Figure 생성
    % rtap2uTruePositions: RTAP2U 참값 좌표
    % devices: 기기 구조체
    % fileNames: 파일 이름 목록 (A, B, C, D)

    % 색상 및 기호 설정
    colors = struct('Android', 'r', 'iPhone', 'b'); % Android -> 빨간색, iPhone -> 파란색
    symbols = struct('Android', 'o', 'iPhone', '^');

    % 사용자 지정 범위 초기값 (원하는 값을 설정)
    xRange = [-5, 5]; % X축 범위 (East)
    yRange = [-5, 5]; % Y축 범위 (North)
    zRange = [-5, 5];   % Z축 범위 (Vertical)

    % 각 기기 처리 (RTAP2U는 제외)
    for i = 2:length(devices)
        deviceName = devices(i).name;
        filePaths = devices(i).filePaths;
        receiverHeights = devices(i).heights;

        % 각 파일 처리
        for fileIdx = 1:length(fileNames)
            % 새로운 Figure 생성 (기기별 파일별)
            figure('Name', sprintf('%s - File %s', deviceName, fileNames(fileIdx)), ...
                   'NumberTitle', 'off', 'Color', 'w'); % 배경 흰색 설정
            hold on;
            grid on;

            % 파일 데이터 읽기
            rawData = processFiles({filePaths{fileIdx}}, receiverHeights(fileIdx));
            if isempty(rawData.data.xyzCoords)
                warning('No valid data for %s File %s', deviceName, fileNames(fileIdx));
                continue;
            end

            % 원시 XYZ 데이터 가져오기
            xyzCoords = rawData.data.xyzCoords;
            truePos = rtap2uTruePositions(fileIdx, :); % 해당 파일의 RTAP2U 참값

            % NEV 계산
            nevValues = zeros(size(xyzCoords)); % [N, E, V] 초기화
            for k = 1:size(xyzCoords, 1)
                nevValues(k, :) = xyz2topo(truePos, xyzCoords(k, :)); % 원시 데이터 한 점씩 변환
            end

            % 산점도로 NEV 표시
            scatter3(nevValues(:, 2), nevValues(:, 1), nevValues(:, 3), 10, ...
                colors.(deviceName), symbols.(deviceName), 'filled');

            % 축 및 제목 설정
            xlabel('East (m)');
            ylabel('North (m)');
            zlabel('Vertical (m)');
            title(sprintf('%s - File %s', deviceName, fileNames(fileIdx)));
            axis equal;

            % 사용자 지정 축 범위 설정
            xlim(xRange);
            ylim(yRange);
            zlim(zRange);

            hold off;
        end
    end
end

