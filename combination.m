ML_center_grid_using_HT;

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

%%
input_image = img;

%Generate the microlens center grid
%   Image coords: row = down, col = right.
%   Paper mapping: [c_x; c_y] = [o_x; o_y] + (D/√3)[[1 1/2]; [0 √3/2]] R(alpha) [x;y]
%   The origin locate at the top left corner of the image
%   With c_x= row, c_y= col and o_x= o_row, o_y= o_col:
%   [row; col] = [o_row; o_col] + A * [x; y]
%   
%   Note that in MATLAB default x -> col and y -> row

% Inputs
%   imgH, imgW : image size (rows, cols)
%   D          : microlens pitch (pixels)
%   alpha      : rotation (radians), CCW in a Cartesian frame
%   o_row      : row offset (pixels)  <-- paper's ox
%   o_col      : col offset (pixels)  <-- paper's oy
%
% Outputs
%   r, c       : column vectors of row/col centers inside image
%   xy_idx     : integer lattice indices [x y] for each (r,c)

%   Based on the RAYTRIX document, the coordination is the same from MATLAB
%   which ox is number of column and oy is number of row
%   the basis vector include (x,y) = (1/2,1) and (sqrt(3)/2,0)
%   The Raytrix document mapping will be like this
%   Paper mapping: [c_x; c_y] = [o_x; o_y] + (D)[[1 0]; [1/2 √3/2]] R(alpha-clockwise rotation) [x;y]
%   The origin locate at the top left corner of the image

% Column vectors a1, a2 form the 2D basis
B = [1, 1/2; 0, sqrt(3)/2];

% --- Rotation (standard CCW) ---
R = [cos(exp_alpha), sin(exp_alpha);
     -sin(exp_alpha),  cos(exp_alpha)];

% Apply rotation to basis vectors
A = exp_D*R * B;   % 2x2

% --- Image size & number of lattice points we can fit ---
[row_image, col_image] = size(input_image);

% Conservative counts along each axis
row_count = floor(row_image / (exp_D*sqrt(3)/2))*1.5;
col_count = floor(col_image / (exp_D))*1.5;

% --- Integer grid indices (centered around 0) ---
% J ~ "x" (columns), I ~ "y" (rows)
[J, I] = meshgrid( -floor(col_count/2) : floor((col_count)/2-1), ...
                   -floor(row_count/2) : floor((row_count)/2)-1);

% Flatten to 2xN for matrix multiply
xy = [J(:)'; I(:)'];

% --- Centers: center of image + global offset + lattice transform ---
c0 = [col_image/2; row_image/2];        % image center (x; y)
t  = [exp_ox;       exp_oy     ];       % user offset  (x; y)

grid_points = c0 + t + A * xy;          % 2xN

% Vector outputs
cx = grid_points(1, :);
cy = grid_points(2, :);
epsb = 1e-9;
in = (cx >= 1-epsb) & (cx <= col_image+epsb) & (cy >= 1-epsb) & (cy <= row_image+epsb);
cx = cx(in);  cy = cy(in);

[center1, lensTypes] = ML_center_contruct_Aymeric( ...
        [col_image/2,row_image/2], [exp_ox,exp_oy], exp_D, [0.5,0.866], ...
        [0,0], exp_alpha, 1);

%% Display
figure;
imshow(input_image, []);    % Show grayscale image, auto-scaled
hold on;
% Display the reseach team result using green dot
% make sure it's double for plotting
C = double(center1);              % centers(:,1)=x, centers(:,2)=y
% plot x vs y (OpenCV-style y-down). Keep image axis orientation.
plot(C(:,1)+col_image/2, C(:,2)+row_image/2, 'g.', 'MarkerSize', 6);
% Display the paper microlens grid using red dot
plot(cx, cy, 'r.', 'MarkerSize', 5);  % Overlay microlens centers
% Display the HT microlens grid using blue dot
plot(centers(:,1), centers(:,2),'b.','MarkerSize',8);

plot(round(col_image/2+exp_ox),(row_image/2+exp_oy),'gx','MarkerSize',10);
title('Microlens Centers Overlayed on Raw Image');
