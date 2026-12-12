// <copyright file="QuestAttributeRewardTest.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Tests;

using Moq;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.DataModel.Configuration.Quests;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.PlayerActions.Quests;
using BasicModel = MUnique.OpenMU.Persistence.BasicModel;

/// <summary>
/// Tests that an attribute which a quest rewards counts right after the quest, not only after the next login.
/// </summary>
[TestFixture]
public class QuestAttributeRewardTest
{
    /// <summary>
    /// Tests that an item which requires the 'Gain Hero Status' quest, e.g. the Crystal of Destruction, can be used
    /// as soon as the quest is completed, and not before.
    /// </summary>
    [Test]
    public async ValueTask QuestRequirementOfItemIsMetRightAfterTheQuestAsync()
    {
        var player = await PlayerTestHelper.CreatePlayerAsync(GameContextTestHelper.CreateGameContext()).ConfigureAwait(false);
        var definition = new Mock<ItemDefinition>();
        definition.Setup(d => d.QualifiedCharacters).Returns(new List<CharacterClass> { player.SelectedCharacter!.CharacterClass! });
        definition.Setup(d => d.Requirements).Returns(new List<AttributeRequirement> { new () { Attribute = Stats.GainHeroStatusQuestCompleted, MinimumValue = 1 } });
        var crystal = new BasicModel.Item { Id = Guid.NewGuid(), Definition = definition.Object, Durability = 1 };

        var quest = new BasicModel.QuestDefinition { Group = 0, Number = 2 };
        quest.Rewards.Add(new BasicModel.QuestReward { RewardType = QuestRewardType.Attribute, AttributeReward = Stats.GainHeroStatusQuestCompleted, Value = 1 });
        var questState = new BasicModel.CharacterQuestState { Group = quest.Group, ActiveQuest = quest };
        Mock.Get(player.SelectedCharacter).Setup(c => c.QuestStates).Returns(new List<CharacterQuestState> { questState });

        Assert.That(player.CompliesRequirements(crystal), Is.False);

        await new QuestCompletionAction().CompleteQuestAsync(player, quest.Group, quest.Number).ConfigureAwait(false);

        Assert.That(player.SelectedCharacter.Attributes.Single(a => a.Definition == Stats.GainHeroStatusQuestCompleted).Value, Is.EqualTo(1));
        Assert.That(player.Attributes![Stats.GainHeroStatusQuestCompleted], Is.EqualTo(1));
        Assert.That(player.CompliesRequirements(crystal), Is.True);
    }
}
