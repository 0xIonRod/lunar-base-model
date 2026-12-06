# Powered Griffin verification context

The reusable vehicle contains an electrical/thermal network that consumes
physical Sun samples. A component fixture which instantiates that complete
vehicle must supply an environment even when its observer only checks geometry.
An unavailable irradiance or framed direction is not a valid zero-light input.

The standalone system, lander, visual-configuration, landing-leg, propulsion,
tank and solar fixtures reference the existing
`environments/lunar_surface_base.usda` at their fixture root. This supplies the
shared lunar gravity, physical Sun and contact-material preamble. It adds no
terrain, rover mission, guidance sequence or descent lifecycle. The controlled
fixture lighting is not a qualification of a flight epoch or touchdown site.
The bus fixture uses the same preamble.
