# Guns and throws

In the range, hold aim for the long grip on a rifle, shotgun or crossbow. The pistol and flare gun use the one-handed aim from the proof. A gun swung without aiming turns butt first. All five recoil through the arms, shoulders and head.

![Godot comparison of the common grip and the five new actions](../../tools/artrender/player/guns.jpg)

The comparison shows the old aim, equipped aim, recoil and two selected reload poses. The moving parts use the same weapon pictures as the hand. WeaponMechanism cuts them into regions in source pixels and draws the working pieces. Check those cuts when replacing the five sprites.

WeaponHands still decides when to fire or spend ammunition. WeaponMotion stretches each reload to its timer. The shotgun starts a fresh action for each shell. Its recording has several clicks, so only the first isolated click plays per shell. Shorter recordings start late. Loading stops the voice on completion or interruption. A jam has its own racking motion.

A throwable uses its flight picture and scale in the right hand. On launch the held copy disappears and the flying picture starts at the release socket. Its visual offset falls to zero over 75 ms. Flight, walls, hits and inventory keep their original rules.

The approved pack includes one rendered aim. The other sixteen movements use the puppet and the moving weapon pieces. The change between puppet and frame art is visible, especially on the backpack. The [scope table](../art/proof_scope.csv) tracks later renders. The weapon scenarios cover interruptions, individual shells, jams, melee timing and the launch tick. The crossbow unit test measures the toe against the stirrup through the draw.
