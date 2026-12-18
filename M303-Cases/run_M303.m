function out = run_M303(d)
%RUN_M303 Replay a 50 Hz record through the original Simulink model.
%   out = run_M303(d) requires a user-supplied signal structure.
root = fileparts(mfilename('fullpath'));
narginchk(1,1);
keys = {'Fz','Fx','Fy','r','rref','cg_enable','iv_enable','iv_reset', ...
    'extra','q','reset_all','alpha','Fx_tire','Fy_tire'};
widths = [4 4 4 1 1 1 1 1 1 4 1 4 4 4];
assert(isstruct(d) && isscalar(d) && isfield(d,'t'),'M303:Input','Expected a struct with field t.');
t = d.t(:);
validateattributes(t,{'double'},{'real','finite','column','nonempty'});
assert(numel(t)>1 && max(abs(t-(0:numel(t)-1)'*.02))<1e-8, ...
    'M303:Time','Expected seconds from zero with 0.020 s spacing.');
t = (0:numel(t)-1)'*.02;
ds = Simulink.SimulationData.Dataset;
for k = 1:numel(keys)
    key = keys{k};
    assert(isfield(d,key),'M303:Missing','Missing input %s.',key);
    v = d.(key);
    if widths(k)==1, v=v(:); end
    validateattributes(v,{'double','single','logical'},{'real','finite','size',[numel(t),widths(k)]},mfilename,key);
    if ismember(k,[6 7 8 11])
        assert(all(v==0 | v==1),'M303:Flag','%s must contain zeros and ones.',key);
    end
    ds = ds.addElement(timeseries(double(v),t));
end
file = fullfile(root,'M303.slx');
if bdIsLoaded('M303')
    assert(strcmp(get_param('M303','FileName'),file) && strcmp(get_param('M303','Dirty'),'off'), ...
        'M303:Conflict','Close the other or modified M303 model first.');
else
    load_system(file);
    cleanup = onCleanup(@() close_system('M303',0));
end
in = Simulink.SimulationInput('M303').setExternalInput(ds);
in = in.setModelParameter('StopTime',num2str(t(end),17),'SaveOutput','on', ...
    'OutputSaveName','yout','SaveFormat','Dataset','ReturnWorkspaceOutputs','on');
result = sim(in);
names = {'cg','Izz','cg_ok','izz_ok','cg_state','iv_state','rho', ...
    'accepted','spread','cg_time','izz_time','Mz'};
out = struct('t',t);
for k = 1:numel(names)
    sig = result.yout{k}.Values;
    assert(isequal(size(sig.Time(:)),size(t)) && max(abs(sig.Time(:)-t))<1e-8,'Unexpected output clock.');
    data = squeeze(sig.Data);
    if ~sig.IsTimeFirst, data = data.'; end
    out.(names{k}) = reshape(data,numel(t),[]);
end
end
