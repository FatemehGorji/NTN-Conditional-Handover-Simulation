function S = make_schemes(Ktier, jit)
%MAKE_SCHEMES  Handover schemes compared in the experiments.
%   kind: 'HO'       legacy handover, RSRP A3 event, command needs the serving link
%         'CHO_RSRP' baseline conditional HO, RSRP A3 execution condition
%         'CHO_LOC'  proposed: location triggers (1st: source >= L1, 2nd: target <= L2)
%         'CHO_TIME' proposed: time trigger (remaining service time of the source cell)
%   K: number of consecutive target cells prepared in one batch (tiers)
%   jit: spread of the execution point per UE (km for CHO_LOC, s for CHO_TIME);
%        the preparation point is spread 5x wider (jit_prep) so that the preparation
%        burst is desynchronised as well
if nargin < 1, Ktier = 3; end
if nargin < 2, jit = 0; end
S = struct('name', {}, 'kind', {}, 'K', {}, 'jit', {}, 'jit_prep', {});
S(1) = struct('name','Legacy HO (RSRP)',         'kind','HO',       'K',1,     'jit',0, 'jit_prep',0);
S(2) = struct('name','CHO baseline (RSRP)',      'kind','CHO_RSRP', 'K',1,     'jit',0, 'jit_prep',0);
S(3) = struct('name','CHO location, K=1',        'kind','CHO_LOC',  'K',1,     'jit',jit, 'jit_prep',5*jit);
S(4) = struct('name',sprintf('CHO location, K=%d',Ktier), 'kind','CHO_LOC',  'K',Ktier, 'jit',jit, 'jit_prep',5*jit);
S(5) = struct('name',sprintf('CHO time, K=%d',Ktier),     'kind','CHO_TIME', 'K',Ktier, 'jit',jit, 'jit_prep',5*jit);
end
