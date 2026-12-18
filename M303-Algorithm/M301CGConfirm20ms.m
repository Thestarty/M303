classdef M301CGConfirm20ms < matlab.System
 properties,Ts=.020;end
 properties(Access=private),B;N;Warm;Tick;G;Done;LockTime;end
 methods(Access=protected)
 function setupImpl(o,~,~,~,~,~),init(o);end
 function resetImpl(o),init(o);end
 function [g,flag,state,tm]=stepImpl(o,fz,x,y,en,rst)
 if rst~=0,init(o);end;o.Tick=o.Tick+1;
 if ~o.Done
 if en~=0 && all(isfinite([fz(:);x(:);y(:)])) && all(fz>0)
 o.Warm=o.Warm+1;
 if o.Warm<=50,g=o.G;flag=0;state=1;tm=o.LockTime;return;end
 raw=[sum(fz(:).*x(:));sum(fz(:).*y(:))]/sum(fz);o.N=o.N+1;idx=mod(o.N-1,500)+1;o.B(:,idx)=raw;
 if o.N>=150 && mod(o.N,5)==0
 % 0.1-second block means retain correlated-noise information.
 nw=min(o.N,500);ordered=o.B(:,[idx+1:500,1:idx]);ordered=ordered(:,end-nw+1:end);nb=nw/5;bm=zeros(2,nb);
 for j=1:nb,bm(:,j)=mean(ordered(:,(j-1)*5+(1:5)),2);end
 center=median(bm,2);madscale=1.4826*median(abs(bm-center),2);limit=max(4*madscale,.0005);clipped=min(max(bm,center-limit),center+limit);
 se=std(clipped,0,2)/sqrt(nb/2);difference=abs(mean(clipped(:,end-19:end-10),2)-mean(clipped(:,end-9:end),2));
 % Noise-aware drift test AND a separate precision requirement.
 if all(difference<=.0002+2.5*sqrt(var(clipped(:,end-19:end-10),0,2)/5+var(clipped(:,end-9:end),0,2)/5)) && all(se<=[.001;.0005])
 o.G=mean(clipped,2);o.Done=true;o.LockTime=(o.Tick-1)*o.Ts;
 end
 end
 else,o.N=0;o.Warm=0;o.B=zeros(2,500);end
 end
 g=o.G;flag=double(o.Done);state=1+flag;tm=o.LockTime;
 end
 function s=getSampleTimeImpl(o),s=createSampleTime(o,'Type','Discrete','SampleTime',o.Ts);end
 function [a,b,c,d]=getOutputSizeImpl(~),a=[2 1];b=[1 1];c=b;d=b;end
 function [a,b,c,d]=getOutputDataTypeImpl(~),a='double';b=a;c=a;d=a;end
 function [a,b,c,d]=isOutputComplexImpl(~),a=false;b=a;c=a;d=a;end
 function [a,b,c,d]=isOutputFixedSizeImpl(~),a=true;b=a;c=a;d=a;end
 end
 methods(Access=private)
 function init(o),o.B=zeros(2,500);o.N=0;o.Warm=0;o.Tick=0;o.G=zeros(2,1);o.Done=false;o.LockTime=-1;end
 end
end
