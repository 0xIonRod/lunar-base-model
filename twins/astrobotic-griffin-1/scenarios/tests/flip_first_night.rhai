// Evaluate a contiguous portion of the retained native output grid.
// The host passes all rows in order, keeping each request inside Rhai's array budget.
fn assess_window(rows, dark_hours, limits) {
    let warm=true;let powered=true;let charged=false;let restarted=false;
    for r in rows {
        let h=r[0];let t=min(r[1],r[2]);
        if h>=0.0 && h<=dark_hours {
            warm=warm && t>=limits[0] && r[3]>=limits[1];
            powered=powered && r[4]>=limits[5] && r[8]>=0.99;
        }
        if h>=dark_hours {
            if r[7]>1.0 && t>=limits[2] {charged=true;}
            if r[9]>0.5 && r[5]>=limits[3] && r[6]>=limits[4]-1.0 {restarted=true;}
        }
    }
    #{thermal_survival:warm,night_power:powered,charged:charged,restarted:restarted,rows:rows.len()}
}
