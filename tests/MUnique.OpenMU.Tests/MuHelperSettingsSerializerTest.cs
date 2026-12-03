// <copyright file="MuHelperSettingsSerializerTest.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Tests;

using MUnique.OpenMU.GameServer.RemoteView.MuHelper;

/// <summary>
/// Tests for <see cref="MuHelperSettingsSerializer"/>.
/// </summary>
[TestFixture]
public class MuHelperSettingsSerializerTest
{
    private const int PickSocketMinimumOffset = 30;
    private const int ExtraItemsOffset = 65;

    /// <summary>Checks that browser potion and fallback flags leave earlier configurations untouched.</summary>
    /// <param name="flags">The browser flags.</param>
    /// <param name="expected">Whether both options are enabled.</param>
    [TestCase((byte)0, false)]
    [TestCase((byte)0x18, true)]
    public void ReadsOptionalCombatSettings(byte flags, bool expected)
    {
        var blob = new byte[257];
        blob[29] = flags;
        var settings = MuHelperSettingsSerializer.TryDeserialize(blob)!;
        Assert.That(settings.UseManaPotion, Is.EqualTo(expected));
        Assert.That(settings.FallbackBasicAttack, Is.EqualTo(expected));
    }

    /// <summary>A missing book skill and another class's buffs are cleared without changing filters or timers.</summary>
    [Test]
    public void ClearOnlyUnavailableSkillSlots()
    {
        var blob = new byte[301];
        blob[5] = 9;
        blob[7] = blob[11] = 223;
        blob[9] = 10;
        blob[17] = 77;
        blob[19] = 27;
        blob[21] = 28;
        blob[29] = 32;
        blob[257] = 65;
        var expected = blob.ToArray();
        expected[7] = expected[11] = expected[17] = expected[19] = expected[21] = 0;
        Assert.That(MuHelperSettingsSerializer.ClearUnavailableSkills(blob, skill => skill == 9), Is.True);
        Assert.That(blob, Is.EqualTo(expected));
        Assert.That(MuHelperSettingsSerializer.ClearUnavailableSkills(blob, skill => skill == 9), Is.False);
    }

    /// <summary>Checks the limits on UTF-8 expressions received from browser clients.</summary>
    [Test]
    public void RejectsOversizedExpression()
    {
        var blob = new byte[257 + 41];
        blob[29] = 0x20;
        Array.Fill(blob, (byte)'a', 257, 41);
        Assert.That(MuHelperSettingsSerializer.TryDeserialize(blob), Is.Null);
    }

    /// <summary>
    /// Tests that the minimum socket count is read from its byte, 0 means off, and values above 5 count as 5.
    /// </summary>
    /// <param name="value">The value of the byte.</param>
    /// <returns>The deserialized minimum socket count.</returns>
    [TestCase((byte)0, ExpectedResult = 0)]
    [TestCase((byte)1, ExpectedResult = 1)]
    [TestCase((byte)3, ExpectedResult = 3)]
    [TestCase((byte)5, ExpectedResult = 5)]
    [TestCase((byte)9, ExpectedResult = 5)]
    [TestCase((byte)255, ExpectedResult = 5)]
    public int ReadsPickSocketMinimum(byte value)
    {
        var blob = new byte[257];
        blob[PickSocketMinimumOffset] = value;

        return MuHelperSettingsSerializer.TryDeserialize(blob)!.PickSocketMinimum;
    }

    /// <summary>Each browser filter has its own bit. Legacy padding without the marker is ignored.</summary>
    [TestCase(1, true, false, false)]
    [TestCase(2, false, true, false)]
    [TestCase(4, false, false, true)]
    [TestCase(7, true, true, true)]
    public void ReadsEquipmentFilters(int flags, bool guardian, bool luck, bool option)
    {
        var blob = new byte[257];
        blob[31] = (byte)'M';
        blob[32] = (byte)'H';
        blob[33] = (byte)flags;
        var settings = MuHelperSettingsSerializer.TryDeserialize(blob)!;
        Assert.That((settings.PickLevel380, settings.RequireLuck, settings.RequireOption), Is.EqualTo((guardian, luck, option)));

        blob[31] = 0;
        settings = MuHelperSettingsSerializer.TryDeserialize(blob)!;
        Assert.That((settings.PickLevel380, settings.RequireLuck, settings.RequireOption), Is.EqualTo((false, false, false)));
    }

    /// <summary>
    /// Tests that the minimum socket count doesn't change the extra item names which follow it.
    /// </summary>
    [Test]
    public void PickSocketMinimumKeepsExtraItemNames()
    {
        var blob = new byte[257];
        blob[PickSocketMinimumOffset] = 3;
        "Sphere (Tri)"u8.ToArray().CopyTo(blob, ExtraItemsOffset);

        var settings = MuHelperSettingsSerializer.TryDeserialize(blob)!;

        Assert.That(settings.PickSocketMinimum, Is.EqualTo(3));
        Assert.That(settings.ExtraItemNames, Is.EqualTo(new[] { "Sphere (Tri)" }));
    }
}
