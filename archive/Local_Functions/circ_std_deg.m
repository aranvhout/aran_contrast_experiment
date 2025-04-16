function s = circ_std_deg(angles)

if length(angles)==1
    s = 0;
else
    s = circ_std(angles/180*2*pi)/(2*pi)*180;
    n = size(angles, 1);

    s = s*n/(n-1); %Proper normalization
end

end