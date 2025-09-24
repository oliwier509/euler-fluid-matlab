classdef Fluid 
    properties
        density
        numX
        numY
        numCells
        h
        u
        v
        newU
        newV
        p
        s
        m
        newM
    end
    
    methods
        function obj = Fluid(density, numX, numY, h)
            obj.density = density;
            obj.numX = numX + 2;
            obj.numY = numY + 2;
            obj.numCells = obj.numX * obj.numY;
            obj.h = h;
            obj.u = zeros(obj.numX, obj.numY);
            obj.v = zeros(obj.numX, obj.numY);
            obj.newU = zeros(obj.numX, obj.numY);
            obj.newV = zeros(obj.numX, obj.numY);
            obj.p = zeros(obj.numX, obj.numY);
            obj.s = ones(obj.numX, obj.numY);
            obj.m = ones(obj.numX, obj.numY);
            obj.newM = ones(obj.numX, obj.numY);
        end
        
        function obj = integrate(obj, dt, gravity)
            mask = obj.s(2:end, 2:end-1) ~= 0.0 & obj.s(2:end, 1:end-2) ~= 0.0;
            obj.v(2:end, 2:end-1) = obj.v(2:end, 2:end-1) + gravity * dt .* mask;
        end
        
        function obj = solveIncompressibility(obj, numIters, dt, overRelaxation)
            cp = obj.density * obj.h / dt;
            
            for iter = 1:numIters
                for i = 2:obj.numX-1
                    for j = 2:obj.numY-1
                        if obj.s(i,j) == 0.0
                            continue;
                        end
                        
                        sx0 = obj.s(i-1,j);
                        sx1 = obj.s(i+1,j);
                        sy0 = obj.s(i,j-1);
                        sy1 = obj.s(i,j+1);
                        s = sx0 + sx1 + sy0 + sy1;
                        
                        if s == 0.0
                            continue;
                        end
                        
                        div = obj.u(i+1,j) - obj.u(i,j) + ...
                              obj.v(i,j+1) - obj.v(i,j);
                        
                        p = -div / s * overRelaxation;
                        obj.p(i,j) = obj.p(i,j) + cp * p;
                        
                        obj.u(i,j) = obj.u(i,j) - sx0 * p;
                        obj.u(i+1,j) = obj.u(i+1,j) + sx1 * p;
                        obj.v(i,j) = obj.v(i,j) - sy0 * p;
                        obj.v(i,j+1) = obj.v(i,j+1) + sy1 * p;
                    end
                end
            end
        end
        
        function obj = extrapolate(obj)
            obj.u(:,1) = obj.u(:,2);
            obj.u(:,obj.numY) = obj.u(:,obj.numY-1);
            obj.v(1,:) = obj.v(2,:);
            obj.v(obj.numX,:) = obj.v(obj.numX-1,:);
        end
        
        function val = sampleField(obj, x, y, field)
            h = obj.h;
            h1 = 1.0 / h;
            h2 = 0.5 * h;
            
            x = max(min(x, obj.numX * h), h);
            y = max(min(y, obj.numY * h), h);
            
            dx = 0.0;
            dy = 0.0;
            
            switch field
                case 0
                    f = obj.u;
                    dy = h2;
                case 1
                    f = obj.v;
                    dx = h2;
                case 2
                    f = obj.m;
                    dx = h2;
                    dy = h2;
            end
            
            x0 = min(floor((x-dx)*h1), obj.numX-1);
            tx = ((x-dx) - x0*h) * h1;
            x1 = min(x0 + 1, obj.numX-1);
            
            y0 = min(floor((y-dy)*h1), obj.numY-1);
            ty = ((y-dy) - y0*h) * h1;
            y1 = min(y0 + 1, obj.numY-1);
            
            sx = 1.0 - tx;
            sy = 1.0 - ty;
            
            val = sx*sy * f(x0+1,y0+1) + ...
                  tx*sy * f(x1+1,y0+1) + ...
                  tx*ty * f(x1+1,y1+1) + ...
                  sx*ty * f(x0+1,y1+1);
        end
        
        function u = avgU(obj, i, j)
            u = (obj.u(i,j-1) + obj.u(i,j) + ...
                 obj.u(i+1,j-1) + obj.u(i+1,j)) * 0.25;
        end
        
        function v = avgV(obj, i, j)
            v = (obj.v(i-1,j) + obj.v(i,j) + ...
                 obj.v(i-1,j+1) + obj.v(i,j+1)) * 0.25;
        end
        
        function obj = advectVel(obj, dt)
            obj.newU = obj.u;
            obj.newV = obj.v;
            
            h = obj.h;
            h2 = 0.5 * h;
            
            for i = 2:obj.numX
                for j = 2:obj.numY
                    if obj.s(i,j) ~= 0.0 && obj.s(i-1,j) ~= 0.0 && j < obj.numY
                        x = i*h;
                        y = j*h + h2;
                        u = obj.u(i,j);
                        v = obj.avgV(i, j);
                        x = x - dt*u;
                        y = y - dt*v;
                        u = obj.sampleField(x, y, 0);
                        obj.newU(i,j) = u;
                    end
                    if obj.s(i,j) ~= 0.0 && obj.s(i,j-1) ~= 0.0 && i < obj.numX
                        x = i*h + h2;
                        y = j*h;
                        u = obj.avgU(i, j);
                        v = obj.v(i,j);
                        x = x - dt*u;
                        y = y - dt*v;
                        v = obj.sampleField(x, y, 1);
                        obj.newV(i,j) = v;
                    end
                end
            end
            
            obj.u = obj.newU;
            obj.v = obj.newV;
        end
        
        function obj = advectSmoke(obj, dt)
            obj.newM = obj.m;
            
            h = obj.h;
            h2 = 0.5 * h;
            
            for i = 2:obj.numX-1
                for j = 2:obj.numY-1
                    if obj.s(i,j) ~= 0.0
                        u = (obj.u(i,j) + obj.u(i+1,j)) * 0.5;
                        v = (obj.v(i,j) + obj.v(i,j+1)) * 0.5;
                        x = i*h + h2 - dt*u;
                        y = j*h + h2 - dt*v;
                        
                        obj.newM(i,j) = obj.sampleField(x, y, 2);
                    end
                end
            end
            
            obj.m = obj.newM;
        end
    end
end