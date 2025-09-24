function euler_fluid_simulation
    screenSize = get(0, 'ScreenSize');

    figWidth = 800;
    figHeight = 600;
    figLeft = (screenSize(3) / 2) - (figWidth / 2);
    figBottom = (screenSize(4) / 2) - (figHeight / 2);

    fig = figure('Name', 'Euler Fluid Simulation', 'NumberTitle', 'off', ...
        'Position', [figLeft, figBottom, figWidth, figHeight], 'Color', 'w', ...
        'Renderer', 'opengl');

ax = axes('Parent', fig, 'Position', [0.1, 0.2, 0.8, 0.7]);
axis equal
axis off
hold on
scene = struct(...
    'gravity', 0.0, ...
    'dt', 1/60, ...
    'numIters', 40, ...
    'frameNr', 0, ...
    'overRelaxation', 1.9, ...
    'obstacleX', 0.4, ...
    'obstacleY', 0.5, ...
    'obstacleRadius', 0.15, ...
    'initialObstacleX', 0.4, ...
    'initialObstacleY', 0.5, ...
    'paused', false, ...
    'sceneNr', 1, ...
    'showObstacle', true, ...
    'showStreamlines', false, ...
    'showVelocities', false, ...
    'showPressure', false, ...
    'showSmoke', true, ...
    'obstacleMovable', false, ...
    'fluid', [], ...
    'lastDrawTime', 0, ...
    'drawInterval', 1/60 ...
    );

guidata(fig, scene);

createUIControls();

initializeFluid();

t = timer('ExecutionMode', 'fixedRate', 'Period', 1/60, ...
    'TimerFcn', @(~,~)updateSimulation(fig), ...
    'ExecutionMode', 'fixedSpacing', 'BusyMode', 'queue');
start(t);

set(fig, 'DeleteFcn', @(~,~)delete(t));

drawSimulation();
    function mouseDownCallback(~, ~)
        scene = guidata(fig);
        if scene.obstacleMovable
            cp = get(ax, 'CurrentPoint');
            x = cp(1,1);
            y = cp(1,2);
            dx = x - scene.obstacleX;
            dy = y - scene.obstacleY;
            if sqrt(dx^2 + dy^2) <= scene.obstacleRadius
                setObstacle(x, y, true);
            end
        end
    end

    function mouseUpCallback(~, ~)
        % placeholder
    end
    function keyPressCallback(~, event)
        scene = guidata(fig);
        switch event.Key
            case 'p'
                scene.paused = ~scene.paused;
                guidata(fig, scene);
            case 'm'
                scene.paused = false;
                simulate();
                scene.paused = true;
                guidata(fig, scene);
        end
    end

    function mouseMoveCallback(~, ~)
        scene = guidata(fig);
        if strcmp(get(fig, 'SelectionType'), 'normal') && scene.obstacleMovable
            cp = get(ax, 'CurrentPoint');
            x = cp(1,1);
            y = cp(1,2);
            dx = x - scene.obstacleX;
            dy = y - scene.obstacleY;
            if sqrt(dx^2 + dy^2) <= scene.obstacleRadius * 1.5
                setObstacle(x, y, false);
            end
        end
    end

    function createUIControls()
        ctrlY = 560;
        ctrlX = 20;
        spacing = 110;
        height = 30;
        width = 100;

        styleBtn = {'Style','pushbutton','FontSize',10,'BackgroundColor',[0.38,0.38,0.38],'ForegroundColor','w'};
        styleChk = {'Style','checkbox','FontSize',10,'BackgroundColor','w'};

        uicontrol('Parent', fig, styleBtn{:}, ...
            'String', 'Reset', ...
            'Position', [ctrlX, ctrlY, width, height], ...
            'Callback', @(~,~)resetSimulation());

        chkLabels = {'Streamlines', 'Velocities', 'Pressure', 'Smoke', 'Movable Obstacle'};
        chkValues = [scene.showStreamlines, scene.showVelocities, ...
                     scene.showPressure, scene.showSmoke, ...
                     scene.obstacleMovable];

        uicontrol('Parent', fig, styleChk{:}, ...
            'String', chkLabels{1}, ...
            'Position', [ctrlX + 1*spacing, ctrlY, width, height], ...
            'Value', chkValues(1), ...
            'Callback', @(~,~)toggleStreamlines());
        
        uicontrol('Parent', fig, styleChk{:}, ...
            'String', chkLabels{2}, ...
            'Position', [ctrlX + 2*spacing, ctrlY, width, height], ...
            'Value', chkValues(2), ...
            'Callback', @(~,~)toggleVelocities());
        
        uicontrol('Parent', fig, styleChk{:}, ...
            'String', chkLabels{3}, ...
            'Position', [ctrlX + 3*spacing, ctrlY, width, height], ...
            'Value', chkValues(3), ...
            'Callback', @(~,~)togglePressure());
        
        uicontrol('Parent', fig, styleChk{:}, ...
            'String', chkLabels{4}, ...
            'Position', [ctrlX + 4*spacing, ctrlY, width, height], ...
            'Value', chkValues(4), ...
            'Callback', @(~,~)toggleSmoke());
        
        uicontrol('Parent', fig, styleChk{:}, ...
            'String', chkLabels{5}, ...
            'Position', [ctrlX + 5*spacing, ctrlY, width, height], ...
            'Value', chkValues(5), ...
            'Callback', @(~,~)toggleObstacleMovable());

        set(fig, 'WindowButtonDownFcn', @mouseDownCallback);
        set(fig, 'WindowButtonUpFcn', @mouseUpCallback);
        set(fig, 'WindowButtonMotionFcn', @mouseMoveCallback);
        set(fig, 'KeyPressFcn', @keyPressCallback);
    end

    function resetSimulation()
    scene = guidata(fig);
    scene.paused = true;
    scene.obstacleX = scene.initialObstacleX;
    scene.obstacleY = scene.initialObstacleY;
    guidata(fig, scene);
    initializeFluid();
    scene = guidata(fig);
    setObstacle(scene.obstacleX, scene.obstacleY, true);
    scene.paused = false;
    guidata(fig, scene);
    drawSimulation();
end

    function toggleObstacleMovable()
        scene = guidata(fig);
        scene.obstacleMovable = ~scene.obstacleMovable;
        guidata(fig, scene);
        if scene.obstacleMovable
            set(fig, 'Pointer', 'hand');
        else
            set(fig, 'Pointer', 'arrow');
        end
        drawSimulation();
    end

    function toggleStreamlines()
        scene = guidata(fig);
        scene.showStreamlines = ~scene.showStreamlines;
        guidata(fig, scene);
        drawSimulation();
    end

    function toggleVelocities()
        scene = guidata(fig);
        scene.showVelocities = ~scene.showVelocities;
        guidata(fig, scene);
        drawSimulation();
    end

    function togglePressure()
        scene = guidata(fig);
        scene.showPressure = ~scene.showPressure;
        guidata(fig, scene);
        drawSimulation();
    end

    function toggleSmoke()
        scene = guidata(fig);
        scene.showSmoke = ~scene.showSmoke;
        guidata(fig, scene);
        drawSimulation();
    end

    function initializeFluid()
        scene = guidata(fig);
        res = 100;
        domainHeight = 1.0;
        domainWidth = domainHeight * (800/600) * (0.8/0.7);
        h = domainHeight / res;

        numX = floor(domainWidth / h);
        numY = floor(domainHeight / h);
        f = Fluid(1000.0, numX, numY, h);
        f.s(:) = 1.0;
        f.s(1,:) = 0.0; f.s(:,1) = 0.0; f.s(:,end) = 0.0;
        f.u(2,:) = 2.0;

        pipeH = round(0.1 * numY);
        jRange = floor(numY/2 - pipeH/2):floor(numY/2 + pipeH/2);
        f.m(2,jRange) = 0.0;

        scene.fluid = f;
        guidata(fig, scene);
        setObstacle(scene.obstacleX, scene.obstacleY, true);
    end

    function setObstacle(x, y, reset)
        scene = guidata(fig);
        f = scene.fluid;

        [iGrid, jGrid] = meshgrid(2:f.numX-1, 2:f.numY-1);
        xGrid = (iGrid - 0.5) * f.h;
        yGrid = (jGrid - 0.5) * f.h;
        mask = (xGrid - x).^2 + (yGrid - y).^2 < scene.obstacleRadius^2;

        if ~reset
            vx = (x - scene.obstacleX) / scene.dt;
            vy = (y - scene.obstacleY) / scene.dt;
        else
            vx = 0; vy = 0;
        end

        f.s(2:end-1, 2:end-1) = 1.0;
        idx = find(mask);
        for k = 1:numel(idx)
            i = iGrid(idx(k));
            j = jGrid(idx(k));
            f.s(i,j) = 0.0;
            f.m(i,j) = 1.0;
            f.u(i,j) = vx; f.u(i+1,j) = vx;
            f.v(i,j) = vy; f.v(i,j+1) = vy;
        end

        scene.obstacleX = x;
        scene.obstacleY = y;
        scene.fluid = f;
        guidata(fig, scene);
    end

    function simulate()
    scene = guidata(fig);
    if ~scene.paused && ~isempty(scene.fluid) && isa(scene.fluid, 'Fluid')
        currentFluid = scene.fluid;
        dt = scene.dt;
        
        currentFluid = currentFluid.integrate(dt, scene.gravity);
        currentFluid.p(:) = 0.0;
        currentFluid = currentFluid.solveIncompressibility(scene.numIters, dt, scene.overRelaxation);
        currentFluid = currentFluid.extrapolate();
        currentFluid = currentFluid.advectVel(dt);
        currentFluid = currentFluid.advectSmoke(dt);
        
        pipeH = round(0.1 * currentFluid.numY);
        jRange = floor(currentFluid.numY/2 - pipeH/2):floor(currentFluid.numY/2 + pipeH/2);
        currentFluid.m(2, jRange) = 0.0;
        
        scene.fluid = currentFluid;
        scene.frameNr = scene.frameNr + 1;
        guidata(fig, scene);
    end
end

    function updateSimulation(hFig)
        try
            scene = guidata(hFig);
            currentTime = now;
            
            if (currentTime - scene.lastDrawTime) * 86400 >= scene.drawInterval
                simulate();
                drawSimulation();
                scene.lastDrawTime = currentTime;
                guidata(hFig, scene);
            else
                simulate();
            end
        catch ME
            disp('Error in updateSimulation:');
            disp(ME.message);
            stop(t);
            delete(t);
        end
    end

function drawSimulation()
    scene = guidata(fig);
    cla(ax);
    hold on;
    
    if isempty(scene.fluid) || ~isa(scene.fluid, 'Fluid')
        return;
    end
    
    f = scene.fluid;
    h = f.h;
    [X, Y] = meshgrid((0:f.numX-1)*h, (0:f.numY-1)*h);
    X = X'; Y = Y';
    
    if scene.showPressure
        p = f.p;
        minP = min(p(:)); maxP = max(p(:));
        if maxP == minP
            normP = zeros(size(p));
        else
            normP = (p - minP) / (maxP - minP);
        end
        colors = getSciColorMatrix(normP);
        if scene.showSmoke
            smoke = f.m;
            colors = max(0, colors - repmat(smoke, [1, 1, 3]));
        end
    elseif scene.showSmoke
        smoke = f.m;
        colors = repmat(smoke, [1, 1, 3]);
    else
        colors = ones(f.numX, f.numY, 3);
        obstacleMask = f.s == 0;
        colors(repmat(obstacleMask, [1, 1, 3])) = 0;
    end
    
    colorsUint8 = im2uint8(colors);
    
    image('XData', [0, f.numX*h], 'YData', [0, f.numY*h], ...
          'CData', flipud(permute(colorsUint8, [2, 1, 3])));
    axis(ax, [0, f.numX*h, 0, f.numY*h]);

        surf(X, Y, zeros(size(X)), colors, 'EdgeColor', 'none', 'FaceColor', 'flat');
        view(2);
        
        if scene.showVelocities
            scale = 0.02;
            [i, j] = meshgrid(2:f.numX-1, 2:f.numY-1);
            i = i(:); j = j(:);
            
            x0 = (i-1)*h;
            x1 = x0 + f.u(sub2ind(size(f.u), i, j))*scale;
            y = (j-0.5)*h;
            line([x0'; x1'], [y'; y'], 'Color', 'k');
            
            x = (i-0.5)*h;
            y0 = (j-1)*h;
            y1 = y0 + f.v(sub2ind(size(f.v), i, j))*scale;
            line([x'; x'], [y0'; y1'], 'Color', 'k');
        end

        if scene.showStreamlines
            segLen = f.h * 0.2;
            numSegs = 15;
            
            [i, j] = meshgrid(2:5:f.numX-1, 2:5:f.numY-1);
            i = i(:); j = j(:);
            
            for k = 1:numel(i)
                if f.s(i(k), j(k)) == 1.0
                    x = (i(k)-0.5)*h;
                    y = (j(k)-0.5)*h;
                    
                    lineX = x;
                    lineY = y;
                    
                    for n = 1:numSegs
                        u = f.sampleField(x, y, 0);
                        v = f.sampleField(x, y, 1);
                        
                        x = x + u * 0.01;
                        y = y + v * 0.01;
                        
                        if x > f.numX*h
                            break;
                        end
                        
                        lineX = [lineX, x];
                        lineY = [lineY, y];
                    end
                    
                    line(lineX, lineY, 'Color', 'k');
                end
            end
        end

        if scene.showObstacle
            r = scene.obstacleRadius;
            if scene.showPressure
                obstacleColor = [0, 0, 0];
            else
                obstacleColor = [0.9, 0.9, 0.9];
            end

            rectangle('Position', [scene.obstacleX-r, scene.obstacleY-r, 2*r, 2*r], ...
                'Curvature', [1, 1], 'FaceColor', obstacleColor, ...
                'EdgeColor', 'k', 'LineWidth', 1.5);

            if scene.obstacleMovable
                text(scene.obstacleX, scene.obstacleY, '+', ...
                    'HorizontalAlignment', 'center', 'FontSize', 14, 'Color', 'r');
            end
        end

        if scene.showPressure
            text(0.02, 0.95, sprintf('pressure: %.0f - %.0f N/m', minP, maxP), ...
                'Units', 'normalized', 'FontSize', 10, 'Color', 'k');
        end

        axis([0, f.numX*h, 0, f.numY*h]);
        drawnow limitrate;
    end
end

function color = getSciColor(val, minVal, maxVal)
val = min(max(val, minVal), maxVal - 0.0001);
d = maxVal - minVal;

if d == 0.0
    val = 0.5;
else
    val = (val - minVal) / d;
end

m = 0.25;
num = floor(val / m);
s = (val - num * m) / m;

switch num
    case 0
        r = 0.0; g = s; b = 1.0;
    case 1
        r = 0.0; g = 1.0; b = 1.0-s;
    case 2
        r = s; g = 1.0; b = 0.0;
    case 3
        r = 1.0; g = 1.0-s; b = 0.0;
end

r = max(0, min(1, r));
g = max(0, min(1, g));
b = max(0, min(1, b));

color = [r, g, b];
end

function colorMat = getSciColorMatrix(normP)
[m, n] = size(normP);
colorMat = zeros(m, n, 3);

num = floor(normP / 0.25);
s = (normP - num * 0.25) / 0.25;

r = zeros(m, n);
g = zeros(m, n);
b = zeros(m, n);

mask = (num == 0);
r(mask) = 0.0;
g(mask) = s(mask);
b(mask) = 1.0;

mask = (num == 1);
r(mask) = 0.0;
g(mask) = 1.0;
b(mask) = 1.0 - s(mask);

mask = (num == 2);
r(mask) = s(mask);
g(mask) = 1.0;
b(mask) = 0.0;

mask = (num == 3);
r(mask) = 1.0;
g(mask) = 1.0 - s(mask);
b(mask) = 0.0;

colorMat(:,:,1) = r;
colorMat(:,:,2) = g;
colorMat(:,:,3) = b;

colorMat = max(0, min(1, colorMat));
end