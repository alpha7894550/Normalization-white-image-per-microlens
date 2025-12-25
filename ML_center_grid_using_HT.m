%%
clc;
clear all;

% ---- Define your 4 base paths here (edit to your real folders) ----
base = "..\Data\White Image";
paths = {
    fullfile(base,  "TypeE_40398673_2266",  "TypeE_40398673_0000000459_Debayered.png")   % 1
    fullfile(base, "TypeE_40398678_2268",  "TypeE_40398678_0000013059_Debayered.png")   % 2 
};

white_image_type = input("type in white image type:\n" + ...
    "Type TypeE_40398673 white image - 1\n" + ...
    "TypeE_40398678 white image - 2\n" + ...
    "Input choosed type; ");
%expected value for camera R32 in 2 mode
if white_image_type == 1  %Mode 1 \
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
imgFile = paths{white_image_type};      % <-- cell -> string/char
assert(isfile(imgFile), "File not found: %s", imgFile);
img = imread(imgFile);
% Ensure we work in grayscale; FFT expects scalar field.
if ndims(img) == 3
    img = rgb2gray(img);
end
[row_image, col_image] = size(img);
[centers, radii] = imfindcircles(img,[round(exp_D-12) round(exp_D+12)], ...     % 
    "ObjectPolarity","dark"...
    ,'Sensitivity',0.95, ...
    'EdgeThreshold',0.02, ...
    'Method','PhaseCode');
% %% Display
% figure;
% imshow(img,[]); hold on; axis image ij
% plot(centers(:,1), centers(:,2),'r.','MarkerSize',8);
% plot(col_image/2 + exp_ox, row_image/2 + exp_oy, 'gx','MarkerSize',10,'LineWidth',2);
% legend({'Microlenses','Centers','Optical Center'},'TextColor','w');
% title('Detected Microlens Centers');
