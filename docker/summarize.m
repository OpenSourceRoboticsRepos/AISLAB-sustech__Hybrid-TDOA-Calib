% Summarise calibration errors of this run (/work/outputs) next to the authors' bundled results
% (/htdoa/outputs) and the paper's Table II (CRLB). Statistics: median over successful trials
% (rows), pooled over the three simulated trajectories exactly as DataAnalysis.m pools them.
% Columns of *.my_su_err / *.su_err (GN_Solver g.rec + total time): 6 mic. loc. RMSE (m),
% 7 time-offset RMSE (s), 8 clock-drift RMSE (-).
warning("off","all"); addpath("/htdoa/docker/shims"); pkg load statistics;
mine = "/work/outputs"; ref = "/htdoa/outputs";
function s = pooled(S, idx, fld, col)
  v = [];
  for k = idx, if isfield(S(k), fld) && ~isempty(S(k).(fld)), v = [v; S(k).(fld)(:,col)]; end, end
  s = v;
end
function m = tmean(v) % DataAnalysis.m: mean inside the 1.5 IQR whiskers
  q1 = quantile(v,0.25); q3 = quantile(v,0.75); lo = q1-1.5*(q3-q1); hi = q3+1.5*(q3-q1);
  m = mean(v(v>lo & v<hi));
end
function row(tag, S, idx, R, ridx)
  f = @(X,ii,fld,c) median(pooled(X,ii,fld,c));
  n = numel(pooled(S,idx,"my_su_err",6)); ns = numel(pooled(S,idx,"su_err",6));
  fprintf("[sum] %-22s ours n=%3d mic=%7.4f m off=%7.4f ms dri=%7.3f e-6 | [13] n=%3d mic=%7.4f m off=%7.4f ms dri=%7.3f e-6", tag, ...
    n, f(S,idx,"my_su_err",6), 1e3*f(S,idx,"my_su_err",7), 1e6*f(S,idx,"my_su_err",8), ...
    ns, f(S,idx,"su_err",6), 1e3*f(S,idx,"su_err",7), 1e6*f(S,idx,"su_err",8));
  fprintf(" || authors: ours mic=%7.4f [13] mic=%7.4f\n", f(R,ridx,"my_su_err",6), f(R,ridx,"su_err",6));
end
have = @(n) exist(fullfile(mine,[n ".mat"]), "file");
if have("sim0")
  load(fullfile(mine,"sim0.mat")); A = load(fullfile(ref,"sim0.mat")); A = A.sim0;
  load(fullfile(mine,"sim3.mat")); B = load(fullfile(ref,"sim3.mat")); B = B.sim3;
  T2 = [0.027 0.055 2.191 0.033 0.074 2.765; 0.044 0.102 3.989 0.064 0.140 5.148; 0.191 0.488 18.681 0.310 0.673 24.169];
  sc = [1 1e3 1e6];
  noises = [5e-5 1e-4 5e-4];
  disp("[sum] ---- Sim Part C/D: CRLB (trimmed mean, pooled trajectories; m, ms, 1e-6) vs paper Table II and authors' sim0.mat ----");
  for i = 1:3
    idx = [i i+3 i+6];
    c = zeros(1,6); ca = c;
    for d = 1:3
      c(d) = sc(d)*tmean(pooled(sim0,idx,"my_su_CRLBs",d)); c(d+3) = sc(d)*tmean(pooled(sim0,idx,"su_CRLBs",d));
      ca(d) = sc(d)*tmean(pooled(A,idx,"my_su_CRLBs",d)); ca(d+3) = sc(d)*tmean(pooled(A,idx,"su_CRLBs",d));
    end
    fprintf("[crlb] sigma=%.0e ours: %.3f %.3f %.3f | [13]: %.3f %.3f %.3f || paper: %.3f %.3f %.3f | %.3f %.3f %.3f || authors' sim0: %.3f %.3f %.3f | %.3f %.3f %.3f\n", ...
      noises(i), c, T2(i,:), ca);
    row(sprintf("C/D sigma=%.0e", noises(i)), sim3, idx, B, idx);
  end
end
if have("sim1")
  load(fullfile(mine,"sim1.mat")); R = load(fullfile(ref,"sim1.mat")); R = R.sim1;
  disp("[sum] ---- Sim Part A: microphone number ----");
  Ms = [4 6 8 10];
  for i = 1:4, row(sprintf("A M=%d", Ms(i)), sim1, [i i+4 i+8], R, [i i+4 i+8]); end
end
if have("sim2")
  load(fullfile(mine,"sim2.mat")); R = load(fullfile(ref,"sim2.mat")); R = R.sim2;
  disp("[sum] ---- Sim Part B: initial-value noise (traj1 / traj2,3) ----");
  lab = {"0/0 m","1/2 m","2/4 m","3/6 m"};
  for i = 1:4, row(["B init " lab{i}], sim2, [i i+4 i+8], R, [i i+4 i+8]); end
end
if have("real1")
  load(fullfile(mine,"real1.mat")); R = load(fullfile(ref,"real1.mat")); R = R.real1;
  disp("[sum] ---- Real Part A: microphone number ----");
  Ms = [4 6 8 10];
  for i = 1:4, row(sprintf("realA M=%d", Ms(i)), real1, i, R, i); end
end
if have("real2")
  load(fullfile(mine,"real2.mat")); R = load(fullfile(ref,"real2.mat")); R = R.real2;
  disp("[sum] ---- Real Part B: initial-value noise ----");
  lab = [0 0.5 1 2];
  for i = 1:4, row(sprintf("realB init %.1f m", lab(i)), real2, i, R, i); end
end
if have("real3")
  load(fullfile(mine,"real3.mat")); R = load(fullfile(ref,"real3.mat")); R = R.real3;
  disp("[sum] ---- Real Part C: TDOA-noise cases A-E ----");
  lab = "ABCDE";
  for i = 1:5, row(["realC case " lab(i)], real3, i, R, i); end
end
