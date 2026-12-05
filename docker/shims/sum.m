function s = sum(x, varargin)
  % Octave shim: MATLAB's sum(x,'all') (R2018b+) is not available in Octave 8.
  if nargin == 2 && ischar(varargin{1}) && strcmpi(varargin{1}, 'all')
    s = builtin('sum', x(:));
  else
    s = builtin('sum', x, varargin{:});
  end
end
