function [summary,records] = run_cases()
%RUN_CASES Generate and evaluate six new synthetic records in memory.
names = ["SkewPair";"ReverseAll";"ZeroReference";"GatePause";"ReverseTail";"WeakPair"];
records = cell(6,1);
rows = nan(6,13);
for k = 1:6
    [d,truth] = make_case(k);
    o = run_M303(d);
    records{k} = struct('input',d,'truth',truth,'output',o);
    idx = find(o.izz_ok==1,1);
    c = find(o.cg_ok==1,1);
    if ~isempty(c)
        e = 1000*(o.cg(c,:)-truth.cg);
        rows(k,9:13) = [o.cg(c,:),e,norm(e)];
    end
    rows(k,1:5) = [any(o.cg_ok),nnz(diff([false;o.iv_state==2])==1), ...
        nnz(diff([false;o.iv_state==6])==1),~isempty(idx),max(abs(d.r))];
    if ~isempty(idx)
        rows(k,6:8) = [o.t(idx),o.Izz(idx),100*(o.Izz(idx)/truth.Izz-1)];
    end
end
summary = array2table(rows,'VariableNames',{'CG_OK','Starts','Rejects','Izz_OK', ...
    'PeakYaw_rad_s','Lock_s','Izz_kgm2','SignedError_pct', ...
    'X_m','Y_m','DX_mm','DY_mm','Distance_mm'},'RowNames',cellstr(names));
disp(summary)
end

