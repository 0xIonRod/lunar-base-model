model NightCompare "What-is-LunCoSim film: the FLIP night model run twice in one model, so one plot can show both runs with their own names. Awake keeps a 50 W night load; asleep uses the model default of 3 W."
  FlipNightFilm.Parked awake(sleepLoad=50);
  FlipNightFilm.Parked asleep;
  input Real run(start=0) "1 starts the film clock";
  output Real rover_awake(unit="%") "battery charge, rover left awake";
  output Real rover_asleep(unit="%") "battery charge, rover asleep";
  output Real awake_battery_temp(unit="°C") "coldest cell, rover left awake";
  output Real asleep_battery_temp(unit="°C") "coldest cell, rover asleep";
  output Real day;
equation
  awake.run = run;
  asleep.run = run;
  rover_awake = awake.charge_percent;
  rover_asleep = asleep.charge_percent;
  awake_battery_temp = awake.pack_k - 273.15;
  asleep_battery_temp = asleep.pack_k - 273.15;
  day = awake.day;
end NightCompare;
