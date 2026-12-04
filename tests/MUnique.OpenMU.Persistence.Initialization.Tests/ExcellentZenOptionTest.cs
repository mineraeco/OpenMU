// <copyright file="ExcellentZenOptionTest.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Persistence.Initialization.Tests;

using Microsoft.Extensions.Logging.Abstractions;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.Persistence.Initialization.Updates;
using MUnique.OpenMU.Persistence.InMemory;

/// <summary>
/// Verifies the Excellent Zen bonus in new and previously initialized configurations.
/// </summary>
[TestFixture]
internal class ExcellentZenOptionTest
{
    /// <summary>
    /// Checks the seeded value and that upgrading existing gear keeps its shared option.
    /// </summary>
    [Test]
    public async Task InitializesAndUpgradesExistingOptionInPlaceAsync()
    {
        var provider = new InMemoryPersistenceContextProvider();
        await new VersionSeasonSix.DataInitialization(provider, new NullLoggerFactory()).CreateInitialDataAsync(1, true).ConfigureAwait(false);
        using var context = provider.CreateNewContext();
        var configuration = (await context.GetAsync<GameConfiguration>().ConfigureAwait(false)).Single();
        var group = configuration.ItemOptions.Single(group => group.Name.ValueInNeutralLanguage == Items.ExcellentOptions.DefenseOptionsName);
        var option = group.PossibleOptions.Single(option => option.PowerUpDefinition?.TargetAttribute == Stats.MoneyAmountRate);
        var bonus = option.PowerUpDefinition!.Boost!.ConstantValue!;
        Assert.That(bonus.AggregateType, Is.EqualTo(AggregateType.Multiplicate));
        Assert.That(bonus.Value, Is.EqualTo(1.3f));

        var update = new FixItemOptionsAndAttackSpeedPlugInSeason6();
        var installed = (await context.GetAsync<ConfigurationUpdate>().ConfigureAwait(false)).FirstOrDefault(record => record.Key == update.Key)
            ?? context.CreateNew<ConfigurationUpdate>();
        installed.Key = update.Key;
        installed.Version = 1;
        bonus.Value = 1.4f;
        await context.SaveChangesAsync().ConfigureAwait(false);

        await update.ApplyUpdateAsync(context, configuration).ConfigureAwait(false);
        await update.ApplyUpdateAsync(context, configuration).ConfigureAwait(false);

        Assert.That(bonus.Value, Is.EqualTo(1.3f));
        Assert.That(installed.Version, Is.EqualTo(2));
        Assert.That(group.PossibleOptions.Single(entry => entry.Number == option.Number), Is.SameAs(option));
    }
}
