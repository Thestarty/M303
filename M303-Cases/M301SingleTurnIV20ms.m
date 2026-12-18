classdef M301SingleTurnIV20ms < matlab.System
 % Stream candidates within one turn, confirm at its end; no repeated events.
 properties
  Ts=.020; WindowSamples=13; PreSamples=25;
  StartRate=.01; EndRate=.004; StartHoldSamples=10; EndHoldSamples=25;
  MinSamples=50; MinCorrelation=.5; MinCrossSum=1.25e-6; MinDeltaRms=.001;
  EvaluateEvery=2.5; StabilitySamples=11; MaxStabilitySpread=.03;
  MinimumIzz=100; MaximumIzz=1e8;
 end
 properties(Access=private)
  Rbuf;Zbuf;Bbuf;Index;Warm;PrevM;Tick;Pre;PreIndex;PreN;
  Active;OnCount;QuietCount;EventN;EventS;State;Estimate;Rho;Spread;LockTime;
  History;HistoryN;HistoryIndex;EvalTick;
 end
 methods(Access=protected)
  function setupImpl(o,~,~,~,~,~,~,~),o.Tick=0;clearAll(o);end
  function resetImpl(o),o.Tick=0;clearAll(o);end
  function [izz,confirmed,state,rho,accepted,spread,tm]=stepImpl(o,m,r,zref,cgReady,enable,resetIV,resetAll)
   if resetAll~=0,o.Tick=0;clearAll(o);elseif resetIV~=0,clearAll(o);end
   o.Tick=o.Tick+1;
   if o.State==3,[izz,confirmed,state,rho,accepted,spread,tm]=outputs(o);return;end
   if cgReady==0,clearAll(o);[izz,confirmed,state,rho,accepted,spread,tm]=outputs(o);return;end
   if enable==0 || resetIV~=0 || resetAll~=0 || ~all(isfinite([m r zref]))
    clearTransient(o);o.State=1;[izz,confirmed,state,rho,accepted,spread,tm]=outputs(o);return
   end
   idx=o.Index;d=r-o.Rbuf(idx);z=zref-o.Zbuf(idx);
   o.Bbuf(idx)=.5*o.Ts*(m+o.PrevM);b=sum(o.Bbuf);
   o.Rbuf(idx)=r;o.Zbuf(idx)=zref;o.PrevM=m;o.Index=mod(idx,o.WindowSamples)+1;o.Warm=o.Warm+1;
   if o.Warm<=o.WindowSamples,[izz,confirmed,state,rho,accepted,spread,tm]=outputs(o);return;end
   f=[z*b;z*d;z*z;d*d];o.Pre(:,o.PreIndex)=f;o.PreIndex=mod(o.PreIndex,o.PreSamples)+1;o.PreN=min(o.PreN+1,o.PreSamples);
   if ~o.Active
    if abs(r)>=o.StartRate || abs(zref)>=o.StartRate,o.OnCount=o.OnCount+1;else,o.OnCount=0;end
    if o.OnCount>=o.StartHoldSamples
     o.Active=true;o.State=2;o.EventS=sum(o.Pre,2);o.EventN=o.PreN;o.QuietCount=0;o.EvalTick=0;
    end
   else
    o.EventS=o.EventS+f;o.EventN=o.EventN+1;
   end
   if o.Active
    o.EvalTick=o.EvalTick+1;
    if o.EvalTick>=o.EvaluateEvery,o.EvalTick=o.EvalTick-o.EvaluateEvery;evaluateCandidate(o);end
    if abs(r)<=o.EndRate && abs(zref)<=o.EndRate,o.QuietCount=o.QuietCount+1;else,o.QuietCount=0;end
    if o.QuietCount>=o.EndHoldSamples
     evaluateCandidate(o);
     if o.Estimate>0 && o.HistoryN>=o.StabilitySamples && o.Spread<=o.MaxStabilitySpread
      o.State=3;o.LockTime=(o.Tick-1)*o.Ts;
     else,clearTransient(o);o.State=6;end
    end
   end
   [izz,confirmed,state,rho,accepted,spread,tm]=outputs(o);
  end
  function s=getSampleTimeImpl(o),s=createSampleTime(o,'Type','Discrete','SampleTime',o.Ts);end
  function [a,b,c,d,e,f,g]=getOutputSizeImpl(~),a=[1 1];b=a;c=a;d=a;e=a;f=a;g=a;end
  function [a,b,c,d,e,f,g]=getOutputDataTypeImpl(~),a='double';b=a;c=a;d=a;e=a;f=a;g=a;end
  function [a,b,c,d,e,f,g]=isOutputComplexImpl(~),a=false;b=a;c=a;d=a;e=a;f=a;g=a;end
  function [a,b,c,d,e,f,g]=isOutputFixedSizeImpl(~),a=true;b=a;c=a;d=a;e=a;f=a;g=a;end
 end
 methods(Access=private)
  function clearAll(o)
   o.State=1;o.LockTime=-1;clearTransient(o);
  end
  function clearTransient(o)
   o.Rbuf=zeros(1,o.WindowSamples);o.Zbuf=zeros(1,o.WindowSamples);o.Bbuf=zeros(1,o.WindowSamples);o.Index=1;o.Warm=0;o.PrevM=0;
   o.Pre=zeros(4,o.PreSamples);o.PreIndex=1;o.PreN=0;o.Active=false;o.OnCount=0;o.QuietCount=0;o.EventN=0;o.EventS=zeros(4,1);o.EvalTick=0;
   o.History=zeros(1,o.StabilitySamples);o.HistoryN=0;o.HistoryIndex=1;o.Estimate=0;o.Rho=0;o.Spread=0;
  end
  function evaluateCandidate(o)
   a=o.EventS;o.Rho=abs(a(2))/sqrt(max(a(3)*a(4),1e-30));candidate=a(1)/a(2);
   good=o.EventN>=o.MinSamples && abs(a(2))>o.MinCrossSum && sqrt(a(4)/max(o.EventN,1))>=o.MinDeltaRms && o.Rho>=o.MinCorrelation && isfinite(candidate) && candidate>=o.MinimumIzz && candidate<=o.MaximumIzz;
   if ~good,o.Estimate=0;o.HistoryN=0;o.HistoryIndex=1;o.Spread=0;return;end
   o.Estimate=candidate;o.History(o.HistoryIndex)=candidate;o.HistoryIndex=mod(o.HistoryIndex,o.StabilitySamples)+1;o.HistoryN=min(o.HistoryN+1,o.StabilitySamples);
   if o.HistoryN>=o.StabilitySamples
    o.Spread=(max(o.History)-min(o.History))/max(abs(candidate),1);
   end
  end
  function [a,b,c,d,e,f,g]=outputs(o)
   a=o.Estimate;b=double(o.State==3);c=o.State;d=o.Rho;e=b;f=o.Spread;g=o.LockTime;
  end
 end
end
