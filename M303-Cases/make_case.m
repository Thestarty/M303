function [d,truth] = make_case(id)
%MAKE_CASE Independent synthetic plant. No M303 or file inputs.
validateattributes(id,{'numeric'},{'scalar','integer','>=',1,'<=',6});
t = (0:900)'*.02;
n = numel(t);
speed = 47/3.6;
mass = 4280;
a = 1.83;
b = 3.9-a;
inertia = 13650;
trail = .046;
% Two unequal lobes with skewed rise/fall and opposite signs.
delta = deg2rad(1.64*pulse(t,6.2,2.36,2.5,1.5)-1.09*pulse(t,8.56,2.74,1.5,2.5));
if id==6, delta = .018*delta; end
% Integrate lateral velocity, yaw rate and two relaxing axle forces.
x = zeros(4,n);
for k=1:n-1
    state = x(:,k);
    for j=1:10
        steer = delta(k)+(j-.5)/10*(delta(k+1)-delta(k));
        mid = state+.001*rhs(state,steer);
        state = state+.002*rhs(mid,steer);
    end
    x(:,k+1) = state;
end
v = x(1,:)';
r = x(2,:)';
front = x(3,:)'/2;
rear = x(4,:)'/2;
zero = zeros(n,1);
d.t = t;
d.Fz = repmat(mass*9.81 * [b b a a]/(2*(a+b)),n,1);
d.Fx_tire = zeros(n,4);
d.Fy_tire = [front front rear rear];
d.Fx = [-front.*sin(delta) -front.*sin(delta) zero zero];
d.Fy = [front.*cos(delta) front.*cos(delta) rear rear];
af = atan((v+a*r)/speed)-delta;
ar = atan((v-b*r)/speed);
d.alpha = rad2deg([af af ar ar]);
d.q = zeros(n,4);
d.r = r;
d.rref = speed*tan(delta)/(a+b);
d.cg_enable = double(t<5);
d.iv_enable = double(t>=5.4);
d.iv_reset = zero;
d.reset_all = zero;
d.extra = zero;
switch id
    case 2
        d.rref = -d.rref;
    case 3
        d.rref(:) = 0;
    case 4
        d.iv_enable(t>=8.24 & t<8.84) = 0;
    case 5
        d.rref(t>=8.56) = -d.rref(t>=8.56);
end
truth = struct('Izz',inertia,'cg',[-a 0],'delta',delta,'speed',speed);

    function dx = rhs(y,u)
        slipF = u-atan((y(1)+a*y(2))/speed);
        slipR = -atan((y(1)-b*y(2))/speed);
        forceF = y(3)*cos(u);
        forceR = y(4);
        moment = a*forceF-b*forceR-trail*(y(3)+y(4));
        dx = [(forceF+forceR)/mass-speed*y(2); moment/inertia; ...
            (152000*slipF-y(3))/.043; (179000*slipR-y(4))/.071];
    end
end

function y = pulse(t,start,duration,p,q)
s = min(1,max(0,(t-start)/duration));
peak = p/(p+q);
y = (s/peak).^p.*((1-s)/(1-peak)).^q;
end

