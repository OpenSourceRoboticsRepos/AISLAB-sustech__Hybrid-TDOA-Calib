function y = round(x, n)
  % Octave shim: MATLAB's round(x,n) (round to n decimal digits) is not available in Octave 8.
  if nargin < 2
    y = builtin('round', x);
  else
    y = builtin('round', x .* 10.^n) ./ 10.^n;
  end
end
