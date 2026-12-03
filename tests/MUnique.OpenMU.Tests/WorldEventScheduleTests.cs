// <copyright file="WorldEventScheduleTests.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Tests;

using MUnique.OpenMU.GameLogic.Crywolf;
using MUnique.OpenMU.GameLogic.PlugIns.PeriodicTasks;

/// <summary>Weekly world events must use the server clock and survive a week boundary.</summary>
[TestFixture]
public class WorldEventScheduleTests
{
    /// <summary>The next Saturday is chosen even just after the last start and across local midnight.</summary>
    [Test]
    public void NextWeeklyStartUsesTheConfiguredZone()
    {
        var definition = new CrywolfEventDefinition { StartDays = [DayOfWeek.Saturday], StartTimes = [new TimeOnly(20, 30)] };
        var zone = TimeZoneInfo.CreateCustomTimeZone("server", TimeSpan.FromHours(2), "server", "server");
        var saturday = new DateTime(2026, 11, 28, 18, 30, 0, DateTimeKind.Utc);
        Assert.That(WorldEventSchedule.NextCrywolfStart(definition, saturday.AddSeconds(-1), zone), Is.EqualTo(saturday));
        Assert.That(WorldEventSchedule.NextCrywolfStart(definition, saturday, zone), Is.EqualTo(saturday.AddDays(7)));
        definition.StartDays.Clear();
        Assert.That(WorldEventSchedule.NextCrywolfStart(definition, saturday, zone), Is.Null);
    }
}
