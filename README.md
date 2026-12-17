# Raytracing
A raytracing learning journey, implemented in Jai!

Following the books and tutorials from:
- [_Ray Tracing in One Weekend_](https://raytracing.github.io/books/RayTracingInOneWeekend.html)
- [_Ray Tracing: The Next Week_](https://raytracing.github.io/books/RayTracingTheNextWeek.html)

![Showcase render](docs/showcase.png)

## Building

`jai first.jai` builds the executable into `bin/` as an optimized build.
`jai first.jai - debug` builds the executable into `bin/` as a debug build.

## Rendering

To open the live render window:
```bash
./bin/raytracing

# Specify number of threads to use while rendering.
./bin/raytracing -threads 4
```
