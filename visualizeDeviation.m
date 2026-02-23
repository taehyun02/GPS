function visualizeDeviation(fileData)
    % 전체 파일 수
    numFiles = length(fileData);
    
    % 서브플롯 설정 (파일 수에 맞게 2행 2열 또는 그 이상의 레이아웃을 사용)
    figure;
    
    % 각 파일에 대해 작업
    for i = 1:numFiles
        % 서브플롯 설정 (2행 2열로 배치)
        subplot(2, 2, i); % 필요에 따라 레이아웃 크기 조정
        
        % 파일의 XYZ 좌표
        xyz = fileData(i).xyzCoords;
        
        % 각 축에 대한 편차 (standard deviation) 계산 (단위: cm)
        stdX = std(xyz(:, 1)) * 100;  % cm 단위로 변환
        stdY = std(xyz(:, 2)) * 100;  % cm 단위로 변환
        stdZ = std(xyz(:, 3)) * 100;  % cm 단위로 변환
        
        % XYZ 좌표의 평균값 계산
        avgXYZ = mean(xyz, 1);
        
        % 편차를 표시할 범위 (평균값 +/− 표준편차)
        xDeviation = [avgXYZ(1) - stdX, avgXYZ(1) + stdX];
        yDeviation = [avgXYZ(2) - stdY, avgXYZ(2) + stdY];
        zDeviation = [avgXYZ(3) - stdZ, avgXYZ(3) + stdZ];
        
        % 3D 좌표와 함께 편차 범위 시각화
        scatter3(xyz(:, 1), xyz(:, 2), xyz(:, 3), 36, 'MarkerEdgeColor', 'b', 'MarkerFaceColor', 'b', 'DisplayName', sprintf('File %d', i));
        hold on;
        
        % 평균값 시각화
        plot3(avgXYZ(1), avgXYZ(2), avgXYZ(3), 'ko', 'MarkerFaceColor', 'r', 'MarkerSize', 10, 'DisplayName', '평균값');
        
        % 편차 범위 시각화 (평균값을 기준으로 상하로 표준편차 표시)
        plot3([xDeviation(1), xDeviation(2)], [avgXYZ(2), avgXYZ(2)], [avgXYZ(3), avgXYZ(3)], 'k--', 'DisplayName', sprintf('X Deviation File %d', i));
        plot3([avgXYZ(1), avgXYZ(1)], [yDeviation(1), yDeviation(2)], [avgXYZ(3), avgXYZ(3)], 'k--', 'DisplayName', sprintf('Y Deviation File %d', i));
        plot3([avgXYZ(1), avgXYZ(1)], [avgXYZ(2), avgXYZ(2)], [zDeviation(1), zDeviation(2)], 'k--', 'DisplayName', sprintf('Z Deviation File %d', i));
        
        % 그래프 설정
        xlabel('X (cm)');
        ylabel('Y (cm)');
        zlabel('Z (cm)');
        title(sprintf('File %d의 3D 좌표 변화 및 편차', i));
        grid on;
        legend('show');
        
        % 축 범위 조정: 편차 범위 내에서 2배 확대 (보정된 범위로 설정)
        xlim([avgXYZ(1) - stdX, avgXYZ(1) + stdX]);
        ylim([avgXYZ(2) - stdY, avgXYZ(2) + stdY]);
        zlim([avgXYZ(3) - stdZ, avgXYZ(3) + stdZ]);
        
        hold off;
    end
end
