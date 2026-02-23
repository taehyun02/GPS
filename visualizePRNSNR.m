function visualizePRNSNR(prnData)
    % PRN 번호 목록 가져오기
    prnList = fieldnames(prnData); 
    numPRNs = length(prnList);

    % 서브플롯 행과 열 계산 (모든 PRN을 한 페이지에 표시)
    subplotRows = ceil(sqrt(numPRNs)); % 행 개수
    subplotCols = ceil(numPRNs / subplotRows); % 열 개수

    % 새로운 Figure 생성
    figure('Name', 'PRN별 SNR 변화 - 전체', ...
           'Position', [100, 100, 1600, 900]); % 창 크기 조정

    % PRN 번호별 데이터 시각화
    for i = 1:numPRNs
        % 현재 PRN 데이터 가져오기
        prn = prnList{i};
        timeData = prnData.(prn).Time;
        snrData = prnData.(prn).SNR;

        % 서브플롯에 그래프 그리기
        subplot(subplotRows, subplotCols, i);
        plot(timeData, snrData, 'LineWidth', 1.5, 'DisplayName', sprintf('PRN %s', prn));

        % 서브플롯 설정
        xlabel('시간');
        ylabel('SNR 값 (dB-Hz)');
        title(sprintf('PRN %s SNR 변화', prn));
        grid on;
    end

    % 그래프 간 간격 자동 조정
    sgtitle('PRN별 SNR 변화 (전체 PRN)');
end
