# V930 integration: smaller normal walkers

Problem: the regular walker filled too much of the shoulder-camera view at close range. The visual skeleton now renders at 88% of its previous size around the actor's ground origin; the shoes were already very close to that origin. Runner, brute, roof boss, the camera, movement, spawn behavior, and established combat hit volumes are unchanged. The existing storefront pose guard now evaluates the visual skeleton's actual scale; its displacement is still converted in unscaled actor space.

QA uses the real title and D1 scene, stages a walker, runner, brute and roof boss through their actual factory, and tests a torso trace and damage, movement settings, camera transform/FOV, and which skeletons scaled. This is headless; gameplay footage, appearance against the reference and hardware rates remain unverified. The wider existing combat hit tolerance was deliberately preserved. Window/ground entry is independent and was not changed.
