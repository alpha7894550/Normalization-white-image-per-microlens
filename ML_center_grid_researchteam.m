
%%
clc;
clear all;

% ---- Define your 4 base paths here (edit to your real folders) ----
base = "..\Calculate the white image based on a regular sequence\Sequences";
paths = {
    fullfile(base, "00_Plants_03", "TypeE_40398673",  "Raw","results")   % 1
    fullfile(base, "00_Plants_03", "TypeE_40398678",  "Raw","results")   % 2
    fullfile(base, "01_Bike_05", "TypeE_40398673",    "Raw","results")  % 3
    fullfile(base, "01_Bike_05",    "TypeE_40398678", "Raw","results")  % 4
};

% ---- Ask user for choice 1..4 (with validation) ----
choice = input(['Path: \n' ...
    '00_Plants_03/TypeE_40398673   = 1\n' ...
    '00_Plants_03/TypeE_40398678   = 2\n' ...
    '01_Bike_05/TypeE_40398673     = 3\n' ...
    '01_Bike_05/TypeE_40398678     = 4\n Choose number: ']);
if ~isscalar(choice) || ~ismember(choice, 1:4)
    error('Invalid choice. Please enter 1, 2, 3, or 4.');
end
% ---- Selected input/output folders ----
inDir  = string(paths{choice});          % selected Raw folder

% Choosing average type
AverageType = input(['Choosing the averaging type of white image:\n' ...
    '1 image per second averaging white image type  = 1\n' ...
    '15 images from all sequence averaging type     = 2\n' ...
    'All Images averaging white image type          = 3\n' ...
    'Choose number: ']);
if ~isscalar(AverageType) || ~ismember(AverageType, 1:3)
    error('Invalid choice. Please enter 1, 2,or 3.');
end
%expected value for camera R32 in 2 mode
if choice == 1 || choice == 3 %Mode 1 
    exp_D = 39.192138671875; 
    exp_ox = -3.025878686458; 
    exp_oy = 30.278563499451; 
    exp_alpha = -0.000074751915;
else %Mode 2 
    exp_D = 39.195556640625; 
    exp_ox = 34.250000026077; 
    exp_oy = -9.312255424447; 
    exp_alpha = 0.000062287829;
end
if AverageType == 1
    AverTypr = "1Img_PerSec_AverWhiteImage.png";
elseif AverageType == 2
    AverTypr = "15ImagefromALlc_AverWhiteImage.png";
elseif AverageType == 3
    AverTypr = "AllImg_PerSec_AverWhiteImage.png";
end
img = imread(fullfile(inDir,AverTypr));
% Ensure we work in grayscale; FFT expects scalar field.
if ndims(img) == 3
    img = rgb2gray(img);
end
% --- Image size & number of lattice points we can fit ---
[row_image, col_image] = size(img);
[center1, lensTypes] = ML_center_contruct_Aymeric( ...
        [col_image/2,row_image/2], [0,0], exp_D, [0.5,0.866], ...
        [0,0], exp_alpha, 1);


%% Display
figure;
imshow(img, []);    % Show grayscale image, auto-scaled
hold on;
% make sure it's double for plotting
C = double(center1);              % centers(:,1)=x, centers(:,2)=y
% plot x vs y (OpenCV-style y-down). Keep image axis orientation.
plot(C(:,1)+col_image/2, C(:,2)+row_image/2, 'r.', 'MarkerSize', 6);
title('Microlens Centers Overlayed on Raw Image');