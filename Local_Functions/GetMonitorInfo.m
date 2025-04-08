function [info] = GetMonitorInfo(situation)

info.scrnum = 0;									% default presentation screen = 1st monitor
info.bigRect=Screen('Rect', info.scrnum);   				% Get size of presentation screen in local coordinates

switch situation
    
    case 'MacTest'
        %	Visual Angle Measurements at MacBook Pro Display Taken on June 25,
        %	2007
        info.screen_width_cm = 33;      % Define the screen width in cm
        info.screen_height_cm = 20.7;
        %	Screen dimensions, max viewable height 20.7 cm, max width = 33 cm
        % 	Distance from eye to screen = ~42 cm
        %	Dimensions of screen 1440 x 900 pixels
        %   visual_field_horizontal = atan(33/2/42)*180/pi*2 = 42.8955 deg, pixPerDeg = 1440/42.8955 = 33.57
        % 	visual_field_vertical  = atan(20.7/2/42)*180/pi*2 = 27.6870 deg, pixPerDeg = 900/27.6870 = 32.5062
        info.frameHz = 60;
        info.pixPerDeg = 33.0381;
        %     pixPerDeg = 40;
        info.calib_file = [];
        
    case 'Prisma'
        % Measurements of the Prisma projector image, taken by Ruben &
        % Laura on Aug 7 2017.
        % 
        % Viewing distance: 86.6 cm
        % Screen width: 37.1 cm
        % Screen height: 27.4 cm
        % Resolution: 1024 x 768 pixels
        % vf_hor = atan(37.1/2/86.6)*180/pi*2 = 24.1805 deg
        % vf_ver = atan(27.4/2/86.6)*180/pi*2 = 17.9792 deg
        % ppd_hor = 1024/24.1805 = 42.3482 pix/deg
        % ppd_ver = 768/17.9792 = 42.7160 pix/deg
        % ppd_avg = (42.34824+42.7160)/2 = 42.5321 pix/deg
        
        info.screen_width_cm = 37.1;
        info.screen_height_cm = 27.4;
        info.frameHz = 60;
        info.pixPerDeg = 42.5321;
        
        % Calibration file - REPLACE!!!
        info.calib_file = '/Users/viscomp/Desktop/Laura/Calibration/calib_07-Aug-2017_PicassoPrismafit.mat';
        
    case 'Blab2'
        
        % Viewing distance = 50 cm;
        % Resolution: 1024 x 768 pixels
        % vf_hor = atan(41/2/50)*180/pi*2 = 44.5873 deg
        % vf_ver = atan(30.5/2/50)*180/pi*2 = 33.9234 deg
        % ppd_hor = 1024/vf_hor = 22.9662 pix/deg
        % ppd_ver = 768/vf_ver = 22.6392 pix/deg
        % ppd_avg = (22.9662 + 22.6392)/2 = 22.8027 pix/deg
        
        info.screen_width_cm = 41;       % Define the screen width in cm
        info.screen_height_cm = 30.5;      % Define the screen height in cm
        % Calibration file
        info.calib_file = '/Users/viscomp/Desktop/Laura/Calibration/calib_30-Sep-2016_PicassoBehLab2.mat';
        
        info.frameHz = 60;
        
        info.pixPerDeg = 22.8027; %ADAPTED BY ANDREA BERTANA ON 6/26/2016 BASED ON ABOVE MEASURMENT WITH RESOLUTION 1024 * 768
        
    otherwise
        error('Invalid situation entered');
end


