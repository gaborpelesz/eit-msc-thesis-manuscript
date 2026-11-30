#import "../template/elteikthesis.typ": *
#import "figures/bench-common.typ": bench
#let _sp = bench.ours.speedup
#assert(calc.round(_sp.lo) == calc.round(_sp.hi), message: "the rounded CUMVS(APD) speedup is not stable: reword")

#heading(level: 1, numbering: none, outlined: false)[Abstract]

PatchMatch Multi-View Stereo (MVS) is a widely used classical approach to dense 3D reconstruction from photographs. A lineage of methods descending from ACMH has repeatedly raised reconstruction quality on public benchmarks. The benchmarks rank methods with the focus being on quality. The runtime submissions are self-reported, unverified and often placeholders. The time needed to reconstruct a scene has grown from minutes to hours, sacrificing real-world adaptability. This thesis asks how much of that cost belongs to the algorithms and how much to the way they were implemented.

Ten open-source implementations of the lineage are measured on the 13 training scenes of the ETH3D benchmark, each at the parameters its authors chose. The benchmark is executed with resource monitoring and injected timers that divide runtime into phases such as input loading, PatchMatch and fusion. The results show that a large portion of the runtime is spent on components such as input data-handling and host-device transfer, rather than on the core component, the PatchMatch device kernel. To test whether the cost can be recovered, the thesis integrates the algorithm of APD-MVS into the production-ready framework of CUMVS. After analyzing the factors behind the runtime, the work applies several targeted optimizations, each a simple change. These changes eliminate many of the original contributing factors and significantly improve the PatchMatch kernel. The resulting implementation, CUMVS(APD), is #calc.round(_sp.mean)#sym.times faster than the original APD-MVS with a negligible (positive) change in its quality, measured as part of the benchmarking effort.

The published runtime figures of these methods therefore reflect their implementations as well as their algorithms and should not be compared directly. The thesis recommends that benchmarks incentivize performance improvements by scoring runtime, and that comparisons report the PatchMatch phase separately, state the input resolution, and be measured on one system with released evaluation steps and code for reproducibility.
