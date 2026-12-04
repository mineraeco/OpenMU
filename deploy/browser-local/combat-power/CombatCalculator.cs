// <copyright file="CombatCalculator.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MekkaMU.CombatPower;

using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlugIns;

internal sealed record Score(double Pvp, double Pvm);
internal sealed class CombatCalculator
{
    private sealed record Opponent(IAttacker Attacker, IAttackable Target, SkillEntry? Skill, double Frequency);
    private readonly SpeedHackDetectConfiguration speed;
    private readonly IReadOnlyDictionary<int, int> delays;
    private readonly Opponent[] opponents;
    private readonly (double Dps, double Survival)[] baseline;

    public CombatCalculator(Player[] references, Monster monster, SpeedHackDetectConfiguration speed, IReadOnlyDictionary<int, int> delays)
    {
        this.speed = speed;
        this.delays = delays;
        var families = references.Select(p => p.SelectedCharacter!.CharacterClass!.Number / 4).Order().ToArray();
        if (!families.SequenceEqual(Enumerable.Range(0, 7)))
        {
            throw new InvalidOperationException("Combat power requires one reference from each of the seven class families.");
        }

        var calibration = references.Single(p => p.SelectedCharacter!.CharacterClass!.Number / 4 == 1);
        this.opponents = [.. references.Select(reference =>
        {
            var (skill, _) = BestAttack(reference, calibration);
            return new Opponent(reference, reference, skill, Frequency(reference, skill));
        }), new Opponent(monster, monster, null, 1 / monster.Definition.AttackDelay.TotalSeconds)];
        this.baseline = opponents.Select(target => Measure(calibration, target)).ToArray();
        if (baseline.Any(b => !(b.Dps > 0 && b.Survival > 0)))
            throw new InvalidOperationException("The defensive reference needs positive damage and health in every encounter.");
    }

    public Score Evaluate(Player player)
    {
        var points = new double[opponents.Length];
        for (var i = 0; i < opponents.Length; i++)
        {
            var (damage, survival) = Measure(player, opponents[i]);
            points[i] = 1000 * (0.7 * Math.Log2(1 + damage / baseline[i].Dps)
                + 0.3 * Math.Log2(1 + survival / baseline[i].Survival));
        }
        return new Score(points.Take(points.Length - 1).Average(), points[^1]);
    }

    private (double Dps, double Survival) Measure(Player player, Opponent target)
    {
        var (_, dps) = BestAttack(player, target.Target);
        var (hp, sd) = ExpectedDamage.Measure(target.Attacker, player, target.Skill);
        var stats = player.Attributes!;
        var health = stats[Stats.MaximumHealth];
        var survival = Math.Min(30, Math.Min(hp > 0 ? health / (hp * target.Frequency) : double.PositiveInfinity,
            hp + sd > 0 ? (health + stats[Stats.MaximumShield]) / ((hp + sd) * target.Frequency) : double.PositiveInfinity));
        return (dps, survival);
    }

    private (SkillEntry? Skill, double Dps) BestAttack(Player player, IAttackable target)
    {
        var best = (Skill: (SkillEntry?)null, Dps: -1.0);
        foreach (var entry in player.SkillList!.Skills.OrderBy(s => s.Skill?.Number).Prepend(null))
        {
            if (entry is not null && !Available(entry.Skill!, player, target is Player)) continue;
            var (hp, sd) = ExpectedDamage.Measure(player, target, entry);
            var dps = (hp + sd) * Frequency(player, entry);
            if (dps > best.Dps) best = (entry, dps);
        }
        return best;
    }

    private static bool Available(Skill skill, Player player, bool pvp) =>
        skill.SkillType is (SkillType.DirectHit or SkillType.AreaSkillAutomaticHits or SkillType.AreaSkillExplicitHits or SkillType.AreaSkillExplicitTarget)
        && (!skill.MovesToTarget || player.Attributes![Stats.EquippedWeaponCount] > 0)
        && skill.DamageType != DamageType.None && skill.TargetRestriction is not (SkillTargetRestriction.Self or SkillTargetRestriction.Party)
        && (pvp ? skill.Target != SkillTarget.ImplicitNpcsInRange : skill.TargetRestriction != SkillTargetRestriction.Player);

    private double Frequency(Player player, SkillEntry? entry)
    {
        var skill = entry?.Skill;
        var interval = AttackSpeedModel.GetIntervalMilliseconds(speed, player, skill);
        var reuse = skill is null ? 0 : delays.GetValueOrDefault(skill.Number);
        return 1000 * Math.Max(1, (int)(skill?.NumberOfHitsPerAttack ?? 1)) / Math.Max(interval, reuse);
    }
}
