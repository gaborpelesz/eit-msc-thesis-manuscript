#import "../template/elteikthesis.typ": *
#import "figures/parallax.typ": parallax-figure
#import "figures/epipolar.typ": epipolar-figure
#import "figures/plane-sweep.typ": plane-sweep-figure
#import "figures/patchmatch.typ": patchmatch-figure
#import "figures/checkerboard.typ": checkerboard-figure

= Background <ch-background>

// | Background (MVS, PatchMatch, GPU model, ETH3D metrics) | 7 |

/*
short 3D reconstruction and Dense MVS intro, contains the formulation of patch match algorithm and focuses on early patch match implementation. Also intros the general structure of MVS programs and ETH3D as a benchmarking target.

make sure we include enough GPU and performance optimization background to cover methodology and results sections. Especially considering the deep analysis.

(budget 7 pages)
*/

The goal of 3D reconstruction is to formulate and capture a secondary representation of a scene or objects of the real world. 3D reconstruction is possible through a wide range of techniques and devices. Active sensing approaches use a camera or similar sensor in combination with emitters or complementary sensors to give range measurements or immediate surface information. Structured light uses a camera in combination with a known projected pattern and derives information from how the pattern is bending on the surfaces. Meanwhile, time-of-flight sensors typically use an infrared laser to estimate depth based on the round-trip time from emitting the light ray to its reflection on the object hitting the sensor (e.g., LiDAR). Passive sensing approaches focus on existing information, such as natural light, thermal radiation, or other naturally emitted waves.

The focus of this thesis is the passive approach where 3D information is retrieved from color images captured by ordinary cameras.



== Image-based 3D reconstruction <sec:image-based-3d>

#place(auto, float: true, clearance: 22pt, parallax-figure)

An image-based stereo reconstruction relies on the parallax effect between images from different viewpoints. Parallax (#ref(<fig-parallax>)b) is the optical effect that describes the relative motion of objects based on their distance to the camera. Given the camera's internal parameters (intrinsic parameters) and its position and orientation (extrinsic parameters) relative to the other views. A 3D point can be recovered by _triangulation_ (#ref(<fig-parallax>)a), if its 2D projection (its pixel) is known in at least two viewpoints. More precisely, the 3D point lies at the intersection of 3D lines that go through the optical center and the point's projection on the image plane @hartley_zisserman_mvg. Notice that obtaining a dense 3D representation is fundamentally a search problem between images. Triangulation gives the exact 3D position of all observed points if for any pixel of one image, its corresponding pixel is known on the other. A stereo algorithm has to search through all pixels between views, find the correspondences with the highest likelihood, and return the matching pixels, as shown in #ref(<fig-epipolar>). Utilizing the cameras' known relative position and orientation, an algorithm can reduce the search space using epipolar geometry. A 3D point's projection on one image is constrained to lie on a line (_epipolar line_) on another image @hartley_zisserman_mvg.

#place(auto, float: true, clearance: 22pt, epipolar-figure)

The stereo correspondence problem can then be stated as follows. For a pixel $p$ of a reference image $I_r$ that observes a scene point $upright(bold(X))$, its _correspondence_ in another image $I_j$ is the projection $q^*$ of $upright(bold(X))$ into $I_j$. Its position on the epipolar line is defined by $l_j (p)$. Since $upright(bold(X))$ is unknown, stereo methods score candidates $q in l_j (p)$ with a _matching cost_ $rho_j (p, q)$. Generally, the matching cost defines the photometric dissimilarity between a window around $p$ in $I_r$ and the corresponding window around $q$ in $I_j$. A low cost indicates that both windows likely observe the same surface, i.e., they are _photo-consistent_. In the naive approach, taking the candidate $q$ of lowest cost at every pixel independently gives the solution (winner-takes-all):

$ hat(q)(p) = op("arg min", limits: #true)_(q in l_j (p)) rho_j (p, q). $ <eq:stereo-correspondence2>

where $rho_j (p, q)$ denotes the matching cost between $p$ and a candidate $q$, commonly defined as the Sum of Squared Differences (SSD) of the intensities in their surrounding windows

$ rho_j (p, q) = sum_(delta in cal(W)) (I_r (p + delta) - I_j (q + delta))^2 $ <eq:ssd>

where $cal(W)$ is the set of pixel offsets of a square window centered on the origin, e.g., $cal(W) = {-k, dots, k}^2$ for a $(2k+1) times (2k+1)$ window. Since $q$ generally lies at a sub-pixel position, $I_j (q + delta)$ is obtained by interpolation.

The result of stereo matching is commonly stored as a _disparity map_. In a _rectified_ image pair, where epipolar lines coincide with image rows, the _disparity_ $d$ of a pixel $p$ is the horizontal offset between $p$ in $I_r$ and its match $hat(q)(p)$ in $I_j$. Disparity is the measured parallax of the observed scene point $upright(bold(X))$ (#ref(<fig-parallax>)).  Alternatively storing a _depth map_ is possible, in which each pixel $p$ holds the depth of $upright(bold(X))$ along the optical axis of the reference camera. Notice that disparity $d$ is inversely proportional to depth, $Z = f B \/ d$, where $f$ is the focal length in pixels and $B$ the baseline.

So far the assumption was that the camera internal parameters (focus, optical center offset, distortion coefficients) and their relative position and orientation are known. However, if the camera is moving through a scene capturing multiple images, the relative position and orientation of these views are commonly unknown. Structure from Motion (SfM) finds and uses many reliable distinct features across multiple images to define an optimization problem to find the camera's intrinsic and extrinsic parameters. The algorithm first finds and matches the corresponding features, constructs a 2D track from the matches, and solves an initial SfM model which it then refines using bundle adjustment @furukawa2015_mvs_tutorial. Given an initial state for the camera parameters, the optimization can iteratively project the 3D point candidates (calculated from the point correspondences) onto the images, and calculate the error between the point's projected and observed pixel location (_reprojection error_) @hartley_zisserman_mvg. Nowadays, a widely used open-source tool for SfM and a general 3D reconstruction pipeline is COLMAP @colmap_sfm. A reliable and accurate SfM reconstruction is key for obtaining an accurate dense 3D representation, often requiring sub-pixel level reprojection errors @furukawa2015_mvs_tutorial. SfM pipelines also produce a set of reliable 3D points that can be utilized in dense reconstruction initialization.

== Multi-View Stereo <sec:bg-mvs>

_Multi-View Stereo_ (MVS) is the focus of this thesis and it extends the stereo formulation to more than two images. Although two views suffice for dense depth estimation @scharstein2002_taxonomy @tosi2025_deep_stereo_survey, incorporating additional views offers several advantages. First, additional views mitigate occlusion, i.e., a surface point that is visible in the reference image but hidden by a foreground object in another. These points are frequently visible in a third view therefore a correspondence can still be established @furukawa2015_mvs_tutorial @colmap_mvs. Second, redundant observations improve precision. Image noise, the sampling of the sensor, and other contributing factors perturb every measurement. When the matching costs of several image pairs are accumulated, the variance of the depth estimate decreases with each additional pair @okutomi1993_multibaseline. Note that systematic errors, such as inaccurate camera calibration, are not averaged out in this way and continue to bound the attainable accuracy. Third, additional views reduce _matching cost ambiguity_, a failure that can happen on repetitive textures creating false matches. A two-view matching cost along the epipolar line may exhibit several comparable minima, while a wrong depth hypothesis rarely remains photo-consistent across multiple views @okutomi1993_multibaseline. Weakly textured regions, by contrast, remain ambiguous regardless of the number of views. Finally, multiple views relax the trade-off governed by the _baseline_, i.e., the effective distance between the optical centers that define the triangulation angle (#ref(<fig-epipolar>)). Relative to scene depth, a wide baseline yields a large triangulation angle and therefore precise depth, but it enlarges the disparity range that must be searched @okutomi1993_multibaseline and makes the same surface appear more dissimilar across views @furukawa2015_mvs_tutorial. Therefore matching becomes harder and false matches more likely. A narrow baseline has the opposite effect. Combining near and distant neighbors overcomes this trade-off between precision and correctness @okutomi1993_multibaseline.

The disadvantage of MVS is that the compute cost of matching grows linearly with the number of source views @zheng2014_joint_view_selection @colmap_mvs. Furthermore, not every view is informative for every pixel. A view may be occluded, differently illuminated, captured at a very different resolution, observe the surface at a grazing angle, or simply be too close to the reference to provide sufficient parallax @zheng2014_joint_view_selection @colmap_mvs. More modern MVS algorithms therefore select views at two levels: a set of neighboring source images per reference image, which bounds the computational cost, and, within this set, the views that enter the matching cost of each pixel, which provides robustness to occlusion and appearance changes @goesele2007_community_mvs @zheng2014_joint_view_selection @colmap_mvs.



/*
#todo[we can also cite 3d_survey2026 to support the learning-based claims]
*/

/*
- reference image -> the image being reconstructed
- source images -> the images where we are trying to find the correspondences
 
-  Note that in a two-view case, this is trivial. One can find the epipolar line on the neighbor image, and evaluate all pixels on that line to find a match. It is possible that the point is not visible on the other image which can be filtered out by a threshold on the cost or the strength of the consistency compared to the other candidates. However, MVS problems require going through all pixels in all images and matching that with other pixels in other images which is a really compute-intensive task @gipuma. In case of rectified images (the epipolar line is horizontal) with 2000x1000 pixel resolution, in the naive case this means 2000x1999x1000 = 4 billion comparisons and 4 billion entries in a cost volume. Traditionally, global matching methods calculated the dense cost volume in a predefined depth (or disparity) range. There are sparse and memory efficient approximations, and methods that are using image pyramids to densely sample the search space on a lower resolution example, then restrict the search space around the predicted disparities. These methods can be considered local in the search space. It is easy to see how this approach starts to fail in a large-scale outdoor setting. The depth range is unknown and potentially extremely large growing the cost volumes into unbareable sizes unless the precision is limited. 
*/

=== Plane-sweeping stereo <sec:background-plane-sweeping>


Plane sweeping is one algorithm to calculate and aggregate the matching cost across multiple views @yang2003_realtime_stereo_gpu @collins1996_space_sweep. The method sweeps a plane, parallel to the reference image, through scene space with discrete steps (#ref(<fig-plane-sweep>)) in a depth range. For the current plane $Pi_d$ at depth $d$, a pixel $p$ along with its matching window is back-projected onto the plane along its viewing ray and from there projected into the source images $I_j in S$. Notice that doing this for every pixel is the same as projecting each source image onto the plane and viewing them from the reference camera (an optimization that maps well to modern GPUs @gallup2007_plane_sweeping). The photometric cost $rho(Pi_d, p)$ calculated is an entry of the _cost volume_ for $p$ at depth $d$. Every other plane gives another candidate on the ray (red circles), which falls elsewhere on the epipolar line of $p$ (blue circles). In a winner-takes-all approach, the depth with the lowest cost is kept and the cost volume recorded (local matching, see @ch-litreview).

#place(auto, float: true, clearance: 22pt, plane-sweep-figure)


=== MVS algorithms in general

Classical MVS algorithms perform the following steps: matching cost computation across reference and source views, cost aggregation from multiple views, disparity computation/optimization, and disparity refinement. First, matching cost is calculated for all views against the reference (#ref(<eq:ssd>)). Then, these matching costs are combined together to give the aggregated cost $rho (p, q)$ across all source views. To estimate a depth map, every depth hypothesis needs to be tested for every pixel. The cost computation calculates a cost for all hypotheses and stores them in a cost volume. In this case the depth-range on which the cost is computed is bounded. The cost volume quickly grows by introducing higher resolution images, or by requiring higher precision depth estimates at a larger range. Local matching methods define a cost to compare candidate correspondences using a photometric error that can be minimized across the epipolar line. This photo-consistency is measuring how similar two pixels are given their surrounding area (as described in #ref(<sec:bg-mvs>)). However, the global minimum of the cost profile across the epipolar line can falsely lead to an incorrect correspondence match. Global matching methods consider the whole cost volume and introduce an objective over all pixels. They enforce properties like smoothness between neighboring pixels, based on the assumption that in general surfaces are piecewise smooth. While global matching works well in a two-view case @scharstein2002_taxonomy, these methods don't scale to multiple images due to their high computational and high memory needs in a large number of high-resolution images. The entire cost volume has a $O(W H D)$ memory complexity to store given discrete depth range $D$, at image resolution $W times H$. @furukawa2010_cmvs @gipuma

Storing the cost volume, at least partially, is necessary to improve on the winner-takes-all approach. Besides, it requires defining the precision on the depth-range for the optimization ahead of time. The same problem arises in modern learned MVS approaches, where the cost volume is calculated by a neural network using learned features and regularization. Even though much progress has been made in order to reduce the memory requirements of these approaches @apd, methods such as @yao2019_rmvsnet @gu2020_casmvsnet can still only compute the depth at a lower resolution or over a low precision depth-range, and have to fine-tune these through costly refinement approaches.

== PatchMatch Multi-View Stereo <sec:bg-pm-mvs>

The main focus of this thesis is an algorithm family called PatchMatch MVS, which became the dominant approach for large-scale complex scenes @colmap_mvs @gipuma @apd @acmh_acmm @acmmp @acmp @eth3d_dataset @dpe @dvp @dvp_plus_plus @apde @zhou2021_dp_mvs @hpm @hpm_plusplus. #ref(<ch-litreview>) analyzes the history of 3D reconstruction algorithms, while the goal of this section is to introduce PatchMatch without an in-depth review of the long history of its predecessors.

The thesis differentiates between two fundamentally different problems in MVS:
- small-scene or object centric reconstructions @furukawa2015_mvs_tutorial @seitz2006_mvs_evaluation @dtu_dataset
- large-scale reconstructions @furukawa2015_mvs_tutorial @colmap_mvs
The former considers relatively small-scale indoor scanning, usually in more controlled environments (e.g., objects on a turn table @hernandez2004_silhouette_stereo_fusion). On the other hand, accurate large-scale outdoor scene reconstructions pose several challenges over these typical cases. One of these challenges is that objects are regularly found far away from the imaging device, requiring high-resolution imagery during MVS processing for surface details. Another challenge is that the number of required images grows with the size of the imaged scenes. Examples are reconstructing outdoor urban areas, drone-based mapping solutions, or reconstructing from large collections of unstructured internet photography.

=== Pixelwise plane estimation <sec:bg-patchmatch>

Sweeping a plane parallel to the reference image assumes a surface also parallel to the image itself. This leads to _fronto-parallel bias_: on a slanted surface, the pixels of the matching window lie at different depths, so a single fronto-parallel plane cannot bring all of them into correspondence at once. These windows create ambiguous matches @gallup2007_plane_sweeping @gipuma.

Introducing several plane sweeping directions has been demonstrated to improve slanted surface reconstruction @gallup2007_plane_sweeping. Taken to its limit, this idea leads to _PatchMatch Stereo_ @bleyer2011_patchmatch_stereo, an algorithm that estimates a 3D plane at every pixel of a reference image using a randomized iterative approach. The 3D plane estimation is analogous to plane sweeping from infinite directions, therefore, it reduces the fronto-parallel bias. The space of all planes is infinite and cannot be stored as a cost volume. Instead, the algorithm searches the cost using the idea of _PatchMatch_ @barnes2009_patchmatch, an approximate nearest neighbor search built on two observations: good matches can be found by random sampling, and neighboring pixels tend to share them, so a single good sample can be passed on to its surroundings. The search space is continuous, allowing any sub-pixel disparity/depth. Note that due to its iterative nature, the algorithm only has to store the current hypothesis of every pixel (four values per pixel, independent of the depth range @gipuma) instead of the worst-case $O(W H D)$ cost volume. Besides, the reduced memory makes GPU implementations more feasible.

PatchMatch Stereo was originally formulated for a rectified image pair @bleyer2011_patchmatch_stereo, with planes in disparity space. Extensions to the MVS case have been made by defining the plane in scene space @shen2013_patchmatch. Given a reference image $I_r$ and its source images $I_j in S_r$, the goal is to find a _plane hypothesis_ $theta_p = (d_p, bold(n)_p)$ for each pixel $p$ of $I_r$, with a depth $d_p$ along the viewing ray of $p$ and a surface normal $bold(n)_p$ (#ref(<fig-patchmatch>)a). The plane induces a homography $H_j (theta_p)$ between $I_r$ and any of the source images $I_j$ @hartley_zisserman_mvg, which maps the cost window around $p$ onto the quadrilateral that the slanted surface occupies in $I_j$ (similarly to @sec:background-plane-sweeping). The candidate $q$ of #ref(<eq:ssd>) is thus fully determined by $theta_p$, and neither an epipolar search nor rectification is needed:
/*
@bailer2012_srmvs used PatchMatch-style propagation for multi-view depth maps a few months earlier, but grew the depth maps from the SfM sparse points instead of searching random planes.
*/

$ rho_j (theta_p) = sum_(delta in cal(W)) (I_r (p + delta) - I_j (H_j (theta_p) (p + delta)))^2. $ <eq:pm-cost>

Careful aggregation of the costs $rho_j (theta_p)$ over multiple source images is necessary, since occlusion or the camera's field-of-view may limit their observation on the point. Selecting the $K$ lowest costs @gipuma, or weighting the source images per pixel are both approaches for aggregation (see view selection of @sec:bg-modern-pm).

#place(auto, float: true, clearance: 22pt, patchmatch-figure)

The algorithm starts from randomly initialized planes in all pixels. The random initialization draws $d_p$ from the depth range $[d_min, d_max]$ of the scene, given by the SfM sparse points (@sec:image-based-3d), and $bold(n)_p$ only from normals that face the reference camera @shen2013_patchmatch @gipuma. One _iteration_ goes through all pixels of $I_r$ once, from top-left to bottom-right, and the next iteration traverses them in the reverse order. Each pixel $p$ calculates its matching cost using its current plane and the cost of using the already visited neighbors' planes (e.g., the left and upper neighbors in a forward iteration). Next, it compares the costs and adopts a neighbor's plane if its cost is lower than its own (#ref(<fig-patchmatch>)b). Thus, the algorithm _propagates_ good hypotheses throughout the image. Propagation builds on the assumption that large regions of the scene are well approximated by the same plane, so a single good random guess in a region is enough, as the iterations spread it to the rest of the region @bleyer2011_patchmatch_stereo. Right after propagation, within the same iteration, the algorithm _refines_ the plane of $p$: it perturbs $d_p$ and $bold(n)_p$ randomly and takes the perturbed plane if it reduces the matching cost. The refinement repeats with a progressively smaller perturbation range, moving from correcting a wrong plane to capturing fine details. Moreover, refinement introduces new planes that propagation can pass on to the subsequent pixels. Three iterations are empirically sufficient for achieving good results @bleyer2011_patchmatch_stereo @gipuma. Alongside a _depth map_, PatchMatch MVS acquires a _normal map_ as its output from the estimated plane orientation in each pixel to further describe the observed surface.

/*
- patch match history:
  - PatchMatch algorithm for interactive editing: Barnes et al. 2009
  - Bleyer 2011 slanted planes for stereo, strictly sequential, authors call a GPU port an obvious idea but it is only stated as a future work
  - bailer 2012: row column paralellize (useful info: their depth-map filtering step is dominated by I/O which a production ready implementation can easily resolve by background i/o threads)
  - shen 2013: same seemingly independent paper moving patchmatch from two-views into multi-view. In a sentence, we can state that "Bailer2012 and Shen2013 carried PatchMatch from two-view stereo to multi-view stereo"
  - zhen 2014: single-neighbor alternating sweeps on GPU then they implemented a parallel version of this algorithm that could paralellize across 1 axis of images at the time, doing sweeps.
  - COLMAP uses Zheng sweeps
  - Gipuma 2015: 50s -> 2.7s, a paper with great focus on PatchMatch efficiency, introduced the checkerboard propagation which created a highly efficient MVS algorithm. They also have a fast mode that uses algorithmic approximation
*/

=== Modern 3D reconstruction with PatchMatch <sec:bg-modern-pm>

Every modern PatchMatch MVS reconstruction system uses the following stages to compute a 3D point cloud @colmap_mvs @apd @acmh_acmm @acmmp @acmp @dpe @dvp @dvp_plus_plus @hpm @hpm_plusplus:
+ For each _reference image_ $I_r$, an *image-level view selection* algorithm selects $N$ neighboring _source images_ $I_j$, $j in cal(N)(r)$, from the set of all images $cal(M) = {1, dots, M}$, where $cal(N)(r) subset cal(M) without {r}$ and $|cal(N)(r)| = N$.
+ Given a reference image and its source images, a PatchMatch propagation algorithm iteratively *estimates and refines a depth map and a normal map*.
+ Consistent reference and source pixels from the depth maps are fused into a single 3D point cloud.

/*
4. A cost model
Per reference image, cost is pixels × source views × patch taps × iterations × passes. The Literature Review can then place each lineage step as “multiplies term X”, using compendium §2.2’s numbers. That turns a list of papers into an argument.
*/

==== Checkerboard propagation <sec:bg-checkerboard>

One of the core problems of early PatchMatch formulations was the sequential nature of the propagation scheme. Modern PatchMatch MVS algorithms use a diffusion-like _checkerboard_ propagation to parallelize across half of the pixels at the same time @gipuma, mapping well to GPUs. The propagation labels each pixel _red_ or _black_ in a checkerboard pattern and only the opposite colors are used for candidate hypotheses during updates (#ref(<fig-checkerboard>)a). The pattern ensures that while a pixel is being updated in an iteration, its neighbors are not, avoiding race conditions in the parallel case. More recent approaches use many candidate hypotheses to accelerate information propagation @gipuma.

#place(auto, float: true, clearance: 22pt, checkerboard-figure)


==== View selection <sec:pixelwise-view-selection>

In a real-world large-scale reconstruction scenario as well as in larger benchmarks @eth3d_dataset @tanks_and_temples_dataset the covered area cannot be observed by all images. Including all images would lead to poor results and ambiguous matches. The goal of image-level view selection is to find a small set of source images that can be used for photo-consistency evaluation in the reference image. The algorithm to select views uses the existing SfM reconstruction. Two images that share many _sparse points_ (used in SfM triangulation) observe the same part of the scene with a similar appearance. Dense matching between such views will generally succeed in depth estimation @goesele2007_community_mvs. The number of shared sparse points is not sufficient as it favors nearly co-located cameras whose short baseline leaves depth poorly constrained. Practical view selection scores therefore combine the shared points with the triangulation angle between the cameras. Viewing angle differences of 5-15° are a good compromise between matching reliability and depth precision @furukawa2015_mvs_tutorial. Selecting 5-20 source images per reference is a common practice in most MVS systems @acmh_acmm @acmp @acmmp @apd @hpm @hpm_plusplus @dpe @dvp.

==== Depth map fusion

A large range of merging techniques has been proposed for fusing depth maps together into a single 3D point cloud. However, PatchMatch MVS methods mostly avoid any complex machinery. They focus mostly on generating the best possible depth maps and instead employ basic fusion strategies @gipuma. Depth discontinuities, occlusion boundaries, and distant camera estimates are unreliable in depth maps and they must be suppressed or filtered out for reliable 3D reconstruction @furukawa2015_mvs_tutorial. In the simple consistency-based fusion algorithm, each reference image pixel's depth is checked against all source views. A source view agrees with a depth if the reference pixel, reprojected through the source view's depth map, lands within 2~px of itself, the two depths differ by less than 1% (relative), and their normals by less than 10°. ACMH, ACMM and ACMP keep a depth on which at least two source views agree @acmh_acmm @acmp; ACMMP keeps a depth with a single agreeing view, provided that a consistency score weighted by these three errors passes a threshold @acmmp. Apart from being cheap to compute (COLMAP reports negligible fusion runtime @colmap_mvs), the advantage of a simple fusion method is that tuning the parameters to balance accuracy and completeness does not require depth recomputation @gipuma.

/*
Note, colmap MVS claims that the fusion is negligible compared to depth estimation. This is generally not necessarily true in most of the implementations I think, but have to check how it comes out from the benchmarks. It could show that this is an implementation overhead and it should actually be negligible while it isn't.
*/

/*
== GPU execution and performance

define
- occupancy
- latency-bound
- synchronisation
- streams and fast-math

- The CUDA Programming Guide and Best Practices Guide. The latter says “higher occupancy does not always equate to higher performance”; cite that before calling 33 % occupancy a defect.
- Roofline (Williams et al., CACM 2009).
- Volkov (GTC 2010) and Little's law.
- Hwu, Kirk & El Hajj, 4th ed., 2022.
- The Nsight Compute documentation.

//  Kriegel et al. 2017:
// - It's in Knowledge and Information Systems 52:341-378 and labelled as a survey paper. Its key line: runtimes of one algorithm "can differ by several orders of magnitude due to implementation differences, without actual algorithmic differences". It also argues for exactly your design: compare implementations in the same framework, at the same level of optimisation. Their field is clustering and outlier detection, so cite it as the general precedent, with your thesis as the MVS case.
*/