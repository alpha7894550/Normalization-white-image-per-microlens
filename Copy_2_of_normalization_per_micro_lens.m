%% Reading the inputs image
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

%read all the image inside result folder
whiteFiles = [
    "1Img_PerSec_AverWhiteImage.png"
    "15ImagefromALlc_AverWhiteImage.png"
    "AllImg_PerSec_AverWhiteImage.png"
];
imgs = cell(numel(whiteFiles), 1);

for k = 1:numel(whiteFiles)
    AverTypr = whiteFiles(k);
    imgs{k} = imread(fullfile(inDir, AverTypr));
end

%% Create the ML center grid 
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
[row_image, col_image] = size(imgs{1});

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
% Ensure column vectors & same length
cx = cx(:); cy = cy(:);
assert(numel(cx)==numel(cy), 'cx and cy must have same length');

halfD   = floor(exp_D/2);
radius2 = halfD^2;
%% Starting to normalize per micro lens the white image
% 1st Step debayered all image
%creaet cell to store the debayered image 
rgb = cell(numel(whiteFiles), 1);
for i = 1:numel(imgs)
    temp_img = imgs{i};
    % Ensure we work in debayered
    nd = ndims(temp_img);
    sz = size(temp_img);
    
    if nd == 2
        disp('This is single-channel (could be Bayer or grayscale).');
    elseif nd == 3 && sz(3) == 3
        disp('This is already RGB – no debayer needed.');
    else
        error('Unexpected image format');
    end
    % If 16-bit, map to 8-bit before demosaic (MATLAB’s demosaic works on uint8/uint16)
    %https://www.mathworks.com/help/images/ref/demosaic.html
    
    if isa(temp_img, 'uint16')
        maxVal = double(max(temp_img(:)));
        raw8 = uint8(double(temp_img) / maxVal * 255);
    else
        raw8 = temp_img; % already uint8
    end
    pattern = 'rggb';  % <-- change to your real pattern
    rgb{i} = demosaic(raw8, pattern);  % H×W×3
    
    % Normalization per micro lens
    image_out = rgb{i};
    for k = 1:2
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
    
        % extract patch from image_out
        region = image_out(y1:y2, x1:x2);
    
        % circular mask around (cxk, cyk) — vectorized
        [X, Y]   = meshgrid(x1:x2, y1:y2);
        localMask = (X - cxk).^2 + (Y - cyk).^2 < radius2*1.001;
    
        % normalize only inside the circle: min -> 0, max -> 1
        vals = region(localMask);
        if ~isempty(vals)
            vmin = min(vals);
            vmax = max(vals);
            if vmax > vmin
                region(localMask) = (vals - vmin) / (vmax - vmin);
            else
                region(localMask) = 0; % constant region
            end
        end
    
        % write back
        image_out(y1:y2, x1:x2) = region;
        % Display
        figure;
        imshow(temp_img, []);    % Show grayscale image, auto-scaled
        hold on;
        plot(cx, cy, 'r.', 'MarkerSize', 5);  % Overlay microlens centers
        title('Microlens Centers Overlayed on Raw Image');
    end
    View_Row_Col(temp_img,row_image/2,col_image/2);
    View_Row_Col(temp_img,row_image/2,col_image/2);
end


% 
% %   img_out = normalizeMicrolens(img_in, centers, radius)
% %
% % Inputs:
% %   img_in  : input image (2D, double or single)
% %   centers : [N x 2] array of microlens centers [Cx, Cy]
% %   radius  : scalar, radius of circular area (pixels)
% %
% % Output:
% %   img_out : image with locally normalized microlens regions
% %
% % Each region is normalized to have mean = 1 (you can change this rule below)
% 
% % Work in double; read & write the same image
% image_out = im2double(img);
% [row_image, col_image] = size(image_out);
% 
% % Ensure column vectors & same length
% cx = cx(:); cy = cy(:);
% assert(numel(cx)==numel(cy), 'cx and cy must have same length');
% 
% halfD   = floor(exp_D/2);
% radius2 = halfD^2;
% 
% for k = 1:2
%     % scalar center for this microlens
%     cxk = round(cx(k));    % column (x)
%     cyk = round(cy(k));    % row    (y)
% 
%     % clip patch bounds
%     % a is factor to increase the cover of crop image
%     a = 1.5;
%     x1 = max(cxk - (halfD*a), 1);
%     x2 = min(cxk + (halfD*a), col_image);
%     y1 = max(cyk - (halfD*a), 1);
%     y2 = min(cyk + (halfD*a), row_image);
%     if x1>x2 || y1>y2, continue; end
% 
%     % extract patch from image_out
%     region = image_out(y1:y2, x1:x2);
% 
%     % circular mask around (cxk, cyk) — vectorized
%     [X, Y]   = meshgrid(x1:x2, y1:y2);
%     localMask = (X - cxk).^2 + (Y - cyk).^2 < radius2*1.001;
% 
%     % normalize only inside the circle: min -> 0, max -> 1
%     vals = region(localMask);
%     if ~isempty(vals)
%         vmin = min(vals);
%         vmax = max(vals);
%         if vmax > vmin
%             region(localMask) = (vals - vmin) / (vmax - vmin);
%         else
%             region(localMask) = 0; % constant region
%         end
%     end
% 
%     % write back
%     image_out(y1:y2, x1:x2) = region;
%     % Display
%     figure;
%     imshow(img, []);    % Show grayscale image, auto-scaled
%     hold on;
%     plot(cx, cy, 'r.', 'MarkerSize', 5);  % Overlay microlens centers
%     title('Microlens Centers Overlayed on Raw Image');
% end
% View_Row_Col(img,row_image/2,col_image/2);
% View_Row_Col(image_out,row_image/2,col_image/2);