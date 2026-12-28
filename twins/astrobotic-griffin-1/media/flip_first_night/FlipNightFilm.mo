package FlipNightFilm "FlipFirstNight equations with the night compressed to film time. Derived from models/FlipFirstNight.mo; state starts at sunset from delivery/nobile-sleep.csv."
  function siteVisibility
    input Real h; output Real y;
  algorithm
    y := if h < -6 then 1.000000000+(-0.001215188)*(h-(-12))/6 else if h < -5.5 then 0.998784812+(-0.049906070)*(h-(-6))/0.5 else if h < -5 then 0.948878742+(-0.080769358)*(h-(-5.5))/0.5 else if h < -4.5 then 0.868109384+(-0.094132300)*(h-(-5))/0.5 else if h < -4 then 0.773977084+(-0.101963265)*(h-(-4.5))/0.5 else if h < -3.5 then 0.672013819+(-0.107404403)*(h-(-4))/0.5 else if h < -2 then 0.564609416+(-0.328009619)*(h-(-3.5))/1.5 else if h < -1.5 then 0.236599797+(-0.097621738)*(h-(-2))/0.5 else if h < -1 then 0.138978059+(-0.081638558)*(h-(-1.5))/0.5 else if h < -0.5 then 0.057339500+(-0.050979336)*(h-(-1))/0.5 else if h < 0 then 0.006360165+(-0.006360165)*(h-(-0.5))/0.5 else if h < 382.5 then 0.000000000+(0.000000000)*(h-(0))/382.5 else if h < 383 then 0.000000000+(0.002087897)*(h-(382.5))/0.5 else if h < 383.5 then 0.002087897+(0.018892406)*(h-(383))/0.5 else if h < 384 then 0.020980303+(0.028457353)*(h-(383.5))/0.5 else if h < 384.5 then 0.049437656+(0.034822553)*(h-(384))/0.5 else if h < 385 then 0.084260210+(0.039635838)*(h-(384.5))/0.5 else if h < 385.5 then 0.123896048+(0.043422694)*(h-(385))/0.5 else if h < 386.5 then 0.167318742+(0.095279352)*(h-(385.5))/1 else if h < 387.5 then 0.262598094+(0.102799383)*(h-(386.5))/1 else if h < 390.5 then 0.365397477+(0.318824378)*(h-(387.5))/3 else if h < 391.5 then 0.684221855+(0.099080538)*(h-(390.5))/1 else if h < 392 then 0.783302393+(0.046204406)*(h-(391.5))/0.5 else if h < 393 then 0.829506799+(0.082745975)*(h-(392))/1 else if h < 393.5 then 0.912252774+(0.034887269)*(h-(393))/0.5 else if h < 394 then 0.947140043+(0.028858136)*(h-(393.5))/0.5 else if h < 394.5 then 0.975998179+(0.020146674)*(h-(394))/0.5 else if h < 395 then 0.996144853+(0.003855147)*(h-(394.5))/0.5 else if h < 410 then 1.000000000+(0.000000000)*(h-(395))/15 else 1.0;
  end siteVisibility;
  function siteIncidence
    input Real h; output Real y;
  algorithm
    y := if h < 199.5 then 0.000000000+(0.000000000)*(h-(-12))/211.5 else if h < 200 then 0.000000000+(0.002893318)*(h-(199.5))/0.5 else if h < 224 then 0.002893318+(0.191429484)*(h-(200))/24 else if h < 238.5 then 0.194322802+(0.111846906)*(h-(224))/14.5 else if h < 253 then 0.306169708+(0.106704724)*(h-(238.5))/14.5 else if h < 266 then 0.412874433+(0.089837740)*(h-(253))/13 else if h < 279.5 then 0.502712172+(0.086124225)*(h-(266))/13.5 else if h < 292 then 0.588836397+(0.072166935)*(h-(279.5))/12.5 else if h < 304 then 0.661003332+(0.061574277)*(h-(292))/12 else if h < 310 then 0.722577609+(0.027730332)*(h-(304))/6 else if h < 316 then 0.750307941+(0.025585625)*(h-(310))/6 else if h < 322 then 0.775893566+(0.023368385)*(h-(316))/6 else if h < 328 then 0.799261951+(0.021085040)*(h-(322))/6 else if h < 334 then 0.820346990+(0.018742080)*(h-(328))/6 else if h < 340 then 0.839089070+(0.016346283)*(h-(334))/6 else if h < 346 then 0.855435353+(0.013904477)*(h-(340))/6 else if h < 352 then 0.869339830+(0.011423682)*(h-(346))/6 else if h < 358 then 0.880763512+(0.008910979)*(h-(352))/6 else if h < 363.5 then 0.889674492+(0.005939840)*(h-(358))/5.5 else if h < 369.5 then 0.895614332+(0.004032122)*(h-(363.5))/6 else if h < 375 then 0.899646453+(0.001443447)*(h-(369.5))/5.5 else if h < 380.5 then 0.901089901+(-0.000714381)*(h-(375))/5.5 else if h < 386.5 then 0.900375520+(-0.003237511)*(h-(380.5))/6 else if h < 392 then 0.897138009+(-0.005212803)*(h-(386.5))/5.5 else if h < 398 then 0.891925206+(-0.008120151)*(h-(392))/6 else if h < 404 then 0.883805055+(-0.010636113)*(h-(398))/6 else if h < 410 then 0.873168942+(-0.013121145)*(h-(404))/6 else 0.8600477969197047;
  end siteIncidence;
  model Loads
    LunCo.Electrical.Pin p;
    input Real watts;
  equation
    p.i = watts / max(1.0,p.v);
  end Loads;

  model FilmBattery "LunCo.Electrical.Battery charge law with a film-rate factor"
    parameter Real capacity, voltage_nom, R_internal, soc_init; input Real rate;
    LunCo.Electrical.Pin p; Real soc(start=soc_init,fixed=true), soc_out, terminal_voltage_v, net_power_w, stored_energy_j, heat_w, plateau;
  equation
    plateau=voltage_nom/(1-0.5e-3); p.v=plateau*min(1.0,max(0.0,soc)/1e-3)+p.i*R_internal;
    der(soc)=rate*p.i/(capacity*3600); soc_out=soc; terminal_voltage_v=p.v; net_power_w=p.v*p.i;
    stored_energy_j=capacity*3600*plateau*(soc-0.5e-3); heat_w=p.i^2*R_internal;
  end FilmBattery;

  model Parked
    parameter Boolean nobile=true;
    parameter Real nightHours=383, preHours=0, nominalLoad=50, sleepLoad=3;
    parameter Real capacityAh=222.14285278320313, busV=28, seriesR=0.01, initialSoc=0.7535237011605621;
    parameter Real mountG=0.055 "W/K enclosure to chassis including harness";
    parameter Real effectiveEA=0.012 "m2, blanket effective emissivity times area";
    parameter Real coldGround=95, litGround=210, coldResistanceFactor=1;
    parameter Real packC=16000, boxC=4200, deckC=42000, panelC=6500, computerC=2400, wheelC=12000;
    parameter Real sigma=5.670374419e-8, heaterMax=22, setpoint=264, wakeSetpoint=277;
    parameter Real minPack=253, minComputer=243, chargeMin=268, voltageMin=24, reserveSoc=0.03;
    parameter Real panelStowSky=0.45, panelOpenSky=0.60;
    FilmBattery battery(capacity=capacityAh,voltage_nom=busV,R_internal=seriesR*coldResistanceFactor,soc_init=initialSoc,rate=rate);
    Loads terminal;
    input Real run(start=0) "1 starts the film clock";
    Real clip(start=0,fixed=true) "film seconds";
    Real rate "real seconds per film second";
    Real hourState(start=0,fixed=true);
    output Real charge_percent(unit="%");
    output Real day;
    output Real heater_w(unit="W");
    output Real energy_wh(unit="W.h") "usable energy left in the pack";
    output Real outside_k(unit="K") "regolith surface next to FLIP";
    output Real pack_k(unit="K") "coldest battery cell";
    Real a(start=284.2297630732672,fixed=true), b(start=284.3257072169174,fixed=true) "Pack cores K";
    Real box(start=283.310505549346,fixed=true), deck(start=260.5162807231491,fixed=true), panel(start=180.986794552341,fixed=true);
    Real avionics(start=289.5597263451487,fixed=true), wheels(start=218.9356672977232,fixed=true), ground(start=189.4219784855663,fixed=true);
    Real hour, sunFraction, incidence, groundSolar, dawnHour, deployment, skyShare, radiationBox;
    Real fluxBox, fluxPanel, fluxDeck, fluxWheel, solarW, availableSolar, heater, hotel, actuator;
    Real eqPackA, eqPackB, eqComputer, eqDeck, eqWheel, eqPanel, eqBox;
    Real soc, voltage, remainingWh, packMinimum, heaterWh(start=0,fixed=true), busResidual;
    Real heatIntegral(start=0,fixed=true), heatDelta, thermalResidual;
    Real restart, chargeAllowed, live, inNight, powerLost, netCharge;
    Real bootEnergy(start=0,fixed=true) "J delivered to restart load during post-dawn interval";
    Real bootLoad, busSupply;
  equation
    connect(battery.p,terminal.p);
    der(clip)=run;
    rate=run*(if hourState>=383 then 0 else 86400);
    der(hourState)=rate/3600;
    hour=hourState;
    charge_percent=100*soc; day=1+hour/24; heater_w=heater; outside_k=ground; energy_wh=remainingWh; pack_k=min(a,b);
    dawnHour=hour-nightHours;
    sunFraction=if nobile then siteVisibility(hour) else if hour<0 then 1 else if dawnHour<0 then 0 else min(1,dawnHour/2);
    incidence=if nobile then siteIncidence(hour) else 0.65;
    groundSolar=sunFraction;
    inNight=if hour>=0 and dawnHour<0 then 1 else 0;
    soc=battery.soc_out;
    voltage=battery.terminal_voltage_v;
    remainingWh=battery.stored_energy_j/3600;
    live=min(1,max(0,(soc-reserveSoc)/0.001));
    powerLost=if live<0.99 then 1 else 0;
    packMinimum=min(a,b);
    // A timed deployment draws bus power. The study assumes a functional mechanism.
    deployment=if hour<0 then 1 else if dawnHour<0 then 0 else min(1,dawnHour*12)*live;
    actuator=if dawnHour>=0 and dawnHour<1/12 then 12*live else 0;
    skyShare=panelStowSky+(panelOpenSky-panelStowSky)*deployment;
    der(ground)=rate*((coldGround+(litGround-coldGround)*groundSolar-ground)/(16*3600));
    availableSolar=min(270,270*incidence*sunFraction*deployment)*0.95;
    chargeAllowed=min(1,max(0,(packMinimum-chargeMin)/0.5));
    heater=heaterMax*live*min(1,max(0,0.5+(if dawnHour>=0 then wakeSetpoint else setpoint)-packMinimum));
    hotel=(if hour<0 then nominalLoad else sleepLoad)*live;
    bootLoad=if dawnHour>=0 and chargeAllowed>0.99 and voltage>voltageMin and avionics>minComputer and bootEnergy<3000 then 10 else 0;
    der(bootEnergy)=rate*(bootLoad);
    restart=if bootEnergy>=2999 and voltage>voltageMin and packMinimum>=chargeMin then 1 else 0;
    busSupply=hotel+heater+actuator+bootLoad;
    solarW=min(availableSolar,busSupply + chargeAllowed*max(0,min(250,(0.85-soc)*10000)));
    terminal.watts=busSupply-solarW;
    netCharge=battery.net_power_w;
    busResidual=solarW-busSupply-netCharge;
    fluxBox=effectiveEA*sigma*((0.4+0.4*deployment)*(box^4-3^4)+(0.6-0.4*deployment)*(box^4-panel^4));
    radiationBox=effectiveEA*sigma*(0.6-0.4*deployment)*(box^4-panel^4);
    fluxPanel=0.46*sigma*(panel^4-skyShare*3^4-(1-skyShare)*ground^4);
    fluxDeck=0.30*sigma*(deck^4-0.50*3^4-0.50*ground^4);
    fluxWheel=0.16*sigma*(wheels^4-0.30*3^4-0.70*ground^4);
    fluxBox=eqBox;
    eqPackA=0.48*heater+0.50*battery.heat_w+0.8*(box-a);
    eqPackB=0.50*heater+0.50*battery.heat_w+0.7*(box-b);
    eqComputer=0.90*(min(4,hotel)+bootLoad)+0.6*(box-avionics);
    eqDeck=0.90*max(0,hotel-4)+mountG*(box-deck)+0.12*(panel-deck)+0.2*(wheels-deck)-fluxDeck+55*sunFraction;
    eqWheel=0.2*(deck-wheels)+0.06*(ground-wheels)-fluxWheel;
    // Power delivered by the PV converter to the bus leaves the panel heat balance.
    eqPanel=0.12*(deck-panel)+radiationBox-fluxPanel+480*incidence*sunFraction*deployment-solarW;
    packC*der(a)=rate*(eqPackA); packC*der(b)=rate*(eqPackB);
    boxC*der(box)=rate*(0.8*(a-box)+0.7*(b-box)+0.6*(avionics-box)+mountG*(deck-box)-eqBox);
    computerC*der(avionics)=rate*(eqComputer); deckC*der(deck)=rate*(eqDeck);
    panelC*der(panel)=rate*(eqPanel); wheelC*der(wheels)=rate*(eqWheel);
    der(heaterWh)=rate*(heater/3600);
    der(heatIntegral)=rate*(0.98*heater+battery.heat_w+0.9*(hotel+bootLoad)+0.06*(ground-wheels)
      +55*sunFraction+480*incidence*sunFraction*deployment-solarW-fluxDeck-fluxPanel-fluxWheel-eqBox+radiationBox);
    heatDelta=packC*(a+b-572)+boxC*(box-285)+deckC*(deck-275)+panelC*(panel-275)+computerC*(avionics-286)+wheelC*(wheels-230);
    thermalResidual=heatDelta-heatIntegral;
  end Parked;
end FlipNightFilm;
