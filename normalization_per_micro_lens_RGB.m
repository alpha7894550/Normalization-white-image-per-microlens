%% read and pre process input image
clc;
clear all;

% ---- Define your 4 base paths here (edit to your real folders) ----
base = "..\Calculate the white image based on a regular sequence\Sequences";
paths = {
    fullfile(base, "00_Plants_03", "TypeE_40398673",  "Raw","results")   % 1
    fullfile(base, "00_Plants_03", "TypeE_40398678",  "Raw","results")   % 2
    fullfile(base, "01_Bike_05", "TypeE_40398673",    "Raw","results/")  % 3
    fullfile(base, "01_Bike_05",    "TypeE_40398678", "Raw","results/")  % 4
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
% Ensure we work in debayered
nd = ndims(img);
sz = size(img);

if nd == 2
    disp('This is single-channel (could be Bayer or grayscale).');
elseif nd == 3 && sz(3) == 3
    disp('This is already RGB – no debayer needed.');
else
    error('Unexpected image format');
end
% If 16-bit, map to 8-bit before demosaic (MATLAB’s demosaic works on uint8/uint16)
%https://www.mathworks.com/help/images/ref/demosaic.html

if isa(img, 'uint16')
    maxVal = double(max(img(:)));
    raw8 = uint8(double(img) / maxVal * 255);
else
    raw8 = img; % already uint8
end
pattern = 'rggb';  % <-- change to your real pattern
rgb = demosaic(raw8, pattern);  % H×W×3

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
%% Create microlens center grid
% Column vectors a1, a2 form the 2D basis
a1 = [exp_D;                    0           ];
a2 = [exp_D/2;  (sqrt(3)/2) * exp_D];

B  = [a1, a2];  % 2x2

% --- Rotation (standard CCW) ---
R = [cos(exp_alpha), sin(exp_alpha);
     -sin(exp_alpha),  cos(exp_alpha)];

% Apply rotation to basis vectors
A = R * B;   % 2x2

% --- Image size & number of lattice points we can fit ---
[row_image, col_image] = size(img);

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
% %% Display
% figure;
% imshow(rgb, []);    % Show grayscale image, auto-scaled
% hold on;
% plot(cx, cy, 'r.', 'MarkerSize', 5);  % Overlay microlens centers
% title('Microlens Centers Overlayed on Raw Image');
%% Normalization the image per micro lens
%   img_out = normalizeMicrolens(img_in, centers, radius)
%
% Inputs:
%   img_in  : input image (2D, double or single, rgb)
%   centers : [N x 2] array of microlens centers [Cx, Cy]
%   radius  : scalar, radius of circular area (pixels)
%
% Output:
%   img_out : image with locally normalized microlens regions
%
% Each region is normalized to have mean = 1 (you can change this rule below)

% Work in double; read & write the same image
image_out = im2double(rgb);

% Ensure column vectors & same length
cx = cx(:); cy = cy(:);
assert(numel(cx)==numel(cy), 'cx and cy must have same length');

halfD   = floor(exp_D/2);
radius2 = halfD^2;

for k = 1:numel(cx)
    % scalar center for this microlens
    cxk = round(cx(k));    % column (x)
    cyk = round(cy(k));    % row    (y)

    % clip patch bounds
    % a is factor to increase the cover of crop image
    a = 1.5;
    x1 = max(cxk - (halfD*a), 1);
    x2 = min(cxk + (halfD*a), col_image);
    y1 = max(cyk - (halfD*a), 1);
    y2 = min(cyk + (halfD*a), row_image);
    if x1>x2 || y1>y2, continue; end

    % circular mask around (cxk, cyk) — vectorized
    [X, Y]   = meshgrid(x1:x2, y1:y2);
    localMask = (X - cxk).^2 + (Y - cyk).^2 < radius2*1.001;
    % ----- process each RGB channel separately -----
    for c = 1:ndims(rgb)
        % extract patch of this channel
        region = image_out(y1:y2, x1:x2, c);

        % normalize only inside the circle: min -> 0, max -> 1
        vals = region(localMask);
        if ~isempty(vals)
            vmin = min(vals);
            vmax = max(vals);
            if vmax > vmin
                region(localMask) = (vals - vmin) / (vmax - vmin);
            else
                region(localMask) = 0;  % constant region
            end
        end

        % write back to output
        image_out(y1:y2, x1:x2, c) = region;
    end
    % % Display
    % figure;
    % imshow(image_out, []);    % Show grayscale image, auto-scaled
    % hold on;
    % plot(cx, cy, 'r.', 'MarkerSize', 5);  % Overlay microlens centers
    % title('Microlens Centers Overlayed on Raw Image');
end
% View_Row_Col(rgb,row_image/2,col_image/2);
% View_Row_Col(image_out,row_ACimage/2,col_image/2);
%% Save the result
base1 = "Norm Result";
% Already choices in the input image 
paths_out = {
    fullfile(base1, "00_Plants_03", "TypeE_40398673")   % 1
    fullfile(base1, "00_Plants_03", "TypeE_40398678")   % 2
    fullfile(base1, "01_Bike_05", "TypeE_40398673")  % 3
    fullfile(base1, "01_Bike_05",    "TypeE_40398678")  % 4
};
outDir  = string(paths_out{choice}); 
if ~exist(outDir, 'dir')
    mkdir(outDir);
end
outDir = fullfile(outDir,strcat("Norm_",AverTypr));
imwrite(image_out,outDir);