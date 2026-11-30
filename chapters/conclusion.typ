#import "../template/elteikthesis.typ": *
#import "figures/bench-common.typ": bench
#let _sp = bench.ours.speedup
#assert(calc.round(_sp.lo) == calc.round(_sp.hi), message: "the rounded CUMVS(APD) speedup is not stable: reword the Conclusion")

= Conclusion

Modern Multi-View PatchMatch Stereo algorithms achieve highly accurate 3D reconstructions in large-scale environments. However, they all suffer from insufficient pixel information present on textureless surfaces. Their lack of completeness on textureless surfaces is compensated by extending methods with expensive and complex machinery such as multi-scale reconstruction @acmh_acmm, planar priors @acmp @acmmp, and finding reliable anchors @apd. The resulting reconstruction pipelines consist of several stages, requiring great care for their implementation. Furthermore, the added complexity introduce runtime overhead which is a critical element for real-world adaptibility of these methods @gipuma.


The thesis benchmarked and analyzed 10 state-of-the-art PatchMatch algorithms of the same lineage, to understand how introducing more complex solutions change the quality and the runtime. By analyzing and performance optimizing a selected algorithm (APD-MVS), the thesis have shown that the published runtime or memory usage values are subject to implementation inefficiencies.

Published results omit rigorous explanations around which parts they measure when they conduct runtime comparison studies @mp_mvs @apd. Their evaluations contain noise from implementation inefficiencies and algorithmic complexity, and can lead to false claims or misleading conclusions (@ch-results).


One of the largest contributing factor to runtime was shown to be host-side data handling, and data transfers. The structure of the data handling is inherited across the methods as they share large parts of their codebases with each other. However, some methods load images multiple times to support multi-scale reconstruction, while others do not. The thesis' and an existing third-party's optimization work have both demonstrated that host-side ineffeiciencies can largely be eliminated by careful implementation. Furthermore, the runtime breakdown observes a steady increase in PatchMatch kernel time across the lineage, meanwhile the total runtime varied from method to method. Therefore, the thesis concludes that using PatchMatch kernel time alone would partially resolve the confusion.

Selecting a specific method the presented optimization work improved #calc.round(_sp.mean)#sym.times over the original implementation with negligible (positive) impact to quality. Through the proposed optimized algorithm (_CUMVS(APD)_), the thesis demonstrated that more efficient algorithm implementations, and employing standard practices such as parallel traversal and more compact data structure choices, can recover substantial runtime in the PatchMatch kernels. Similar levels of improvements are expected for any method in the lineage, considering that all share the implementation structure, and analyzing the components of their runtime show similar parts being inefficient. Some of the demonstrated improvements are directly applicable to all methods across the lineage.

The thesis shows that selecting between the published algorithms proves difficult without a large initial investment for replicating published results and conducting a thorough analysis on the expected performance. This fact greatly reduces the real-world adaptibility of these methods. Although the thesis itself does not make a production-grade implementation readily available, it shall provide with more information to support this type of decision making.

The results suggest that the research community needs to adopt the following practices to avoid the continued accumulation of runtime overhead:
+ Benchmarks should evaluate for runtimes as a secondary target to incentivize the community to develop faster alternatives.
+ More in-depth performance analysis for published results are required, such as time complexity analysis of the algorithm.
+ Replicate published values and compare results from the same system.
+ For fairness, provide all input parameters and avoid using different image resolutions unless the reason is explicitly stated.
+ Provide the implementation that was used to carry out comparison studies.
