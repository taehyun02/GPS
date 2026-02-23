function [dnev] = xyz2topo(true_position, com_position)
    % true_position과 com_position 간의 차이값 계산 (방향 포함)
    dxyz = true_position - com_position;
    
    % com_position을 위도 및 경도로 변환
    position = xyz2gd(com_position); % 위도, 경도, 고도 반환 가정
    latitude = position(1) * pi / 180;
    longitude = position(2) * pi / 180;
    
    % Topocentric 변환 행렬
    mat = [-sin(latitude) * cos(longitude), -sin(latitude) * sin(longitude), cos(latitude);
           -sin(longitude),                cos(longitude),               0;
            cos(latitude) * cos(longitude), cos(latitude) * sin(longitude), sin(latitude)];
    
    % Topocentric 좌표로 변환
    dnev = mat * dxyz';
end
