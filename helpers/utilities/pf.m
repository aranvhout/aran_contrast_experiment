classdef pf
    methods (Static)
        function print(fmt, varargin)
            fprintf('    > ');
            fprintf(fmt, varargin{:});
            fprintf('\n');
        end

        function printl(fmt, lvl, varargin)
            tabs = repmat(sprintf('    '), 1, lvl);
            fprintf('%s> ', tabs);
            fprintf(fmt, varargin{:});
            fprintf('\n');
        end
    end
end