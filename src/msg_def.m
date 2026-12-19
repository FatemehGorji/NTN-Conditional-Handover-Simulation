function M = msg_def()
%MSG_DEF  Signalling message catalogue (flow of Fig. 1 in the paper, TS 38.300).
%   plane: 1 = air interface (Uu, UE <-> satellite/gNB), 2 = network side (Xn/NG)
%   bytes: ASSUMED sizes, only used for the secondary "kilobytes" metric.
M.names = {'MeasurementReport','HandoverRequest','HandoverRequestAck', ...
           'RRCReconfiguration','RRCReconfigurationComplete','EarlyStatusTransfer', ...
           'SyncAccess','HandoverSuccess','SNStatusTransfer','HandoverCancel', ...
           'Reestablishment','RACHRetry','ContextFetch'};
M.MR=1; M.HOREQ=2; M.HOACK=3; M.RECONF=4; M.RECONF_COMPLETE=5; M.EARLY=6;
M.SYNC=7; M.HOSUCC=8; M.SNST=9; M.CANCEL=10; M.REEST=11; M.RACHRETRY=12; M.CTXFETCH=13;
M.plane = [1 2 2 1 1 2 1 2 2 2 1 1 2];
M.bytes = [60 500 350 120 40 80 60 100 80 60 150 30 400];
M.reconf_bytes_per_cfg = 200;   % extra bytes per stored CHO configuration in RRCReconfiguration
end
