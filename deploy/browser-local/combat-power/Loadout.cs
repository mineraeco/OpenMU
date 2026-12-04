// <copyright file="Loadout.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MekkaMU.CombatPower;

using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.Persistence;

internal sealed record Magnitude(Guid Id, float Value);
internal sealed record Option(Guid Id, int Level, int Index);
internal sealed record Equipment(Guid Id, byte Slot, byte Level, double Durability, bool Skill, int Sockets, int PetXp, Option[] Options, Guid[] Sets);
internal sealed record Loadout(string Name, Guid ClassId, Dictionary<Guid, float> Stats, Dictionary<Guid, float> AccountStats,
    Magnitude[] Grants, Dictionary<Guid, int> Skills, Equipment[] Gear, DateTimeOffset? ExpiresAt);

internal sealed class ActorFactory(GameContext world)
{
    private readonly GameConfiguration config = world.Configuration;
    private readonly Dictionary<Guid, AttributeDefinition> attributes = world.Configuration.Attributes.ToDictionary(a => a.GetId());
    private readonly Dictionary<Guid, Skill> skills = world.Configuration.Skills.ToDictionary(s => s.GetId());
    private readonly Dictionary<Guid, MUnique.OpenMU.DataModel.Configuration.Items.ItemDefinition> items = world.Configuration.Items.ToDictionary(i => i.GetId());
    private readonly Dictionary<Guid, MUnique.OpenMU.DataModel.Configuration.Items.IncreasableItemOption> options =
        world.Configuration.ItemOptions.SelectMany(d => d.PossibleOptions).DistinctBy(o => o.GetId()).ToDictionary(o => o.GetId());
    private readonly Dictionary<Guid, MUnique.OpenMU.DataModel.Configuration.Items.ItemOfItemSet> sets =
        world.Configuration.ItemSetGroups.SelectMany(g => g.Items).DistinctBy(s => s.GetId()).ToDictionary(s => s.GetId());

    public Player Create(Loadout build)
    {
        var account = new OfflineAccount();
        var inventory = new OfflineInventory();
        var character = new OfflineCharacter
        {
            Name = build.Name,
            Inventory = inventory,
            CharacterClass = config.CharacterClasses.Single(c => c.GetId() == build.ClassId),
        };
        foreach (var (id, value) in build.Stats)
            character.Attributes.Add(new StatAttribute(attributes[id], value));
        foreach (var (id, value) in build.AccountStats)
            account.Attributes.Add(new StatAttribute(attributes[id], value));
        foreach (var grant in build.Grants)
            account.AttributeGrants.Add(new AccountAttributeGrant { Attribute = attributes[grant.Id], Value = grant.Value });
        foreach (var (id, level) in build.Skills)
            character.LearnedSkills.Add(new SkillEntry { Skill = skills[id], Level = level });
        foreach (var gear in build.Gear)
        {
            var item = new OfflineItem
            {
                Definition = items[gear.Id],
                ItemSlot = gear.Slot,
                Level = gear.Level,
                Durability = gear.Durability,
                HasSkill = gear.Skill,
                SocketCount = gear.Sockets,
                PetExperience = gear.PetXp,
            };
            foreach (var option in gear.Options)
                item.ItemOptions.Add(new ItemOptionLink { ItemOption = options[option.Id], Level = option.Level, Index = option.Index });
            foreach (var set in gear.Sets)
                item.ItemSetGroups.Add(sets[set]);
            inventory.Items.Add(item);
        }

        return Player.CreateCombatPreview(world, account, character);
    }

    private sealed class OfflineAccount : Account
    {
        public OfflineAccount() { Attributes = []; AttributeGrants = []; Characters = []; }
    }

    private sealed class OfflineCharacter : Character
    {
        public OfflineCharacter() { Attributes = []; LearnedSkills = []; WaitingItems = []; QuestStates = []; }
    }

    private sealed class OfflineItem : Item
    {
        public OfflineItem() { ItemOptions = []; ItemSetGroups = []; }
    }

    private sealed class OfflineInventory : ItemStorage
    {
        public OfflineInventory() { Items = []; }
    }
}
