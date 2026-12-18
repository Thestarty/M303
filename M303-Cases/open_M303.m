function open_M303
% Make the companion MATLAB System classes visible before opening the model.
folder = fileparts(mfilename('fullpath'));
modelFile = fullfile(folder,'M303.slx');
required = {'M303.slx','M301CGConfirm20ms.m','M301SingleTurnIV20ms.m', ...
    'M301TireMz20ms.m','M301_gru_runtime.mat'};
missing = required(~isfile(fullfile(folder,required)));
if ~isempty(missing)
    error('M303:MissingFiles','Keep the repository files together. Missing files: %s', ...
        strjoin(missing,', '));
end
addpath(folder,'-begin');
if bdIsLoaded('M303')
    if ~strcmpi(get_param('M303','FileName'),modelFile)
        error('M303:OtherCopyOpen','Close the other M303 model before opening %s.',modelFile);
    end
    if strcmp(get_param('M303','Dirty'),'off')
        close_system('M303',0);
    else
        error('M303:UnsavedChanges','Save your M303 changes and run open_M303 again.');
    end
end
open_system(modelFile);
end
