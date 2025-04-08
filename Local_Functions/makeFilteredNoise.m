function im = makeFilteredNoise(width, ori, oriSD, SF, SFSD, ppd, phase, smooth)
%MAKEFILTEREDNOISE 
% Makes a filtered noise image with the desired orientation distribution.

if nargin < 1
    %Example
    width = 500;
    ori = 30;
    oriSD = 5;
    ppd = 50;
    SF = 1;
    SFSD = 0.3;
end
if nargin < 8, smooth = []; end
if nargin < 7, phase = []; end


% [x, y] = meshgrid(linspace(-1, 1, width));
[x, y] = freqspace(width);
[x, y] = meshgrid(x, y);
pol = mod(angle(x + 1i*y)+pi/2, 2*pi); %Direction in [0, 2pi] (this is orthogonal to orientation)

a1 = abs(angle(exp(1i * (ori/180*pi - pol))))/(2*pi)*180;
% a2 = abs(angle(exp(1i * (ori/180*pi + pi - pol))))/(2*pi)*180;


Nyquist_period_pix = 2;
Nyquist_period_deg = Nyquist_period_pix / ppd;
Nyquist_frequency = 1/Nyquist_period_deg;

[x, y] = freqspace(width);
[x, y] = meshgrid(x, y);
eccenSF = sqrt(x.^2+y.^2).*Nyquist_frequency;

fun_g = @(X, mu, sd) 1/sqrt(2*pi*sd^2) * exp((X-mu).^2./(-2*sd^2));

    
    
    %mu = a * b;
    %sigma = sqrt(a*b^2)
    %a = mu^2 / sigma^2
    %b = sigma^2 / mu

    % a = SF^2/SFSD^2;
    % b = SFSD^2 / SF;
    % sf_filter = gampdf(eccenSF, a, b);

ori_filter = fun_g(a1, 0, oriSD);
sf_filter = fun_g(eccenSF, SF, SFSD);        
comb_filter = ori_filter .* sf_filter;       
comb_filter(comb_filter<1e-4) = 0;

if smooth
    smooth_filter = fspecial('gaussian', 10, 4);
    comb_filter = filter2(smooth_filter, comb_filter);
end

if isempty(phase)
    % Random phases
%     phases = rand(width)*2*pi-pi;
    phase = linspace(-pi, pi, sum(comb_filter(:)>0)+1); 
    phase(end) = [];    
    phases = zeros(width);    
    phases(comb_filter>0) = Shuffle(phase);
else
    % Uniform phase
    phases = ones(width)*mod(phase, 2*pi)-pi;
end
fourier_im = comb_filter .* exp(1i * phases);

im = real(ifft2(ifftshift(fourier_im)));

if nargout < 1
    imt = im-min(im(:));
    imt = imt/max(imt(:));
%     figure; imagesc(im); colormap gray
    figure; 
    subplot(2,3,[1 4]);
    imagesc(-comb_filter); colormap gray; axis equal
    set(gca, 'Xgrid', 'on', 'Ygrid', 'on')
    subplot(2,3,2);
    imshow(imt);        
    subplot(2,3,[3 6]);
    plot(eccenSF(comb_filter>0), phases(comb_filter>0), 'o');
    subplot(2,3,5);
    polar(phases(comb_filter>0), eccenSF(comb_filter>0), 'o');
end
end
