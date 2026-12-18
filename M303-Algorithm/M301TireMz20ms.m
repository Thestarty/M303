classdef M301TireMz20ms < matlab.System
    % Frozen M200 per-tire Mz, evaluated on every 20 ms step.
    properties(Access=private),S;H;Held;end
    methods(Access=protected)
        function setupImpl(o,~,~,~,~,~)
            s=coder.load('M301_gru_runtime.mat');o.S=s;o.H=zeros(32,4);o.Held=zeros(4,1);
        end
        function resetImpl(o),o.H=zeros(32,4);o.Held=zeros(4,1);end
        function y=stepImpl(o,fz,fx,fy,alpha,resetAll)
            if resetAll~=0,o.H=zeros(32,4);o.Held=zeros(4,1);end
            raw=[fz(:)';fx(:)';fy(:)';alpha(:)'];x=(raw-o.S.mu)./o.S.sd;p=o.S.p;
            gi=p.Wih*x+p.bih;gh=p.Whh*o.H+p.bhh;
            r=1./(1+exp(-gi(1:32,:)-gh(1:32,:)));z=1./(1+exp(-gi(33:64,:)-gh(33:64,:)));
            cand=tanh(gi(65:96,:)+r.*gh(65:96,:));o.H=double((1-z).*cand+z.*o.H);
            o.Held=double(((p.W2*tanh(p.W1*o.H+p.b1)+p.b2)*o.S.Mz_scale)');
            y=o.Held;
        end
        function s=getSampleTimeImpl(o),s=createSampleTime(o,'Type','Discrete','SampleTime',.020);end
        function s=getOutputSizeImpl(~),s=[4,1];end
        function s=getOutputDataTypeImpl(~),s='double';end
        function s=isOutputComplexImpl(~),s=false;end
        function s=isOutputFixedSizeImpl(~),s=true;end
    end
end

