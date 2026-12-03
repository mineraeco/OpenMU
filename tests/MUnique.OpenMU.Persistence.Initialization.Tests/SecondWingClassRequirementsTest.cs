// <copyright file="SecondWingClassRequirementsTest.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Persistence.Initialization.Tests;

using Microsoft.Extensions.Logging.Abstractions;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.Persistence.Initialization.CharacterClasses;
using MUnique.OpenMU.Persistence.Initialization.Updates;
using MUnique.OpenMU.Persistence.InMemory;

/// <summary>
/// Class-change restrictions for the second wings of Season 6, on fresh and upgraded servers.
/// </summary>
[TestFixture]
internal class SecondWingClassRequirementsTest
{
    /// <summary>Tests the new configuration and two consecutive repairs of the original configuration.</summary>
    [Test]
    public async Task WingsRequireTheirPromotedClassAsync()
    {
        var provider = new InMemoryPersistenceContextProvider();
        await new VersionSeasonSix.DataInitialization(provider, new NullLoggerFactory()).CreateInitialDataAsync(1, true).ConfigureAwait(false);
        using var context = provider.CreateNewContext();
        var game = (await context.GetAsync<GameConfiguration>().ConfigureAwait(false)).Single();
        (int Wing, CharacterClassNumber Base, CharacterClassNumber Promoted, CharacterClassNumber Master)[] cases =
        [
            (3, CharacterClassNumber.FairyElf, CharacterClassNumber.MuseElf, CharacterClassNumber.HighElf),
            (4, CharacterClassNumber.DarkWizard, CharacterClassNumber.SoulMaster, CharacterClassNumber.GrandMaster),
            (5, CharacterClassNumber.DarkKnight, CharacterClassNumber.BladeKnight, CharacterClassNumber.BladeMaster),
            (42, CharacterClassNumber.Summoner, CharacterClassNumber.BloodySummoner, CharacterClassNumber.DimensionMaster),
        ];

        void AssertClasses()
        {
            foreach (var (wing, _, promoted, master) in cases)
            {
                var definition = game.Items.Single(i => i.Group == 12 && i.Number == wing);
                Assert.That(definition.QualifiedCharacters.Select(c => (CharacterClassNumber)c.Number), Is.EquivalentTo(new[] { promoted, master }));
            }

            foreach (var (group, number, allowed) in new[] { (12, 6, CharacterClassNumber.MagicGladiator), (13, 30, CharacterClassNumber.DarkLord), (12, 49, CharacterClassNumber.RageFighter), (12, 1, CharacterClassNumber.DarkWizard) })
            {
                Assert.That(game.Items.Single(i => i.Group == group && i.Number == number).QualifiedCharacters.Select(c => (CharacterClassNumber)c.Number), Does.Contain(allowed));
            }
        }

        AssertClasses();
        foreach (var (wing, baseClass, _, _) in cases)
        {
            game.Items.Single(i => i.Group == 12 && i.Number == wing).QualifiedCharacters.Add(game.CharacterClasses.Single(c => c.Number == (byte)baseClass));
        }

        var update = new SecondWingClassRequirementsUpdate();
        await update.ApplyUpdateAsync(context, game).ConfigureAwait(false);
        AssertClasses();
        await update.ApplyUpdateAsync(context, game).ConfigureAwait(false);
        AssertClasses();
    }
}
