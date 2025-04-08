function evenresult = roundEven(input)

% evenresult = roundEven(input)
% This function rounds the input floating point number to the nearest even
% integer. If the input number is integer, it will be converted to a
% floating point number.

evenresult = nan(size(input));
for i = 1:length(input)
    if round(input(i)) == input(i), input(i) = input(i) + 0.000000001; end
    if ~mod(ceil(input(i)),2)
        evenresult(i) = ceil(input(i));
    else
        evenresult(i) = floor(input(i));
    end
end

end