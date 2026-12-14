classdef Map_2D_to_1D < handle
    
    properties (Constant)
        epsilon = 1e-5;
    end
    
    properties
        xspace
        yspace
        
        xb, yb
        zk
        D
        k
        
        options;
    end
    
    methods
        
        % constructor
        function self = Map_2D_to_1D(sd, options)
            
            arguments
                sd
                
                options.min_occupancy = 0;  % proportion
                
                options.x_min = min(sd.x.data);
                options.x_max = max(sd.x.data);
                options.x_bins = 64;
                
                options.y_min = min(sd.y.data);
                options.y_max = max(sd.y.data);
                options.y_bins = 64;
            end
            
            % remove nans from x and y
            xD = sd.x.data; yD = sd.y.data;
            keep = ~isnan(xD) & ~isnan(yD);
            xD = xD(keep);
            yD = yD(keep);
            
            % get mapping xb, yb --> z
            xspace = linspace(options.x_min-self.epsilon, ...
                options.x_max+self.epsilon, ...
                options.x_bins);
            yspace = linspace(options.y_min-self.epsilon, ...
                options.y_max+self.epsilon, ...
                options.y_bins);
            [X,Y] = ndgrid(1:options.x_bins, 1:options.y_bins);
            
            [H,~,~,zx,zy] = histcounts2(xD,yD, [xspace inf], [yspace inf]);
            H = H/sum(H(:));
            
            k = H > options.min_occupancy;
            xb = X(k);
            yb = Y(k);
            Occ = H(k);
            nK = length(xb);
            
            Imap = zeros(size(H));
            Imap(k) = 1:nK;
            zI = sub2ind(size(H), zx, zy);
            zk = Imap(zI);
            
            % connectivity and distances
            C = graph(zk(1:(end-1)), zk(2:end));
            D = distances(C);  % Much much faster - ADR 2026-12-12
            %D = nan(nK);
            % for iD = 1:nK
            %     for jD = 1:nK
            %         [~,D(iD,jD)] = shortestpath(C, iD, jD);
            %     end
            % end
            
            self.k = k;
            self.xb = xb;
            self.yb = yb;
            self.zk = zk;
            self.xspace = xspace;
            self.yspace = yspace;
            self.D = D;
            self.options = options;
        end
        
        function [x,y] = xy(self, zi)
            x = self.xb(zi);
            y = self.yb(zi);
        end
        
        function n = nK(self)
            n = length(self.xb);
        end
        
        function H_out = H_xy(self, H_in)
            assert(length(H_in(:)) == self.nK);
            H_out = nan(length(self.xspace), length(self.yspace));
            for iZ = 1:self.nK
                H_out(self.xb(iZ), self.yb(iZ)) = H_in(iZ);
            end
        end
        
        function H_out = conv_gauss(self, H_in, sigma)
            assert(all(size(H_in) == size(self.k)));
            H_ink = H_in(self.k);
            non_nan = ~isnan(H_ink);
            H_outk = zeros(self.nK,1);
            for iK = 1:self.nK
                if non_nan(iK)
                    w = normpdf(self.D(iK,non_nan), 0, sigma);
                    H_outk(iK) = H_outk(iK) + (w * H_ink(non_nan))/sum(w(:));
                end
            end
            H_out = self.H_xy(H_outk);
        end
        
    end
end