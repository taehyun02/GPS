function [gd]=xyz2gd(xyz)

% 변수 설정
x = xyz(1);
y = xyz(2);
z = xyz(3);

%% GRS80: a = 6378137.0; f = 1/298.257222101;
a = 6378137.0; f = 1/298.257223563;
b = a*(1. - f);
e = sqrt((a^2 - b^2)/a^2);

% 경도 longitude
longitude = atan2(y,x)*180/pi;

if longitude > 180
    longitude = longitude - 360;
elseif longitude <-180
    longitude = longitude + 360;
end

% 위도
p = sqrt(x*x+y*y);
latitude0 = atan2(z,p*(1-e^2));

while(true)
    n0 = a^2/(sqrt(a^2*cos(latitude0)^2+b^2*sin(latitude0)^2));
    h = p/cos(latitude0)-n0;
    latitude = atan2(z,p*(1-e^2*n0/(n0+h)));
    if abs(latitude - latitude0) <= 1e-13
        break;
    
    else
        latitude0 = latitude;
    end

end

latitude = latitude*180/pi;

gd = [latitude longitude h];

end
