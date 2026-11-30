#import "../template/elteikthesis.typ": *
#import "figures/bench-common.typ": bench
#let _sp = bench.ours.speedup
#assert(calc.round(_sp.lo) == calc.round(_sp.hi), message: "the rounded CUMVS(APD) speedup is not stable: reword the Conclusion")

= Conclusion
/*eredmenyek ertelmezese a teruleten, feldolgozni az eredmenyeket es ertelmezi az eredmenyeket*/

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

/*
- What software engineering and performance optimization practices should the MVS research community adopt to prevent the continued accumulation of avoidable overhead in future methods?
  - More in-depth analysis of their runtimes
  - avoid comparing implementation runtimes while not focusing on performance, try to compare algorithmic time complexity instead. Avoid comparing memory usage, as it is highly dependent on the implementation rather focus on establishing the memory complexity model of the algorithm.
    - our results show that APD-MVS's algorithm is not a clear winner anymore if it is being compared on the same resolution as others. This is especially helpful for anybody considering using APD-MVS's approach instead of HPM-MVS, or ACMMP, and the decision would require further investigation.
  - benchmarks should focus on evaluating for runtimes as a secondary goal at least to incentivize the community to develop fast alternatives
  - explicitly state the input image resolution and understand how other methods were measured before comparing the quality or runtime to them
*/



/*
- most of the runtime for the algorithm implementations is unnecessary work, and the thesis proves that there is much room for improvement for all methods (all methods because everything derives from the same lineage, improvements can be done even on the core pieces of the systems that are shared among all)
- only quantitative analysis, and qualitative would be interesting as well. ETH3D benchmark is biased towards its laser scanner's accuracy and completeness, and on specific scenes (playground) parts of the scene are not well covered with ground-truth. Also methods are not punished for being eager with their reconstruction around areas where there is no ground-truth.

==== 1. PatchMatch lineage algorithms


Analyzing 



 to avoid mistakes (@sec:bench-converter, @sec:perf-base)

Measured on ETH3D benchmark, the results show 

interesting findings:
- MP-MVS kernel time (2865) vs ACMMP kernel time (2283)!!!! MP-MVS improves the whole reconstruction by not having that much image passes and thus significantly reduces input loading time.
- APD-MVS is not comparing on the same resolution when comparing quality! 

/*
- To what extent is the performance decline across successive PatchMatch MVS algorithms attributable to genuine algorithmic complexity versus inherited implementation inefficiency?
  - no further decline due to implementation inefficiency, algorithms got more complex, but some proved to have improved overall algorithmic performance (MP-MVS)
  - however, all implementations suffer from bad implementation decisions leading them to showcase much worse performances than they could have otherwise achieve
*/


==== Implementation overhead and runtime contributing factors


The thesis have shown that host-side data handling, host-device transfer The largest contributing factors 

/*
- Which implementation-level factors (memory access patterns, GPU occupancy, redundant computation, data layout, host-device transfers) contribute most to the performance gap in existing reference implementations?
  - The biggest contributing factor in the implementations are
    - host-side data handling, host-device transfer (over 40-50% contributing factor for simpler methods)
    - inefficient GPU kernels (APD example where 94.4 seconds went to 0.1 in the anchor search)
    - improper data type selection (uint8 image improves 17% over APD propagation kernel times without any effect on quality, while also reducing memory usage. This change is applicable to all lineage items except CUMVS)
*/

==== Recovering runtime: CUMVS(APD)

/*
- Can a systematically engineered, production-grade reimplementation of a recent state-of-the-art method recover a substantial fraction of the runtime and memory cost while preserving its benchmark accuracy?
  - Yes, as it was proven by third-party implementation CUMVS over ACMM, and now proven by CUMVS(APD) which improved 2x over the original method.
  - Our implementation made the APD-MVS competitive with HPM-MVS and ACMMP in terms of runtime.
*/

==== Discussion

/*
- What software engineering and performance optimization practices should the MVS research community adopt to prevent the continued accumulation of avoidable overhead in future methods?
  - More in-depth analysis of their runtimes
  - avoid comparing implementation runtimes while not focusing on performance, try to compare algorithmic time complexity instead. Avoid comparing memory usage, as it is highly dependent on the implementation rather focus on establishing the memory complexity model of the algorithm.
    - our results show that APD-MVS's algorithm is not a clear winner anymore if it is being compared on the same resolution as others. This is especially helpful for anybody considering using APD-MVS's approach instead of HPM-MVS, or ACMMP, and the decision would require further investigation.
  - benchmarks should focus on evaluating for runtimes as a secondary goal at least to incentivize the community to develop fast alternatives
  - explicitly state the input image resolution and understand how other methods were measured before comparing the quality or runtime to them
*/


*/