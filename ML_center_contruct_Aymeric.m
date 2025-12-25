function [centers, lensTypes] = ML_center_contruct_Aymeric( ...
        imCenter, offset, lensDiameter, lensBaseY, ...
        offsetOpenCV, rotation, doRotationOnGrid)

% ---- 1) Image-space limits (allow centers outside sensor)
xImMin = -imCenter(1) - offset(1) - lensDiameter/2;
xImMax =  imCenter(1) - offset(1) + lensDiameter/2;

yImMin = -imCenter(2) - offset(2) - lensDiameter/2;
yImMax =  imCenter(2) - offset(2) + lensDiameter/2;

% ---- 2) Grid extents (match C++ integer math: ceil(...) / truncation)
% grid 1
xLensMinGrid1 = ceil( xImMin / lensDiameter );
xLensMaxGrid1 = fix(  xImMax / lensDiameter );

yLensMinGrid1 = ceil( yImMin / (2 * lensBaseY(2) * lensDiameter) );
yLensMaxGrid1 = fix(  yImMax / (2 * lensBaseY(2) * lensDiameter) );

% grid 2
xLensMinGrid2 = ceil( xImMin / lensDiameter - lensBaseY(1) - 1.0 );
xLensMaxGrid2 = fix(  xImMax / lensDiameter - lensBaseY(1) - 1.0 );

yLensMinGrid2 = ceil( yImMin / (2 * lensBaseY(2) * lensDiameter) - 0.5 );
yLensMaxGrid2 = fix(  yImMax / (2 * lensBaseY(2) * lensDiameter) - 0.5 );

% ---- 3) Total lens count and preallocation
n1 = (xLensMaxGrid1 - xLensMinGrid1 + 1) * (yLensMaxGrid1 - yLensMinGrid1 + 1);
n2 = (xLensMaxGrid2 - xLensMinGrid2 + 1) * (yLensMaxGrid2 - yLensMinGrid2 + 1);
nMicroLenses = n1 + n2;

centers   = zeros(nMicroLenses, 2, 'single'); % [x, y]
lensTypes = zeros(nMicroLenses, 1, 'uint32');

% (C++ declares unused vars subGrid, subGridCoorX, subGridCorrY; omitted here)

% ---- 4) Rotation precompute (if enabled)
if doRotationOnGrid
    cosAlpha = cos(rotation);
    sinAlpha = sin(rotation);
end

lensId = 0;

% ===== grid 1 =====
for x = xLensMinGrid1 : xLensMaxGrid1
    % lensType in C++ is (x % 3) adjusted to be >=0; MATLAB mod already >=0
    lt = mod(x, 3);

    if doRotationOnGrid
        centerXTmp = single(x) * lensDiameter;
    else
        centerX = offsetOpenCV(1) + single(x) * lensDiameter;
    end

    for y = yLensMinGrid1 : yLensMaxGrid1
        lensId = lensId + 1;

        if doRotationOnGrid
            centerYTmp = single(y) * lensDiameter * 2 * lensBaseY(2);
            X = centerXTmp * cosAlpha - centerYTmp * sinAlpha;
            Y = centerXTmp * sinAlpha + centerYTmp * cosAlpha;

            centers(lensId, 1) = offsetOpenCV(1) + X;   % x
            centers(lensId, 2) = offsetOpenCV(2) - Y;   % y (note the minus, like C++)
        else
            centers(lensId, 1) = centerX;
            centers(lensId, 2) = offsetOpenCV(2) - single(y) * lensDiameter * 2 * lensBaseY(2);
        end

        lensTypes(lensId) = uint32(lt);
    end
end

% ===== grid 2 =====
for x = xLensMinGrid2 : xLensMaxGrid2
    lt = mod(x, 3);

    if doRotationOnGrid
        centerXTmp = (single(x) + 1.0 + lensBaseY(1)) * lensDiameter;
    else
        centerX = offsetOpenCV(1) + (single(x) + 1.0 + lensBaseY(1)) * lensDiameter;
    end

    for y = yLensMinGrid2 : yLensMaxGrid2
        lensId = lensId + 1;

        if doRotationOnGrid
            centerYTmp = ((single(y) * 2.0 + 1.0) * lensBaseY(2)) * lensDiameter;
            X = centerXTmp * cosAlpha - centerYTmp * sinAlpha;
            Y = centerXTmp * sinAlpha + centerYTmp * cosAlpha;

            centers(lensId, 1) = offsetOpenCV(1) + X;   % x
            centers(lensId, 2) = offsetOpenCV(2) - Y;   % y
        else
            centers(lensId, 1) = centerX;
            centers(lensId, 2) = offsetOpenCV(2) - ((single(y) * 2.0 + 1.0) * lensBaseY(2)) * lensDiameter;
        end

        lensTypes(lensId) = uint32(lt);
    end
end
end
