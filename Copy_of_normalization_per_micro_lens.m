Generate_the_microlens_center;

%   img_out = normalizeMicrolens(img_in, centers, radius)
%
% Inputs:
%   img_in  : input image (2D, double or single)
%   centers : [N x 2] array of microlens centers [Cx, Cy]
%   radius  : scalar, radius of circular area (pixels)
%
% Output:
%   img_out : image with locally normalized microlens regions
%
% Each region is normalized to have mean = 1 (you can change this rule below)

%create a output image
image_out = input_image;

%the size of input is known
for k = 1:size(cx,1)
    cx_temp = round(cx(k,1));
    cy_temp = round(cy(k,2));

    % pixel range (clip to image bounds)
    x1 = max(cx_temp - round(exp_D/2), 1);
    x2 = min(cx_temp + round(exp_D/2), col_image);
    y1 = max(cy_temp - round(exp_D/2), 1);
    y2 = min(cy_temp + round(exp_D/2), row_image);
    
    %for circular mask
    patchHeight = y2 - y1 + 1;
    patchWidth  = x2 - x1 + 1;
    localMask = false(patchHeight, patchWidth);

    %loop over each pixel in the patch
    for i = 1:patchHeight           % loop over y
        for j = 1:patchWidth        % loop over x
            % Pixel coordinates in the image
            px = x1 + j - 1;
            py = y1 + i - 1;
    
            % Distance from the circle center
            dx = px - cx;
            dy = py - cy;
            dist2 = dx.^2 + dy.^2;
    
            % Check if inside circle
            if dist2 <= (round(exp_D/2)).^2
                localMask(i,j) = true;
            end
        end
    end 
    region = img(y1:y2, x1:x2);
    vals = region(localMask);

    % --- Normalize using (I - min) / (max - min) ---
    Imin = min(vals);
    Imax = max(vals);
    if Imax > Imin     % avoid division by zero
        region = rescale(region,0,1);
    end
        % Write back into the same image region
    image_out(y1:y2, x1:x2) = region;
end
View_Row_Col(image_out,1000,1000);

x = input_image - image_out;