return {
	{
		name = "serializer keeps objective flags inventory weapon vitals checkpoint and documents",
		run = function(serializer)
			local payload = serializer.serialize({
				CurrentObjectiveId = "OBJ_GET_FUSE",
				Flags = { PowerRestored = true },
				Inventory = { { Id = "DOC_TEST", Category = "document" } },
				Weapon = { WeaponId = "Handgun", AmmoInMagazine = 5, ReserveAmmo = 18 },
				Health = 72,
				Battery = 40,
				LastCheckpointId = "checkpoint_hall_1",
				Documents = { "DOC_TEST" },
			})
			assert(payload.CurrentObjectiveId == "OBJ_GET_FUSE", "Objective ID should be serialized")
			assert(payload.Flags.PowerRestored == true, "Flags should be serialized")
			assert(payload.Weapon.AmmoInMagazine == 5, "Weapon state should be serialized")
			assert(payload.Health == 72, "Health should be serialized")
			assert(payload.LastCheckpointId == "checkpoint_hall_1", "Checkpoint should be serialized")
			assert(payload.Documents[1] == "DOC_TEST", "Documents should be serialized")
		end,
	},
	{
		name = "deserialize restores saved runtime fields",
		run = function(serializer)
			local restored = serializer.deserialize({
				CurrentObjectiveId = "OBJ_ESCAPE_HALL",
				Flags = { ThreatReleased = true },
				Inventory = { { Id = "KEY_1" } },
				Weapon = { WeaponId = "Handgun", AmmoInMagazine = 3, ReserveAmmo = 9 },
				Health = 55,
				Battery = 25,
				LastCheckpointId = "checkpoint_exit",
				Documents = { "DOC_EXIT_MEMO" },
			})
			assert(restored.Health == 55, "Health should be restored")
			assert(restored.Weapon.ReserveAmmo == 9, "Weapon reserve ammo should be restored")
			assert(restored.Documents[1] == "DOC_EXIT_MEMO", "Documents should be restored")
		end,
	},
}
