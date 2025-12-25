function [rowProf, colProf] = View_Row_Col(img, row_idx, col_idx)
%VIEW_ROW_COL Display image with chosen row & column, plus intensity profiles.
%   [rowProf, colProf] = View_Row_Col(img, row_idx, col_idx)
%
%   - img: grayscale or RGB image
%   - row_idx, col_idx: 1-based indices
%   - rowProf: 1 x C intensity along the chosen row
%   - colProf: R x 1 intensity along the chosen column

    % ---- convert to grayscale double for profiling
    if ndims(img)==3
        if ~isa(img,'double'), img = im2double(img); end
        Ig = rgb2gray(img);
    else
        Ig = double(img);
    end
    [R, C] = size(Ig);

    % ---- clamp indices to image bounds
    row_idx = max(1, min(R, round(row_idx)));
    col_idx = max(1, min(C, round(col_idx)));

    % ---- extract profiles
    rowProf = Ig(row_idx, :);   % 1 x C
    colProf = Ig(:, col_idx);   % R x 1

    % ---- figure: image + row & col profiles
    f = figure('Name','View Row & Column','Color','w');
    t = tiledlayout(f, 2, 2, 'Padding','compact', 'TileSpacing','compact');

    % Image with overlays
    nexttile(t, [2 1]);
    imagesc(Ig); colormap gray; axis image off;
    set(gca,'YDir','reverse');   % image-style coordinates (row 1 at top)
    title(sprintf('Image (row %d, col %d)', row_idx, col_idx));
    hold on;
    plot([1, C], [row_idx, row_idx], 'r-', 'LineWidth', 1.5);
    plot([col_idx, col_idx], [1, R], 'c-', 'LineWidth', 1.5);
    hold off;

    % Row profile
    nexttile(t);
    plot(1:C, rowProf, 'LineWidth', 1.6); grid on;
    xlabel('Column index'); ylabel('Intensity');
    title(sprintf('Row %d profile', row_idx));

    % Column profile
    nexttile(t);
    plot(1:R, colProf, 'LineWidth', 1.6); grid on;
    xlabel('Row index'); ylabel('Intensity');
    title(sprintf('Column %d profile', col_idx));
end
