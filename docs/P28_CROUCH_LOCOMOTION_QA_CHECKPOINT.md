# P28 — Real crouched TPP and foot contact (isolated QA)

Same canonical project; main runtime is still P25 pending visual/native-mobile acceptance. No APK release, no save modifications. This is an evidence-only checkpoint.

## Durable assets and source
- Cumulative source `libfile_62d0f16c2720819188f438a16e07cf84` SHA256 `8567ed99125d7fbb5c57ccbbefcf1b4e35108e3490e8013f46a17f799506d953`, 33,413,487 bytes, 1860-file full manifest, includes P26/P27. Restore P21 source per previous docs and overlay game/ exactly.
- Evidence and editable Blender production source `libfile_f68e4b8fc8888191ae33e5111d3a5554` SHA256 `086d50352f6d3fd5729bc2a3aaf0f234494f12cb9d13af4695318b2bbfa962e7`, 43,099,177 bytes. Report `libfile_76fc0f9e8090819193d4c066cf15ca66`.
- Scene-derived offline Blender reviews standing `libfile_73227c0a3da08191bc9b2f4a26e100b9`, crouched `libfile_d1526078c93c819190b5ef43d428c9b5`; not Godot raster or Android screenshots.

## Implementation and measurements
FPP remains default; TPP now works while physically crouched. 17-bone Rayan 12 clips (eight preserved plus crouch idle/walk/cast/throw), six skinned surfaces; mesh/textures unchanged between tested crouch v4 and gait-refined v7. Revised wardrobe, connected cape/trim, weighted crest and bracers. Original drafts with excessive model height, floating wardrobe or knees below floor rejected. Final GLB 5,275,412 bytes vs P26 10,043,700; SHA `0f11cd334fa0ab1cb1784cd15c2fc656bf8e8baa64ac73f4117ba95e05c0259f`. Same original licensed donor/asset provenance.

Native crouched height: idle 1.067m, walk sampled 1.097m, throw 1.067m, Nova cast 1.066m versus physical 1.12m capsule. 1.40m overhead room allows TPP; 1.20m tight overhead triggers collision-safe FPP, then restores requested crouched TPP. Authoritative eye ray and actual movement/power mechanics unchanged. Native perspective/power 42/42, viewmodel successor 15/15, FPP 35/35, knife batching 5/5, arm link 8/8, forecourt 42/42. Seven targeted jobs exit0. Original P26 expectations for always-FPP crouch and old asset path intentionally superseded; originals retained.

CPU ankle low-contact motion measurement: same physical 2.8m/s, 13.989m travelled across 300 physics ticks. v4 median 3.904m/s p95 4.680 max 5.017; linearly authored stance and motor-matched rate v7 repeated B/B median 0.095m/s p95 1.150 max 2.710 (325 samples), ~97.6% median reduction. Max transition contact remains to refine; not full artistic or renderer proof.

Android preset export data-only ZIP 293,378,986 bytes, 1041 files, all CRC pass, SHA256 `77481e04d2ec7ca4af65a6cf89758b477658e73069e1fbbfe658c615945d918e`; old P26 body absent, current Rayan, glove, required sleeve textures and Reach present, QA absent. Native headless main-pack boot exit0 (abrupt 60-frame smoke has 5 exit-leak warnings) and external crouch/powers QA on exported pack itself **42/42** with no logged error. No APK installed, no phone/GPU claim.

## Next acceptance
P27 isolated Reach streaming improved, but realm entry construction still spikes 125–451ms in prior native route. Isolate per-section CPU profile and cache exact immutable collision resource data / split expensive jobs without changing gameplay, outputs or original checks. Then review especially Mirage guard/castle artistic quality and lighting, improve real assets with native collision/door guard checks. P28 character remains below owner's AAA aesthetic target. Preserve one game and existing saves.
