function visualizeData(fileData)
    % 시각화를 위한 색상 설정
    colors = lines(length(fileData)); % 각 파일에 대해 색상 지정

    % 5.1 3D 좌표 변화 시각화 (전체 그래프)
    figure;
    hold on;

    % 평균점들 저장을 위한 배열
    avgXYZAll = zeros(length(fileData), 3);

    % 각 파일에 대해 작업
    for i = 1:length(fileData)
        % 파일의 XYZ 좌표를 가져옴
        xyz = fileData(i).xyzCoords;

        % 각 파일의 평균 점 계산
        avgXYZ = mean(xyz, 1);  % 평균 X, Y, Z 좌표 계산
        avgXYZAll(i, :) = avgXYZ;  % 평균점을 저장

        % 3D 좌표 변화 시각화
        scatter3(xyz(:,1), xyz(:,2), xyz(:,3), 36, ...
                 'MarkerEdgeColor', colors(i,:), ...
                 'MarkerFaceColor', colors(i,:), ...
                 'DisplayName', fileData(i).filename);
        
        % 평균점 시각화
        plot3(avgXYZ(1), avgXYZ(2), avgXYZ(3), 'ko', ...
              'MarkerFaceColor', 'r', 'MarkerSize', 10, ...
              'DisplayName', sprintf('Avg %s', fileData(i).filename));
    end

    % 평균점을 연결하여 면을 만듦
    if size(avgXYZAll, 1) == 4
        x = avgXYZAll(:, 1);
        y = avgXYZAll(:, 2);
        z = avgXYZAll(:, 3);
        fill3(x, y, z, 'r', 'FaceAlpha', 0.5, 'EdgeColor', 'none');
    end

    % 그래프 레이블 설정
    xlabel('X (m)');
    ylabel('Y (m)');
    zlabel('Z (m)');
    title('전체 3D 좌표 변화 및 평균점으로 이루어진 면');
    legend('show');
    grid on;
    hold off;

    % 5. 파일별 3D 시각화 (각각의 레이어에 대해)
    figure;

    % 서브플롯 개수 계산 (동적 설정)
    numFiles = length(fileData);
    numRows = ceil(sqrt(numFiles)); % 행 개수
    numCols = ceil(numFiles / numRows); % 열 개수

    for i = 1:numFiles
        % 파일별 XYZ 좌표 평균값 계산
        avgXYZ = mean(fileData(i).xyzCoords, 1);

        % 동적 서브플롯 설정
        subplot(numRows, numCols, i);

        % 5.1 3D 좌표 시각화
        scatter3(fileData(i).xyzCoords(:,1), fileData(i).xyzCoords(:,2), fileData(i).xyzCoords(:,3), ...
                 36, 'MarkerEdgeColor', colors(i,:), ...
                 'MarkerFaceColor', colors(i,:), ...
                 'DisplayName', fileData(i).filename);
        hold on;

        % 평균값 표시
        plot3(avgXYZ(1), avgXYZ(2), avgXYZ(3), 'ko', ...
              'MarkerFaceColor', 'r', 'MarkerSize', 10, ...
              'DisplayName', '평균값');

        % 그래프 설정
        xlabel('X (m)');
        ylabel('Y (m)');
        zlabel('Z (m)');
        title(sprintf('%s의 3D 좌표 변화 및 평균값', fileData(i).filename));
        legend('show');
        grid on;
        hold off;
    end
end
