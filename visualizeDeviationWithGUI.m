function visualizeDeviationWithGUI(fileData)
    % 전체 파일 수
    numFiles = length(fileData);
    
    % GUI 창 생성
    fig = uifigure('Name', 'Deviation', 'Position', [100, 100, 600, 400]);
    
    % 결과를 저장할 셀 배열 초기화
    results = cell(numFiles, 5);
    
    % 각 파일에 대해 작업
    for i = 1:numFiles
        % 파일의 XYZ 좌표
        xyz = fileData(i).xyzCoords;
        name = fileData(i).filename;
        % 각 축에 대한 편차 (standard deviation) 계산 (단위: cm)
        stdX = std(xyz(:, 1)) * 100;  % cm 단위로 변환
        stdY = std(xyz(:, 2)) * 100;  % cm 단위로 변환
        stdZ = std(xyz(:, 3)) * 100;  % cm 단위로 변환
        
        % XYZ 좌표의 평균값 계산
        avgXYZ = mean(xyz, 1);
        
        % 3D 총 표준편차 계산 (단위: cm)
        totalStd = sqrt(stdX^2 + stdY^2 + stdZ^2);
        
        % 결과를 셀 배열에 저장
        results{i, 1} = sprintf('%s',name);
        results{i, 2} = sprintf('%.2f cm', stdX);
        results{i, 3} = sprintf('%.2f cm', stdY);
        results{i, 4} = sprintf('%.2f cm', stdZ);
        results{i, 5} = sprintf('%.2f cm', totalStd);
    end
    assignin('base', 'DeviationResults', results);
    assignin('base', 'FileData', fileData);
    % 결과를 테이블 형식으로 표시
    uitable(fig, 'Data', results, 'ColumnName', {'File', 'X Std Dev', 'Y Std Dev', 'Z Std Dev', 'Total Std Dev'}, ...
            'Position', [50, 50, 500, 300]);
end
