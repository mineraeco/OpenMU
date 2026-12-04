// <copyright file="ExpectedDamage.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MekkaMU.CombatPower;

using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;

internal static class ExpectedDamage
{
    public static (double Health, double Shield) Measure(IAttacker attacker, IAttackable target, SkillEntry? skill)
    {
        var hit = attacker.GetHitChanceTo(target);
        var stats = attacker.Attributes;
        var critical = Chance(stats[Stats.CriticalDamageChance]);
        var excellent = Chance(stats[Stats.ExcellentDamageChance]);
        var ignore = Chance(stats[Stats.DefenseIgnoreChance]);
        var twice = Chance(stats[Stats.DoubleDamageChance]);
        var bypass = Chance(stats[Stats.ShieldBypassChance]);
        var skillStats = skill?.EnsureSkillAttributes(stats);
        var slasher = Chance(skillStats?[Stats.DragonSlasherShieldDamageChance] ?? 0);
        var slasherDamage = (uint)(target.Attributes[Stats.CurrentShield] * (skillStats?[Stats.DragonSlasherShieldDamageRate] ?? 0));
        var ordinaryShield = (1 - slasher) * (1 - bypass);
        double health = 0, shield = 0;
        for (var outcome = 0; outcome < 3; outcome++)
        {
            var probability = outcome switch { 0 => (1 - critical) * (1 - excellent), 1 => critical * (1 - excellent), _ => excellent };
            for (var pierce = 0; pierce <= 1; pierce++)
                for (var doubleHit = 0; doubleHit <= 1; doubleHit++)
                {
                    var weight = probability * (pierce == 1 ? ignore : 1 - ignore) * (doubleHit == 1 ? twice : 1 - twice) * hit;
                    if (weight <= 0) continue;
                    var rolls = new WeightedRolls(outcome == 1, outcome == 2, pierce == 1, doubleHit == 1);
                    (double Health, double Shield) At(int offset)
                    {
                        rolls.Rewind(offset);
                        var damage = attacker.CalculateDamage(target, skill, false, 1, rolls);
                        var total = (double)damage.HealthDamage + damage.ShieldDamage;
                        return (ordinaryShield * damage.HealthDamage + (1 - ordinaryShield) * total,
                            ordinaryShield * damage.ShieldDamage + slasher * slasherDamage);
                    }

                    var first = At(0);
                    int width = rolls.Width;
                    var last = width > 1 ? At(width - 1) : first;
                    // Damage within a fixed branch is monotone. The minimum damage floor often collapses the entire range.
                    if (last == first) { health += weight * first.Health; shield += weight * first.Shield; continue; }
                    double hpSum = first.Health + last.Health, sdSum = first.Shield + last.Shield;
                    for (var offset = 1; offset < width - 1; offset++)
                    {
                        var result = At(offset);
                        hpSum += result.Health;
                        sdSum += result.Shield;
                    }
                    health += weight * hpSum / width;
                    shield += weight * sdSum / width;
                }
        }
        return (health, shield);
    }

    private static double Chance(float value) => Math.Clamp((double)value, 0, 1);

    // The five combat decisions are hit, critical, excellent, ignore defense and double damage.
    // Further flags (shock and shield procs) are off here; their damage effects are weighted above.
    private sealed class WeightedRolls(bool critical, bool excellent, bool pierce, bool twice) : IRandomizer
    {
        private int index, offset;
        public int Width { get; private set; }
        public void Rewind(int value) { index = 0; Width = 0; offset = value; }
        public bool NextRandomBool(double chance) => (index++ switch
        { 0 => true, 1 => critical, 2 => excellent, 3 => pierce, 4 => twice, _ => false }) && chance > 0;
        public int NextInt(int min, int max) { Width = max - min; return min + offset; }
        public bool NextRandomBool() => throw new NotSupportedException();
        public bool NextRandomBool(int percent) => throw new NotSupportedException();
        public bool NextRandomBool(int chance, int basis) => throw new NotSupportedException();
        public int NextInt(uint min, uint max) => NextInt((int)min, (int)max);
        public uint NextUInt(uint min, uint max) => (uint)NextInt(min, max);
        public double NextDouble() => throw new NotSupportedException();
    }
}
