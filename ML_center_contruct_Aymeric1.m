%% Read input image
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
    exp_BaseY_x = 0.500000000000; %(lens)
    exp_BaseY_y = 0.866025388241; %(lens)
else %Mode 2 
    exp_D = 39.195556640625; 
    exp_ox = 34.250000026077; 
    exp_oy = -9.312255424447; 
    exp_alpha = 0.000062287829;
    exp_BaseY_x = 3.000000000000; %(lens)
    exp_BaseY_y = 0.866025388241; %(lens)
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
if ndims(img) == 1
    pattern      = 'rggb';   % <-- set your CFA pattern: rggb / bggr / gbrg / grbg
    img = demosaic(img,pattern);
end

%% createGrid  Define microlens grid (MATLAB port of MicroLensGrid::createGrid)
%
% Inputs (structs with fields .x, .y):
%   mImgCenter    - image center (struct with fields x, y)
%   mOffset       - offset (struct with fields x, y)
%   mLensBaseY    - lens base vector (struct with fields x, y)
%   mOffsetOpenCV - OpenCV-style offset (struct with fields x, y)
%   lensDiameter  - microlens diameter (scalar)
%   rotation      - rotation angle in radians (scalar)
%   doRotationOnGrid - logical, whether to apply rotation on grid
%
% Outputs:
%   mMlList        - [N x 4] matrix: [lensId, lensType, centerX, centerY]
%   mMicroLenseCnt - total number of microlenses

%% Define input parameter
%take image parameter
[H,W]=size(img);

mImgCenter = struct();
mImgCenter.x = W / 2;   % 
mImgCenter.y = H / 2;   % 

mOffset = struct();
mOffset.x = exp_ox;   % hoặc giá trị bạn có
mOffset.y = exp_oy; %- offset (struct with fields x, y)

mLensBaseY    = struct();%- lens base vector (struct with fields x, y)
mLensBaseY.x  = exp_BaseY_x;
mLensBaseY.y  = exp_BaseY_y;

mOffsetOpenCV = struct();%- OpenCV-style offset (struct with fields x, y)
%grid offset in opencv coordinates
mOffsetOpenCV.x = mOffset.x + mImgCenter.x;
mOffsetOpenCV.y = -mOffset.y + mImgCenter.y;

lensDiameter  = exp_D;%- microlens diameter (scalar)
rotation      = exp_alpha;%- rotation angle in radians (scalar)
doRotationOnGrid = 1;%- logical, whether to apply rotation on grid

%%
% --- defining lens grid
% we allow micro lens centers to be outside the sensor region
xImMin = -mImgCenter.x - mOffset.x - lensDiameter / 2.0;
xImMax =  mImgCenter.x - mOffset.x + lensDiameter / 2.0;

yImMin = -mImgCenter.y - mOffset.y - lensDiameter / 2.0;
yImMax =  mImgCenter.y - mOffset.y + lensDiameter / 2.0;

% float xImMin = -mImgCenter.x-offset.x+lensDiameter/2.0f+1.0f;
% float xImMax = mImgCenter.x-offset.x-lensDiameter/2.0f-1.0f;
%
% float yImMin = -mImgCenter.y-offset.y+lensDiameter/2.0f+1.0f;
% float yImMax = mImgCenter.y-offset.y-lensDiameter/2.0f-1.0f;

% --- lens grid margins
% grid 1
xLensMinGrid1 = ceil(xImMin / lensDiameter);
xLensMaxGrid1 = floor(xImMax / lensDiameter);

yLensMinGrid1 = ceil(yImMin / (2.0 * mLensBaseY.y * lensDiameter));
yLensMaxGrid1 = floor(yImMax / (2.0 * mLensBaseY.y * lensDiameter));

% grid 2
xLensMinGrid2 = ceil(xImMin / lensDiameter - mLensBaseY.x - 1.0);
xLensMaxGrid2 = floor(xImMax / lensDiameter - mLensBaseY.x - 1.0);

yLensMinGrid2 = ceil(yImMin / (2.0 * mLensBaseY.y * lensDiameter) - 0.5);
yLensMaxGrid2 = floor(yImMax / (2.0 * mLensBaseY.y * lensDiameter) - 0.5);

% --- total microlens count
mMicroLenseCnt  = (xLensMaxGrid1 - xLensMinGrid1 + 1) * (yLensMaxGrid1 - yLensMinGrid1 + 1);
mMicroLenseCnt  = mMicroLenseCnt + ...
                (xLensMaxGrid2 - xLensMinGrid2 + 1) * (yLensMaxGrid2 - yLensMinGrid2 + 1);

lensId      = -1;  % will be incremented to start at 0 like in C++
listIndex   = 1;
centerX     = NaN; centerY     = NaN;
centerXTmp  = NaN; centerYTmp  = NaN;
cosAlpha    = NaN; sinAlpha    = NaN;

% create a table for center
mMlList = zeros(0, 4);   % 4 columns: lensId, lensType, centerX, centerY
listIndex = 1;

if doRotationOnGrid
cosAlpha = cos(rotation);
sinAlpha = sin(rotation);
end

% --- grid 1
for x = xLensMinGrid1:xLensMaxGrid1
lensType = mod(x, 3);
if lensType < 0
  lensType = lensType + 3;
end

if doRotationOnGrid
  centerXTmp = double(x) * lensDiameter;
else
  centerX = mOffsetOpenCV.x + double(x) * lensDiameter;
end

for y = yLensMinGrid1:yLensMaxGrid1
      lensId = lensId + 1;
    
  if doRotationOnGrid
        centerYTmp = double(y) * lensDiameter * 2.0 * mLensBaseY.y;
        centerX = mOffsetOpenCV.x + (centerXTmp * cosAlpha - centerYTmp * sinAlpha);
        centerY = mOffsetOpenCV.y - (centerXTmp * sinAlpha + centerYTmp * cosAlpha);
      else
        centerY = mOffsetOpenCV.y - double(y) * lensDiameter * 2.0 * mLensBaseY.y;
      end
    
      % store: [lensId, lensType, centerX, centerY]
      mMlList(listIndex, :) = [lensId, lensType, centerX, centerY];
      listIndex = listIndex + 1;
    end
end

% --- grid 2
for x = xLensMinGrid2:xLensMaxGrid2
    lensType = mod(x, 3);
    if lensType < 0
      lensType = lensType + 3;
    end
    
    if doRotationOnGrid
      centerXTmp = (double(x) + 1.0 + mLensBaseY.x) * lensDiameter;
    else
      centerX = mOffsetOpenCV.x + (double(x) + 1.0 + mLensBaseY.x) * lensDiameter;
    end
    
    for y = yLensMinGrid2:yLensMaxGrid2
      lensId = lensId + 1;
    
      if doRotationOnGrid
        centerYTmp = (double(y) * 2.0 + 1.0) * mLensBaseY.y * lensDiameter;
        centerX = mOffsetOpenCV.x + (centerXTmp * cosAlpha - centerYTmp * sinAlpha);
        centerY = mOffsetOpenCV.y - (centerXTmp * sinAlpha + centerYTmp * cosAlpha);
      else
        centerY = mOffsetOpenCV.y - ((double(y) * 2.0 + 1.0) * mLensBaseY.y) * lensDiameter;
      end
    
      % store: [lensId, lensType, centerX, centerY]
      mMlList(listIndex, :) = [lensId, lensType, centerX, centerY];
      listIndex = listIndex + 1;
    end
end
    % Display
    figure;
    imshow(img, []);    % Show grayscale image, auto-scaled
    hold on;
    plot( mMlList(:,3),  mMlList(:,4), 'r.', 'MarkerSize', 10);  % Overlay microlens centers
    title('Microlens Centers Overlayed on Raw Image');