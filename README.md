# AER1202 — Flight Dynamics & Autopilot Design

University of Toronto · MEng Aerospace · Final Project (Vraj Patel)

Linear modeling, LQR/LQT control, and 6-DOF Simulink simulation for a UAV path/approach autopilot, plus lateral-directional control for a Boeing 777 model.

## What’s inside

| Area | Contents |
|------|----------|
| **Q1** | Drone longitudinal/lateral linear models, actuator augmentation, LQR/LQT design |
| **Q2** | Flight-path & approach autopilot — waypoint following, cross-track control, glide path |
| **Q3** | Boeing 777 lateral-directional state-space model and control |
| **Simulink** | `drone_6dof*.slx`, `b777_6dof.slx` |
| **Report** | `AER1202_FinalProject_Vraj.pdf` |

## Stack

MATLAB · Simulink · LQR / LQT · 6-DOF flight dynamics

## How to run

1. Open MATLAB in this folder.
2. Load vehicle data (`drone_data.mat` / `b777_data.mat`) as needed by each script.
3. Run in order:
   - `Project_Q1.m`
   - `Project_Q2.m`
   - `Project_Q3.m`
4. Open the matching `.slx` models for nonlinear 6-DOF checks.

## Showcase

The interactive page is in `showcase/`. From that folder:

```bash
npm install
npm run dev
```

It plays the Q2c mission and shows the Q3 hunting and fault-detection results.

## Author

**Vraj Patel** · Aerospace GNC  
[GitHub](https://github.com/Vraj-M-Patel) · [Portfolio](https://vrajpatell.vercel.app)
